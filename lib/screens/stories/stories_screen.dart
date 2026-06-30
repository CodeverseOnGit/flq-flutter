import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../../store/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';

class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key});
  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  List<Story> _stories = [];
  bool _loading = true;
  bool _loadingMore = false;
  int _page = 0;
  bool _hasMore = true;
  final _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearch() {
    Future.delayed(const Duration(milliseconds: 350), () {
      if (_searchCtrl.text != _search) {
        setState(() {
          _search = _searchCtrl.text;
          _page = 0;
          _hasMore = true;
          _stories = [];
        });
        _load();
      }
    });
  }

  Future<void> _load({bool loadMore = false}) async {
    final family = context.read<AppState>().family;
    if (family == null) {
      setState(() => _loading = false);
      return;
    }
    if (loadMore) {
      setState(() => _loadingMore = true);
    } else {
      setState(() => _loading = true);
    }
    try {
      final stories = await SupabaseService.getFamilyStories(
        family.id,
        search: _search,
        page: loadMore ? _page : 0,
      );
      if (mounted) {
        setState(() {
          if (loadMore) {
            _stories.addAll(stories);
            _page++;
          } else {
            _stories = stories;
            _page = 1;
          }
          _hasMore = stories.length == 15;
          _loading = false;
          _loadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() { _loading = false; _loadingMore = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final family = context.watch<AppState>().family;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('Family Stories'),
        backgroundColor: AppColors.cream,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/stories/new'),
          ),
        ],
      ),
      body: family == null
          ? EmptyState(
              emoji: '📖',
              title: 'Join a family first',
              subtitle:
                  'Connect with your family to see and share stories.',
              action: ElevatedButton(
                onPressed: () => context.go('/family'),
                child: const Text('Set Up Family'),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Search stories…',
                      prefixIcon: Icon(Icons.search),
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                Expanded(
                  child: _loading
                      ? _buildSkeleton()
                      : _stories.isEmpty
                          ? EmptyState(
                              emoji: '📝',
                              title: _search.isEmpty
                                  ? 'No stories yet'
                                  : 'No stories found',
                              subtitle: _search.isEmpty
                                  ? 'Be the first to share a story!'
                                  : 'Try a different search term.',
                              action: _search.isEmpty
                                  ? ElevatedButton(
                                      onPressed: () =>
                                          context.push('/stories/new'),
                                      child: const Text('Share First Story'),
                                    )
                                  : null,
                            )
                          : RefreshIndicator(
                              onRefresh: () => _load(),
                              color: AppColors.warmOrange,
                              child: ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount:
                                    _stories.length + (_hasMore ? 1 : 0),
                                itemBuilder: (_, i) {
                                  if (i == _stories.length) {
                                    if (!_loadingMore) {
                                      WidgetsBinding.instance
                                          .addPostFrameCallback(
                                              (_) => _load(loadMore: true));
                                    }
                                    return const Center(
                                        child: Padding(
                                      padding: EdgeInsets.all(16),
                                      child: CircularProgressIndicator(
                                          color: AppColors.warmOrange),
                                    ));
                                  }
                                  return _StoryCard(story: _stories[i]);
                                },
                              ),
                            ),
                ),
              ],
            ),
    );
  }

  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Card(
          child: Column(
            children: [
              const ShimmerBox(height: 160, radius: 0),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(height: 20, radius: 4, width: MediaQuery.of(context).size.width * 0.6),
                    const SizedBox(height: 8),
                    const ShimmerBox(height: 14),
                    const SizedBox(height: 6),
                    const ShimmerBox(height: 14),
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

class _StoryCard extends StatelessWidget {
  final Story story;
  const _StoryCard({required this.story});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/stories/${story.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (story.coverImage != null)
              StoryCoverImage(
                  imageUrl: story.coverImage, height: 180, borderRadius: 0),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (story.tags.isNotEmpty) ...[
                    Wrap(
                      spacing: 6,
                      children: story.tags
                          .take(3)
                          .map((t) => TagChip(tag: t.tag))
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(story.title,
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Georgia',
                          height: 1.3)),
                  if (story.prompt != null) ...[
                    const SizedBox(height: 6),
                    Text('✍️ ${story.prompt}',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontStyle: FontStyle.italic)),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    story.content.length > 140
                        ? '${story.content.substring(0, 140)}…'
                        : story.content,
                    style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.6),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      UserAvatar(
                        imageUrl: story.author?.avatarUrl,
                        initials: story.author?.initials ?? '?',
                        size: 28,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(story.author?.displayName ?? '',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                            Text(
                                timeago.format(story.createdAt),
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.favorite_border,
                              size: 16, color: AppColors.textMuted),
                          const SizedBox(width: 3),
                          Text('${story.reactions.length}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted)),
                          const SizedBox(width: 10),
                          const Icon(Icons.chat_bubble_outline,
                              size: 16, color: AppColors.textMuted),
                          const SizedBox(width: 3),
                          Text('${story.commentCount}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
