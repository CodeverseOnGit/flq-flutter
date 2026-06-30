import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../../store/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/shared_widgets.dart';

class StoryDetailScreen extends StatefulWidget {
  final String storyId;
  const StoryDetailScreen({super.key, required this.storyId});
  @override
  State<StoryDetailScreen> createState() => _StoryDetailScreenState();
}

class _StoryDetailScreenState extends State<StoryDetailScreen> {
  Story? _story;
  List<Comment> _comments = [];
  bool _loading = true;
  bool _deleteConfirm = false;
  final _commentCtrl = TextEditingController();
  bool _postingComment = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        SupabaseService.getStory(widget.storyId),
        SupabaseService.getStoryComments(widget.storyId),
      ]);
      if (mounted) {
        setState(() {
          _story = results[0] as Story;
          _comments = results[1] as List<Comment>;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _react(String emoji) async {
    final userId = context.read<AppState>().user?.id;
    if (userId == null) return;
    await SupabaseService.addReaction(widget.storyId, userId, emoji);
    await _load();
  }

  Future<void> _postComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    final appState = context.read<AppState>();
    final userId = appState.user?.id;
    final familyId = appState.family?.id;
    if (userId == null) return;

    setState(() => _postingComment = true);
    try {
      final comment = await SupabaseService.addComment(
          widget.storyId, userId, text, familyId ?? '');
      _commentCtrl.clear();
      if (mounted) {
        setState(() {
          _comments.add(comment);
          _postingComment = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Comment added! +5 points')));
      }
    } catch (_) {
      if (mounted) setState(() => _postingComment = false);
    }
  }

  Future<void> _delete() async {
    try {
      await SupabaseService.deleteStory(widget.storyId);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Story deleted')));
      }
    } catch (_) {}
  }

  Map<String, List<Reaction>> get _reactionGroups {
    final map = <String, List<Reaction>>{};
    for (final r in _story?.reactions ?? []) {
      map[r.emoji] = [...(map[r.emoji] ?? []), r];
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.read<AppState>().user?.id;
    final isAuthor = _story?.authorId == userId;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        actions: [
          if (isAuthor && !_loading) ...[
            if (_deleteConfirm) ...[
              TextButton(
                onPressed: _delete,
                child: const Text('Delete',
                    style: TextStyle(color: AppColors.error)),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _deleteConfirm = false),
                child: const Text('Cancel'),
              ),
            ] else
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.error),
                onPressed: () =>
                    setState(() => _deleteConfirm = true),
              ),
          ],
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                  color: AppColors.warmOrange))
          : _story == null
              ? const EmptyState(
                  emoji: '❓', title: 'Story not found')
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Cover image
                            if (_story!.coverImage != null) ...[
                              StoryCoverImage(
                                imageUrl: _story!.coverImage,
                                height: 220,
                                borderRadius: 16,
                              ),
                              const SizedBox(height: 20),
                            ],

                            // Prompt badge
                            if (_story!.prompt != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.creamDark,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '✍️ ${_story!.prompt}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                      fontStyle: FontStyle.italic),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],

                            // Title
                            Text(_story!.title,
                                style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Georgia',
                                    height: 1.3,
                                    color: AppColors.textPrimary)),
                            const SizedBox(height: 14),

                            // Author row
                            Row(
                              children: [
                                UserAvatar(
                                  imageUrl: _story!.author?.avatarUrl,
                                  initials:
                                      _story!.author?.initials ?? '?',
                                  size: 36,
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        _story!.author?.displayName ??
                                            '',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14)),
                                    Text(
                                        DateFormat('MMMM d, yyyy')
                                            .format(_story!.createdAt),
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted)),
                                  ],
                                ),
                              ],
                            ),

                            // Tags
                            if (_story!.tags.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _story!.tags
                                    .map((t) => TagChip(tag: t.tag))
                                    .toList(),
                              ),
                            ],

                            const Divider(height: 32),

                            // Content
                            Text(_story!.content,
                                style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.85,
                                    color: AppColors.textPrimary,
                                    fontFamily: 'Georgia')),

                            const Divider(height: 40),

                            // Reactions
                            const Text('Reactions',
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Georgia')),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  AppConstants.reactions.map((emoji) {
                                final count = _reactionGroups[emoji]
                                        ?.length ??
                                    0;
                                final hasReacted = _reactionGroups[emoji]
                                        ?.any((r) => r.userId == userId) ??
                                    false;
                                return GestureDetector(
                                  onTap: () => _react(emoji),
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: hasReacted
                                          ? AppColors.warmOrange
                                              .withOpacity(0.12)
                                          : AppColors.creamDark,
                                      borderRadius:
                                          BorderRadius.circular(20),
                                      border: Border.all(
                                        color: hasReacted
                                            ? AppColors.warmOrange
                                            : AppColors.creamDarker,
                                        width: hasReacted ? 2 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(emoji,
                                            style: const TextStyle(
                                                fontSize: 18)),
                                        if (count > 0) ...[
                                          const SizedBox(width: 6),
                                          Text('$count',
                                              style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight:
                                                      FontWeight.w600,
                                                  color: AppColors
                                                      .textSecondary)),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),

                            const Divider(height: 40),

                            // Comments
                            Text(
                                'Comments (${_comments.length})',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Georgia')),
                            const SizedBox(height: 16),
                            ..._comments.map((c) => _CommentTile(
                                comment: c)),
                            const SizedBox(height: 80),
                          ],
                        ),
                      ),
                    ),

                    // Comment input
                    Container(
                      padding: EdgeInsets.only(
                        left: 16,
                        right: 16,
                        top: 12,
                        bottom:
                            MediaQuery.of(context).viewInsets.bottom + 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 12,
                              offset: const Offset(0, -3))
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _commentCtrl,
                              decoration: const InputDecoration(
                                hintText:
                                    'Add a comment… (+5 points)',
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                              ),
                              maxLines: null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton(
                            onPressed: _postingComment
                                ? null
                                : _postComment,
                            icon: _postingComment
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.warmOrange))
                                : const Icon(Icons.send,
                                    color: AppColors.warmOrange),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final Comment comment;
  const _CommentTile({required this.comment});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(
            imageUrl: comment.author?.avatarUrl,
            initials: comment.author?.initials ?? '?',
            size: 32,
            color: AppColors.softBlue,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.creamDark,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(comment.author?.displayName ?? '',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                      const Spacer(),
                      Text(
                          DateFormat('MMM d')
                              .format(comment.createdAt),
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(comment.content,
                      style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
