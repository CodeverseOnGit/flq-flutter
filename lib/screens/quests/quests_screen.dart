import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../../store/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';

class QuestsScreen extends StatefulWidget {
  const QuestsScreen({super.key});
  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  List<Quest> _quests = [];
  Map<String, QuestCompletion> _completionMap = {};
  bool _loading = true;
  String? _completing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = context.read<AppState>().user?.id;
    if (userId == null) return;
    try {
      final results = await Future.wait([
        SupabaseService.getActiveQuests(),
        SupabaseService.getUserCompletions(userId),
      ]);
      final completions = results[1] as List<QuestCompletion>;
      if (mounted) {
        setState(() {
          _quests = results[0] as List<Quest>;
          _completionMap = {for (final c in completions) c.questId: c};
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _complete(Quest quest) async {
    final appState = context.read<AppState>();
    final userId = appState.user?.id;
    if (userId == null) return;

    setState(() => _completing = quest.id);
    try {
      await SupabaseService.completeQuest(quest.id, userId);
      await appState.refreshProfile();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '🏆 Quest completed! +${quest.rewardPoints} points'),
          backgroundColor: AppColors.forestGreen,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _completing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending =
        _quests.where((q) => !_completionMap.containsKey(q.id)).toList();
    final completed =
        _quests.where((q) => _completionMap.containsKey(q.id)).toList();
    final totalPoints = _completionMap.values
        .fold<int>(0, (sum, c) => sum + (c.quest?.rewardPoints ?? 0));

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('🏆 Quests'),
        backgroundColor: AppColors.cream,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(
              color: AppColors.warmOrange))
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.warmOrange,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats banner
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceAround,
                          children: [
                            _StatItem(
                                label: 'Completed',
                                value: '${completed.length}'),
                            Container(
                                width: 1,
                                height: 40,
                                color: AppColors.creamDarker),
                            _StatItem(
                                label: 'Remaining',
                                value: '${pending.length}'),
                            Container(
                                width: 1,
                                height: 40,
                                color: AppColors.creamDarker),
                            _StatItem(
                                label: 'Points Earned',
                                value: '$totalPoints'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Progress bar
                    if (_quests.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Your Progress',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary)),
                          Text(
                              '${completed.length}/${_quests.length}',
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: _quests.isEmpty
                              ? 0
                              : completed.length / _quests.length,
                          minHeight: 10,
                          backgroundColor: AppColors.creamDarker,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(
                                  AppColors.warmOrange),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Active quests
                    if (pending.isNotEmpty) ...[
                      const Text('Active Quests',
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Georgia')),
                      const SizedBox(height: 12),
                      ...pending.map((q) => _QuestCard(
                            quest: q,
                            completion: null,
                            onComplete: () => _complete(q),
                            completing: _completing == q.id,
                          )),
                    ],

                    if (pending.isEmpty && _quests.isNotEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: const [
                              Text('🎉',
                                  style: TextStyle(fontSize: 40)),
                              SizedBox(height: 12),
                              Text('All quests completed!',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Georgia')),
                              SizedBox(height: 6),
                              Text(
                                  'Amazing work! More quests coming soon.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ),

                    // Completed quests
                    if (completed.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          const Icon(Icons.check_circle,
                              color: AppColors.forestGreen, size: 18),
                          const SizedBox(width: 8),
                          Text(
                              'Completed (${completed.length})',
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Georgia')),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...completed.map((q) => _QuestCard(
                            quest: q,
                            completion: _completionMap[q.id],
                            onComplete: null,
                            completing: false,
                          )),
                    ],
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                fontFamily: 'Georgia',
                color: AppColors.warmOrange)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: AppColors.textMuted)),
      ],
    );
  }
}

class _QuestCard extends StatelessWidget {
  final Quest quest;
  final QuestCompletion? completion;
  final VoidCallback? onComplete;
  final bool completing;

  const _QuestCard({
    required this.quest,
    required this.completion,
    required this.onComplete,
    required this.completing,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = completion != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isCompleted
          ? const Color(0xFFF0F9F3)
          : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isCompleted
            ? BorderSide(
                color: AppColors.forestGreen.withOpacity(0.2),
                width: 1)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? AppColors.forestGreen.withOpacity(0.1)
                        : AppColors.warmOrange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isCompleted
                        ? Icons.check_circle
                        : Icons.emoji_events_outlined,
                    color: isCompleted
                        ? AppColors.forestGreen
                        : AppColors.warmOrange,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(quest.title,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Georgia')),
                      const SizedBox(height: 4),
                      Text(quest.description,
                          style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.5)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PointsBadge(points: quest.rewardPoints),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            if (isCompleted)
              Row(
                children: [
                  const Icon(Icons.check_circle,
                      color: AppColors.forestGreen, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Completed ${timeago.format(completion!.completedAt)}',
                    style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.forestGreenDark,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: completing ? null : onComplete,
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10)),
                  child: completing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Mark Complete'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
