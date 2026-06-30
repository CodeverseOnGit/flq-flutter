import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../../store/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});
  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  Map<int, Map<int, List<Story>>> _grouped = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final family = context.read<AppState>().family;
    if (family == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final stories = await SupabaseService.getTimelineStories(family.id);
      final grouped = <int, Map<int, List<Story>>>{};
      for (final s in stories) {
        final y = s.createdAt.year;
        final m = s.createdAt.month;
        grouped[y] ??= {};
        grouped[y]![m] ??= [];
        grouped[y]![m]!.add(s);
      }
      if (mounted) setState(() { _grouped = grouped; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final family = context.watch<AppState>().family;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('📅 Family Timeline'),
        backgroundColor: AppColors.cream,
        elevation: 0,
      ),
      body: family == null
          ? EmptyState(
              emoji: '📅',
              title: 'Join a family first',
              subtitle: 'Your family timeline will appear here.',
              action: ElevatedButton(
                onPressed: () => context.go('/family'),
                child: const Text('Set Up Family'),
              ),
            )
          : _loading
              ? const Center(child: CircularProgressIndicator(
                  color: AppColors.warmOrange))
              : _grouped.isEmpty
                  ? EmptyState(
                      emoji: '📖',
                      title: 'Your timeline is waiting',
                      subtitle: 'Share a story to start building it.',
                      action: ElevatedButton(
                        onPressed: () => context.push('/stories/new'),
                        child: const Text('Share a Story'),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.warmOrange,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16),
                        children: _grouped.keys
                            .toList()
                            .reversed
                            .expand((year) => [
                                  _YearMarker(year: year),
                                  ..._grouped[year]!.keys
                                      .toList()
                                      .reversed
                                      .expand((month) => [
                                            _MonthLabel(
                                                year: year,
                                                month: month),
                                            ..._grouped[year]![month]!
                                                .asMap()
                                                .entries
                                                .map((e) =>
                                                    _TimelineEntry(
                                                      story: e.value,
                                                      isLeft: e.key % 2 == 0,
                                                    )),
                                          ]),
                                ])
                            .toList(),
                      ),
                    ),
    );
  }
}

class _YearMarker extends StatelessWidget {
  final int year;
  const _YearMarker({required this.year});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 16),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.warmOrange,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.warmOrange.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          '$year',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'Georgia',
          ),
        ),
      ),
    );
  }
}

class _MonthLabel extends StatelessWidget {
  final int year;
  final int month;
  const _MonthLabel({required this.year, required this.month});

  @override
  Widget build(BuildContext context) {
    final date = DateTime(year, month);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          DateFormat('MMMM').format(date).toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  final Story story;
  final bool isLeft;
  const _TimelineEntry({required this.story, required this.isLeft});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        children: [
          if (isLeft) ...[
            Expanded(child: _StoryCard(story: story, alignment: CrossAxisAlignment.end)),
            _TimelineDot(),
            const Expanded(child: SizedBox()),
          ] else ...[
            const Expanded(child: SizedBox()),
            _TimelineDot(),
            Expanded(child: _StoryCard(story: story, alignment: CrossAxisAlignment.start)),
          ],
        ],
      ),
    );
  }
}

class _TimelineDot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 2,
          height: 20,
          color: AppColors.warmOrangeLight.withOpacity(0.4),
        ),
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: AppColors.warmOrange,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                  color: AppColors.warmOrange.withOpacity(0.4),
                  blurRadius: 4)
            ],
          ),
        ),
        Expanded(
          child: Container(
            width: 2,
            color: AppColors.warmOrangeLight.withOpacity(0.4),
          ),
        ),
      ],
    );
  }
}

class _StoryCard extends StatelessWidget {
  final Story story;
  final CrossAxisAlignment alignment;
  const _StoryCard({required this.story, required this.alignment});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: GestureDetector(
        onTap: () => context.push('/stories/${story.id}'),
        child: Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (story.coverImage != null)
                StoryCoverImage(
                    imageUrl: story.coverImage,
                    height: 100,
                    borderRadius: 0),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('MMM d').format(story.createdAt),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.warmOrange,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      story.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Georgia',
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      story.content.length > 80
                          ? '${story.content.substring(0, 80)}…'
                          : story.content,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        UserAvatar(
                          imageUrl: story.author?.avatarUrl,
                          initials: story.author?.initials ?? '?',
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            story.author?.displayName ?? '',
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (story.reactions.isNotEmpty)
                          Text(
                            '${story.reactions.length} ❤️',
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted),
                          ),
                      ],
                    ),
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
