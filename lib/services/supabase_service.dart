import 'dart:io';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../utils/constants.dart';

class SupabaseService {
  static final _client = Supabase.instance.client;

  static SupabaseClient get client => _client;

  // ── AUTH ────────────────────────────────────────────────────
  static User? get currentUser => _client.auth.currentUser;
  static String? get currentUserId => currentUser?.id;

  static Future<AuthResponse> signUp(
      String email, String password, String fullName) async {
    final res = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
    if (res.user != null) {
      await _client.from('profiles').upsert({
        'id': res.user!.id,
        'full_name': fullName,
        'points': 0,
      });
    }
    return res;
  }

  static Future<AuthResponse> signIn(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  static Future<void> signOut() => _client.auth.signOut();

  static Future<void> resetPassword(String email) =>
      _client.auth.resetPasswordForEmail(email);

  // ── PROFILE ─────────────────────────────────────────────────
  static Future<UserProfile?> getProfile(String userId) async {
    final res =
        await _client.from('profiles').select().eq('id', userId).single();
    return UserProfile.fromJson(res);
  }

  static Future<UserProfile> updateProfile(
      String userId, Map<String, dynamic> updates) async {
    final res = await _client
        .from('profiles')
        .update(updates)
        .eq('id', userId)
        .select()
        .single();
    return UserProfile.fromJson(res);
  }

  static Future<String> uploadAvatar(String userId, File file) async {
    final ext = file.path.split('.').last;
    final path = 'avatars/$userId.$ext';
    await _client.storage.from('avatars').upload(path, file,
        fileOptions: const FileOptions(upsert: true));
    final url = _client.storage.from('avatars').getPublicUrl(path);
    await _client
        .from('profiles')
        .update({'avatar_url': url}).eq('id', userId);
    return url;
  }

  static Future<void> addPoints(String userId, int points) async {
    final profile = await getProfile(userId);
    if (profile == null) return;
    final newPoints = profile.points + points;
    await _client
        .from('profiles')
        .update({'points': newPoints}).eq('id', userId);
    await checkAndAwardBadges(userId);
  }

  static Future<void> checkAndAwardBadges(String userId) async {
    final stories = await _client
        .from('stories')
        .select('id')
        .eq('author_id', userId);
    final count = (stories as List).length;

    for (final entry in AppConstants.badgeThresholds.entries) {
      if (count >= entry.value) {
        final badgeRes = await _client
            .from('badges')
            .select('id')
            .eq('name', entry.key)
            .maybeSingle();
        if (badgeRes != null) {
          await _client.from('user_badges').upsert(
              {'user_id': userId, 'badge_id': badgeRes['id']},
              ignoreDuplicates: true);
        }
      }
    }
  }

  static Future<List<UserBadge>> getUserBadges(String userId) async {
    final res = await _client
        .from('user_badges')
        .select('*, badges(*)')
        .eq('user_id', userId);
    return (res as List).map((j) => UserBadge.fromJson(j)).toList();
  }

  // ── FAMILY ──────────────────────────────────────────────────
  static String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random();
    return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  static Future<Family> createFamily(String name, String userId) async {
    final code = _generateInviteCode();
    final res = await _client
        .from('families')
        .insert({'name': name, 'invite_code': code, 'created_by': userId})
        .select()
        .single();
    final family = Family.fromJson(res);
    await _client.from('family_members')
        .insert({'family_id': family.id, 'user_id': userId});
    return family;
  }

  static Future<Family> joinFamily(String inviteCode, String userId) async {
    final res = await _client
        .from('families')
        .select()
        .eq('invite_code', inviteCode.toUpperCase())
        .single();
    final family = Family.fromJson(res);

    final existing = await _client
        .from('family_members')
        .select('id')
        .eq('family_id', family.id)
        .eq('user_id', userId)
        .maybeSingle();
    if (existing != null) throw Exception('Already a member of this family');

    await _client.from('family_members')
        .insert({'family_id': family.id, 'user_id': userId});
    return family;
  }

  static Future<Family?> getUserFamily(String userId) async {
    final res = await _client
        .from('family_members')
        .select('families(*)')
        .eq('user_id', userId)
        .maybeSingle();
    if (res == null || res['families'] == null) return null;
    return Family.fromJson(res['families']);
  }

  static Future<List<FamilyMember>> getFamilyMembers(String familyId) async {
    final res = await _client
        .from('family_members')
        .select('*, profiles(*)')
        .eq('family_id', familyId);
    return (res as List).map((j) => FamilyMember.fromJson(j)).toList();
  }

  static Future<FamilyStats> getFamilyStats(String familyId) async {
    final members = await _client
        .from('family_members')
        .select('user_id')
        .eq('family_id', familyId);
    final memberIds =
        (members as List).map((m) => m['user_id'] as String).toList();

    final stories = await _client
        .from('stories')
        .select('id')
        .eq('family_id', familyId);

    int questCount = 0;
    if (memberIds.isNotEmpty) {
      final quests = await _client
          .from('quest_completions')
          .select('id')
          .inFilter('user_id', memberIds);
      questCount = (quests as List).length;
    }

    return FamilyStats(
      stories: (stories as List).length,
      members: memberIds.length,
      quests: questCount,
    );
  }

  // ── STORIES ─────────────────────────────────────────────────
  static Future<Story> createStory({
    required String familyId,
    required String authorId,
    required String title,
    String? prompt,
    required String content,
    List<String> tags = const [],
  }) async {
    final res = await _client
        .from('stories')
        .insert({
          'family_id': familyId,
          'author_id': authorId,
          'title': title,
          'prompt': prompt,
          'content': content,
        })
        .select()
        .single();
    final story = Story.fromJson(res);

    if (tags.isNotEmpty) {
      await _client.from('story_tags').insert(
          tags.map((t) => {'story_id': story.id, 'tag': t}).toList());
    }

    await addPoints(authorId, AppConstants.pointsPerStory);
    await _notifyFamilyMembers(
        familyId, authorId, 'shared a new story: "$title"');

    return story;
  }

  static Future<String> uploadStoryImage(String storyId, File file) async {
    final ext = file.path.split('.').last;
    final path = 'stories/$storyId.$ext';
    await _client.storage.from('story-images').upload(path, file,
        fileOptions: const FileOptions(upsert: true));
    final url = _client.storage.from('story-images').getPublicUrl(path);
    await _client
        .from('stories')
        .update({'cover_image': url}).eq('id', storyId);
    return url;
  }

  static Future<List<Story>> getFamilyStories(String familyId,
      {String search = '', int page = 0, int limit = 15}) async {
    var query = _client
        .from('stories')
        .select(
            '*, profiles!stories_author_id_fkey(*), story_tags(*), reactions(*)')
        .eq('family_id', familyId)
        .order('created_at', ascending: false)
        .range(page * limit, page * limit + limit - 1);

    if (search.isNotEmpty) {
      query = query.or('title.ilike.%$search%,content.ilike.%$search%');
    }

    final res = await query;
    return (res as List).map((j) => Story.fromJson(j)).toList();
  }

  static Future<Story> getStory(String storyId) async {
    final res = await _client
        .from('stories')
        .select(
            '*, profiles!stories_author_id_fkey(*), story_tags(*), reactions(*, profiles(*)), comments(*, profiles!comments_author_id_fkey(*))')
        .eq('id', storyId)
        .single();
    return Story.fromJson(res);
  }

  static Future<List<Comment>> getStoryComments(String storyId) async {
    final res = await _client
        .from('comments')
        .select('*, profiles!comments_author_id_fkey(*)')
        .eq('story_id', storyId)
        .order('created_at', ascending: true);
    return (res as List).map((j) => Comment.fromJson(j)).toList();
  }

  static Future<void> deleteStory(String storyId) =>
      _client.from('stories').delete().eq('id', storyId);

  static Future<void> addReaction(
      String storyId, String userId, String emoji) async {
    final existing = await _client
        .from('reactions')
        .select('id')
        .eq('story_id', storyId)
        .eq('user_id', userId)
        .eq('emoji', emoji)
        .maybeSingle();

    if (existing != null) {
      await _client.from('reactions').delete().eq('id', existing['id']);
    } else {
      await _client.from('reactions').insert(
          {'story_id': storyId, 'user_id': userId, 'emoji': emoji});
      await addPoints(userId, AppConstants.pointsPerReaction);
    }
  }

  static Future<Comment> addComment(
      String storyId, String authorId, String content, String familyId) async {
    final res = await _client
        .from('comments')
        .insert(
            {'story_id': storyId, 'author_id': authorId, 'content': content})
        .select('*, profiles!comments_author_id_fkey(*)')
        .single();
    await addPoints(authorId, AppConstants.pointsPerComment);
    return Comment.fromJson(res);
  }

  static Future<List<Story>> getTimelineStories(String familyId) async {
    final res = await _client
        .from('stories')
        .select(
            '*, profiles!stories_author_id_fkey(*), story_tags(*), reactions(*)')
        .eq('family_id', familyId)
        .order('created_at', ascending: true);
    return (res as List).map((j) => Story.fromJson(j)).toList();
  }

  // ── QUESTS ──────────────────────────────────────────────────
  static Future<List<Quest>> getActiveQuests() async {
    final res = await _client
        .from('quests')
        .select()
        .eq('active', true)
        .order('created_at', ascending: false);
    return (res as List).map((j) => Quest.fromJson(j)).toList();
  }

  static Future<List<QuestCompletion>> getUserCompletions(
      String userId) async {
    final res = await _client
        .from('quest_completions')
        .select('*, quests(*)')
        .eq('user_id', userId);
    return (res as List).map((j) => QuestCompletion.fromJson(j)).toList();
  }

  static Future<void> completeQuest(String questId, String userId) async {
    final quest =
        await _client.from('quests').select().eq('id', questId).single();
    await _client.from('quest_completions')
        .insert({'quest_id': questId, 'user_id': userId});
    await addPoints(userId, quest['reward_points'] ?? 50);

    final familyMember = await _client
        .from('family_members')
        .select('family_id')
        .eq('user_id', userId)
        .maybeSingle();
    if (familyMember != null) {
      await _notifyFamilyMembers(familyMember['family_id'], userId,
          'completed the quest: "${quest['title']}"');
    }
  }

  // ── NOTIFICATIONS ───────────────────────────────────────────
  static Future<List<AppNotification>> getNotifications(String userId) async {
    final res = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(50);
    return (res as List).map((j) => AppNotification.fromJson(j)).toList();
  }

  static Future<void> markNotificationRead(String id) =>
      _client.from('notifications').update({'read': true}).eq('id', id);

  static Future<void> markAllNotificationsRead(String userId) =>
      _client.from('notifications').update({'read': true}).eq('user_id', userId);

  static Future<void> _notifyFamilyMembers(
      String familyId, String excludeUserId, String message) async {
    final profile = await getProfile(excludeUserId);
    final name = profile?.displayName ?? 'Someone';

    final members = await _client
        .from('family_members')
        .select('user_id')
        .eq('family_id', familyId)
        .neq('user_id', excludeUserId);

    for (final m in members as List) {
      await _client.from('notifications').insert(
          {'user_id': m['user_id'], 'message': '$name $message', 'read': false});
    }
  }

  static RealtimeChannel subscribeToNotifications(
      String userId, void Function(dynamic) onInsert) {
    return _client
        .channel('notifications:$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId),
          callback: (payload) => onInsert(payload.newRecord),
        )
        .subscribe();
  }
}
