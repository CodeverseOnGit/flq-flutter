import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../../store/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/prompts.dart';
import '../../widgets/shared_widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  FamilyStats? _stats;
  List<Story> _recentStories = [];
  List<AppNotification> _notifications = [];
  List<Quest> _quests = [];
  bool _loading = true;
  late String _weeklyPrompt;

  @override
  void initState() {
    super.initState();
    _weeklyPrompt = StoryPrompts.getWeeklyPrompt();
    _loadData();
  }

  Future<void> _loadData() async {
    final appState = context.read<AppState>();
    final family = appState.family;
    final userId = appState.user?.id;

    try {
      final futures = <Future>[];
      if (family != null) {
        futures.add(SupabaseService.getFamilyStats(family.id));
        futures.add(SupabaseService.getFamilyStories(family.id, limit: 4));
      }
      if (userId != null) {
        futures.add(SupabaseService.getNotifications(userId));
      }
      futures.add(SupabaseService.getActiveQuests());

      final results = await Future.wait(futures);
      int i = 0;
      if (mounted) {
        setState(() {
          if (family != null) {
            _stats = results[i++] as FamilyStats;
            _recentStories = results[i++] as List<Story>;
          }
          if (userId != null) {
            _notifications = results[i++] as List<AppNotification>;
          }
          _quests = results[i++] as List<Quest>;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final profile = appState.profile;
    final family = appState.family;
    final firstName = profile?.fullName?.split(' ').first ?? 'there';

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        title: Row(
          children: [
            const Text('📖', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 8),
            const Text('Family Legacy',
                style: TextStyle(fontFamily: 'Georgia', fontSize: 18)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.go('/notifications'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => context.go('/profile'),
              child: UserAvatar(
                imageUrl: profile?.avatarUrl,
                initials: profile?.initials ?? '?',
                size: 34,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/stories/new'),
        backgroundColor: AppColors.warmOrange,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Share Story',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.warmOrange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting
              Text(
                '${_greeting()}, $firstName 👋',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Georgia',
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                family != null
                    ? 'Welcome to the ${family.name} family space'
                    : 'Welcome to Family Legacy Quest',
                style: const TextStyle(
                    fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),

              // No family banner
              if (family == null) ...[
                _NoFamilyBanner(),
                const SizedBox(height: 20),
              ],

              // Stats
              if (_loading)
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.6,
                  children: List.generate(4,
                      (_) => const ShimmerBox(height: 80, radius: 16)),
                )
              else
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.6,
                  children: [
                    StatCard(
                      label: 'Stories',
                      value: '${_stats?.stories ?? 0}',
                      icon: Icons.menu_book,
                      color: AppColors.warmOrange,
                    ),
                    StatCard(
                      label: 'Members',
                      value: '${_stats?.members ?? 0}',
                      icon: Icons.people,
                      color: AppColors.softBlue,
                    ),
                    StatCard(
                      label: 'Quests Done',
                      value: '${_stats?.quests ?? 0}',
                      icon: Icons.emoji_events,
                      color: AppColors.forestGreen,
                    ),
                    StatCard(
                      label: 'Points',
                      value: '${profile?.points ?? 0}',
                      icon: Icons.star,
                      color: Colors.amber.shade700,
                    ),
                  ],
                ),
              const SizedBox(height: 24),

              // Weekly Prompt
              _WeeklyPromptCard(
                prompt: _weeklyPrompt,
                onWrite: () => context.push('/stories/new'),
              ),
              const SizedBox(height: 24),

              // Recent Activity
              SectionHeader(
                title: '🔔 Recent Activity',
                action: TextButton(
                  onPressed: () => context.go('/notifications'),
                  child: const Text('View all'),
                ),
              ),
              const SizedBox(height: 12),
              if (_notifications.isEmpty)
                const _EmptyCard(
                    text: 'No activity yet. Share a story to get started!')
              else
                Card(
                  child: Column(
                    children: _notifications
                        .take(4)
                        .map((n) => _ActivityTile(notification: n))
                        .toList(),
                  ),
                ),
              const SizedBox(height: 24),

              // Recent Stories
              if (family != null) ...[
                SectionHeader(
                  title: '📖 Recent Stories',
                  action: TextButton(
                    onPressed: () => context.go('/stories'),
                    child: const Text('See all'),
                  ),
                ),
                const SizedBox(height: 12),
                if (_recentStories.isEmpty)
                  const _EmptyCard(text: 'No stories yet. Be the first!')
                else
                  SizedBox(
                    height: 190,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _recentStories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) =>
                          _MiniStoryCard(story: _recentStories[i]),
                    ),
                  ),
                const SizedBox(height: 24),
              ],

              // Active Quests
              SectionHeader(
                title: '🏆 Active Quests',
                action: TextButton(
                  onPressed: () => context.go('/quests'),
                  child: const Text('View all'),
                ),
              ),
              const SizedBox(height: 12),
              ..._quests.take(3).map((q) => _MiniQuestTile(quest: q)),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoFamilyBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.softBlue.withOpacity(0.1),
            AppColors.forestGreen.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.softBlue.withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("You haven't joined a family yet",
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15,
                        fontFamily: 'Georgia')),
                SizedBox(height: 4),
                Text('Create or join a family to start sharing memories.',
                    style: TextStyle(
                        fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: () => GoRouter.of(context).go('/family'),
            style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10)),
            child: const Text('Get Started',
                style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _WeeklyPromptCard extends StatelessWidget {
  final String prompt;
  final VoidCallback onWrite;
  const _WeeklyPromptCard({required this.prompt, required this.onWrite});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Text('✍️', style: TextStyle(fontSize: 20)),
                SizedBox(width: 8),
                Text("This Week's Prompt",
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Georgia')),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(10),
                border: Border(
                    left: BorderSide(
                        color: AppColors.warmOrange, width: 3)),
              ),
              child: Text(
                '"$prompt"',
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontStyle: FontStyle.italic,
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onWrite,
              child: const Text('Write Your Story'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final AppNotification notification;
  const _ActivityTile({required this.notification});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: CircleAvatar(
        radius: 5,
        backgroundColor: notification.read
            ? AppColors.creamDarker
            : AppColors.warmOrange,
      ),
      title: Text(notification.message,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight:
                notification.read ? FontWeight.w400 : FontWeight.w600,
          )),
      subtitle: Text(
          timeago.format(notification.createdAt),
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
    );
  }
}

class _MiniStoryCard extends StatelessWidget {
  final Story story;
  const _MiniStoryCard({required this.story});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/stories/${story.id}'),
      child: SizedBox(
        width: 160,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (story.coverImage != null)
                StoryCoverImage(
                    imageUrl: story.coverImage, height: 90, borderRadius: 0)
              else
                Container(
                  height: 60,
                  color: AppColors.warmOrange.withOpacity(0.1),
                  child: const Center(
                      child: Text('📖', style: TextStyle(fontSize: 28))),
                ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(story.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Georgia')),
                    const SizedBox(height: 4),
                    Text(story.author?.displayName ?? '',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniQuestTile extends StatelessWidget {
  final Quest quest;
  const _MiniQuestTile({required this.quest});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.warmOrange,
          child: Text('🏆', style: TextStyle(fontSize: 16)),
        ),
        title: Text(quest.title,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontFamily: 'Georgia')),
        subtitle: Text(quest.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        trailing: PointsBadge(points: quest.rewardPoints),
        onTap: () => context.go('/quests'),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String text;
  const _EmptyCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 14)),
        ),
      ),
    );
  }
}
