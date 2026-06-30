import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../../store/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/shared_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<UserBadge> _badges = [];
  List<QuestCompletion> _completions = [];
  List<dynamic> _stories = [];
  bool _loading = true;
  bool _editing = false;
  bool _saving = false;
  bool _uploading = false;
  final _nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final userId = context.read<AppState>().user?.id;
    if (userId == null) return;
    try {
      final results = await Future.wait([
        SupabaseService.getUserBadges(userId),
        SupabaseService.getUserCompletions(userId),
        SupabaseService.client
            .from('stories')
            .select('id, title, cover_image, created_at, story_tags(*)')
            .eq('author_id', userId)
            .order('created_at', ascending: false)
            .limit(6),
      ]);
      if (mounted) {
        setState(() {
          _badges = results[0] as List<UserBadge>;
          _completions = results[1] as List<QuestCompletion>;
          _stories = results[2] as List<dynamic>;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final appState = context.read<AppState>();
    final userId = appState.user?.id;
    if (userId == null) return;

    setState(() => _saving = true);
    try {
      await SupabaseService.updateProfile(userId, {'full_name': name});
      await appState.refreshProfile();
      if (mounted) setState(() { _editing = false; _saving = false; });
      _snack('Profile updated!');
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    final appState = context.read<AppState>();
    final userId = appState.user?.id;
    if (userId == null) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, maxWidth: 400, imageQuality: 80);
    if (picked == null) return;

    setState(() => _uploading = true);
    try {
      await SupabaseService.uploadAvatar(userId, File(picked.path));
      await appState.refreshProfile();
      if (mounted) setState(() => _uploading = false);
      _snack('Avatar updated!');
    } catch (_) {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  int _nextBadgeThreshold(int storyCount) {
    for (final entry in AppConstants.badgeThresholds.entries) {
      if (storyCount < entry.value) return entry.value;
    }
    return 100;
  }

  String _nextBadgeName(int storyCount) {
    for (final entry in AppConstants.badgeThresholds.entries) {
      if (storyCount < entry.value) return entry.key;
    }
    return 'Memory Master';
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final profile = appState.profile;
    final storyCount = _stories.length;
    final nextThreshold = _nextBadgeThreshold(storyCount);
    final nextBadge = _nextBadgeName(storyCount);

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: AppColors.cream,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            onPressed: () async {
              await SupabaseService.signOut();
              if (mounted) context.go('/login');
            },
          ),
        ],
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
                    // Profile hero
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                _uploading
                                    ? const CircleAvatar(
                                        radius: 44,
                                        backgroundColor:
                                            AppColors.creamDark,
                                        child:
                                            CircularProgressIndicator(
                                                color: AppColors
                                                    .warmOrange,
                                                strokeWidth: 2))
                                    : UserAvatar(
                                        imageUrl: profile?.avatarUrl,
                                        initials:
                                            profile?.initials ?? '?',
                                        size: 88),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: GestureDetector(
                                    onTap: _pickAndUploadAvatar,
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: AppColors.warmOrange,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                          Icons.camera_alt,
                                          color: Colors.white,
                                          size: 16),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (_editing)
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 200,
                                    child: TextField(
                                      controller: _nameCtrl,
                                      textAlign: TextAlign.center,
                                      decoration:
                                          const InputDecoration(
                                              isDense: true),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    onPressed: _saving
                                        ? null
                                        : _saveProfile,
                                    icon: _saving
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child:
                                                CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: AppColors
                                                        .warmOrange))
                                        : const Icon(Icons.check,
                                            color: AppColors.forestGreen),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        setState(() => _editing = false),
                                    icon: const Icon(Icons.close,
                                        color: AppColors.textMuted),
                                  ),
                                ],
                              )
                            else
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Text(
                                    profile?.displayName ?? 'Member',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Georgia',
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      _nameCtrl.text =
                                          profile?.displayName ?? '';
                                      setState(() => _editing = true);
                                    },
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            Text(
                              appState.user?.email ?? '',
                              style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceEvenly,
                              children: [
                                _ProfileStat(
                                  label: 'Points',
                                  value: '${profile?.points ?? 0}',
                                  icon: Icons.star,
                                  color: Colors.amber.shade700,
                                ),
                                _ProfileStat(
                                  label: 'Stories',
                                  value: '$storyCount',
                                  icon: Icons.menu_book,
                                  color: AppColors.warmOrange,
                                ),
                                _ProfileStat(
                                  label: 'Quests',
                                  value: '${_completions.length}',
                                  icon: Icons.emoji_events,
                                  color: AppColors.forestGreen,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Badges
                    const SectionHeader(title: '🏅 Badges'),
                    const SizedBox(height: 12),
                    if (_badges.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              const Text('No badges yet',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary)),
                              const SizedBox(height: 4),
                              Text(
                                'Share $nextThreshold stories to earn the $nextBadge badge!',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.4,
                        children: _badges.map((ub) {
                          final iconEmoji = AppConstants
                                  .badgeIcons[ub.badge?.name] ??
                              '🏅';
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Text(iconEmoji,
                                      style: const TextStyle(
                                          fontSize: 30)),
                                  const SizedBox(height: 6),
                                  Text(ub.badge?.name ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                          fontFamily: 'Georgia')),
                                  Text(ub.badge?.description ?? '',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMuted),
                                      textAlign: TextAlign.center),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                    // Next badge progress
                    if (storyCount < 100) ...[
                      const SizedBox(height: 12),
                      Card(
                        color: AppColors.creamDark,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Next: $nextBadge',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13)),
                                  Text('$storyCount/$nextThreshold',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textMuted)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: storyCount / nextThreshold,
                                  minHeight: 8,
                                  backgroundColor: AppColors.creamDarker,
                                  valueColor:
                                      const AlwaysStoppedAnimation(
                                          AppColors.warmOrange),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // My Stories
                    const SectionHeader(title: '📖 My Stories'),
                    const SizedBox(height: 12),
                    if (_stories.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(
                            child: Text('No stories yet.',
                                style: TextStyle(
                                    color: AppColors.textMuted)),
                          ),
                        ),
                      )
                    else
                      Card(
                        child: Column(
                          children: _stories.asMap().entries.map((e) {
                            final s = e.value;
                            final isLast = e.key == _stories.length - 1;
                            return Column(
                              children: [
                                ListTile(
                                  leading: s['cover_image'] != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: Image.network(
                                            s['cover_image'],
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(Icons.image,
                                                    color: AppColors
                                                        .textMuted),
                                          ))
                                      : const CircleAvatar(
                                          backgroundColor:
                                              AppColors.creamDark,
                                          child: Text('📖')),
                                  title: Text(s['title'],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14)),
                                  subtitle: Text(
                                    timeago.format(DateTime.parse(
                                        s['created_at'])),
                                    style: const TextStyle(
                                        fontSize: 12),
                                  ),
                                  onTap: () => context
                                      .push('/stories/${s['id']}'),
                                ),
                                if (!isLast)
                                  const Divider(
                                      height: 1, indent: 72),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    const SizedBox(height: 20),

                    // Quest history
                    const SectionHeader(title: '🏆 Quest History'),
                    const SizedBox(height: 12),
                    if (_completions.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                                'No quests completed yet.',
                                style: TextStyle(
                                    color: AppColors.textMuted)),
                          ),
                        ),
                      )
                    else
                      Card(
                        child: Column(
                          children: _completions.asMap().entries
                              .map((e) {
                            final c = e.value;
                            final isLast =
                                e.key == _completions.length - 1;
                            return Column(
                              children: [
                                ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor:
                                        AppColors.forestGreen,
                                    child: Text('🏆'),
                                  ),
                                  title: Text(
                                      c.quest?.title ?? 'Quest',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14)),
                                  subtitle: Text(
                                      'Completed ${timeago.format(c.completedAt)}',
                                      style: const TextStyle(
                                          fontSize: 12)),
                                  trailing: PointsBadge(
                                      points:
                                          c.quest?.rewardPoints ?? 0),
                                ),
                                if (!isLast)
                                  const Divider(
                                      height: 1, indent: 72),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _ProfileStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                fontFamily: 'Georgia')),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: AppColors.textMuted)),
      ],
    );
  }
}
