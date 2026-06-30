class UserProfile {
  final String id;
  final String? fullName;
  final String? avatarUrl;
  final int points;
  final DateTime createdAt;

  UserProfile({
    required this.id,
    this.fullName,
    this.avatarUrl,
    this.points = 0,
    required this.createdAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'],
        fullName: json['full_name'],
        avatarUrl: json['avatar_url'],
        points: json['points'] ?? 0,
        createdAt: DateTime.parse(json['created_at']),
      );

  String get displayName => fullName ?? 'Family Member';
  String get initials => displayName.isNotEmpty ? displayName[0].toUpperCase() : '?';
}

class Family {
  final String id;
  final String name;
  final String inviteCode;
  final String? createdBy;
  final DateTime createdAt;

  Family({
    required this.id,
    required this.name,
    required this.inviteCode,
    this.createdBy,
    required this.createdAt,
  });

  factory Family.fromJson(Map<String, dynamic> json) => Family(
        id: json['id'],
        name: json['name'],
        inviteCode: json['invite_code'],
        createdBy: json['created_by'],
        createdAt: DateTime.parse(json['created_at']),
      );
}

class FamilyMember {
  final String id;
  final String familyId;
  final String userId;
  final DateTime joinedAt;
  final UserProfile? profile;

  FamilyMember({
    required this.id,
    required this.familyId,
    required this.userId,
    required this.joinedAt,
    this.profile,
  });

  factory FamilyMember.fromJson(Map<String, dynamic> json) => FamilyMember(
        id: json['id'],
        familyId: json['family_id'],
        userId: json['user_id'],
        joinedAt: DateTime.parse(json['joined_at']),
        profile: json['profiles'] != null
            ? UserProfile.fromJson(json['profiles'])
            : null,
      );
}

class Story {
  final String id;
  final String familyId;
  final String authorId;
  final String title;
  final String? prompt;
  final String content;
  final String? coverImage;
  final DateTime createdAt;
  final UserProfile? author;
  final List<StoryTag> tags;
  final List<Reaction> reactions;
  final int commentCount;

  Story({
    required this.id,
    required this.familyId,
    required this.authorId,
    required this.title,
    this.prompt,
    required this.content,
    this.coverImage,
    required this.createdAt,
    this.author,
    this.tags = const [],
    this.reactions = const [],
    this.commentCount = 0,
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    final tagsJson = json['story_tags'] as List<dynamic>? ?? [];
    final reactionsJson = json['reactions'] as List<dynamic>? ?? [];
    final commentsJson = json['comments'] as List<dynamic>? ?? [];

    return Story(
      id: json['id'],
      familyId: json['family_id'],
      authorId: json['author_id'],
      title: json['title'],
      prompt: json['prompt'],
      content: json['content'],
      coverImage: json['cover_image'],
      createdAt: DateTime.parse(json['created_at']),
      author: json['profiles'] != null
          ? UserProfile.fromJson(json['profiles'])
          : null,
      tags: tagsJson.map((t) => StoryTag.fromJson(t)).toList(),
      reactions: reactionsJson.map((r) => Reaction.fromJson(r)).toList(),
      commentCount: commentsJson.isNotEmpty && commentsJson[0] is Map
          ? (commentsJson[0]['count'] ?? 0)
          : commentsJson.length,
    );
  }
}

class StoryTag {
  final String id;
  final String storyId;
  final String tag;

  StoryTag({required this.id, required this.storyId, required this.tag});

  factory StoryTag.fromJson(Map<String, dynamic> json) => StoryTag(
        id: json['id'],
        storyId: json['story_id'],
        tag: json['tag'],
      );
}

class Comment {
  final String id;
  final String storyId;
  final String authorId;
  final String content;
  final DateTime createdAt;
  final UserProfile? author;

  Comment({
    required this.id,
    required this.storyId,
    required this.authorId,
    required this.content,
    required this.createdAt,
    this.author,
  });

  factory Comment.fromJson(Map<String, dynamic> json) => Comment(
        id: json['id'],
        storyId: json['story_id'],
        authorId: json['author_id'],
        content: json['content'],
        createdAt: DateTime.parse(json['created_at']),
        author: json['profiles'] != null
            ? UserProfile.fromJson(json['profiles'])
            : null,
      );
}

class Reaction {
  final String id;
  final String storyId;
  final String userId;
  final String emoji;

  Reaction({
    required this.id,
    required this.storyId,
    required this.userId,
    required this.emoji,
  });

  factory Reaction.fromJson(Map<String, dynamic> json) => Reaction(
        id: json['id'],
        storyId: json['story_id'],
        userId: json['user_id'],
        emoji: json['emoji'],
      );
}

class Quest {
  final String id;
  final String title;
  final String description;
  final int rewardPoints;
  final bool active;

  Quest({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardPoints,
    this.active = true,
  });

  factory Quest.fromJson(Map<String, dynamic> json) => Quest(
        id: json['id'],
        title: json['title'],
        description: json['description'],
        rewardPoints: json['reward_points'] ?? 50,
        active: json['active'] ?? true,
      );
}

class QuestCompletion {
  final String id;
  final String questId;
  final String userId;
  final DateTime completedAt;
  final Quest? quest;

  QuestCompletion({
    required this.id,
    required this.questId,
    required this.userId,
    required this.completedAt,
    this.quest,
  });

  factory QuestCompletion.fromJson(Map<String, dynamic> json) =>
      QuestCompletion(
        id: json['id'],
        questId: json['quest_id'],
        userId: json['user_id'],
        completedAt: DateTime.parse(json['completed_at']),
        quest: json['quests'] != null ? Quest.fromJson(json['quests']) : null,
      );
}

class AppNotification {
  final String id;
  final String userId;
  final String message;
  final bool read;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.userId,
    required this.message,
    required this.read,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'],
        userId: json['user_id'],
        message: json['message'],
        read: json['read'] ?? false,
        createdAt: DateTime.parse(json['created_at']),
      );
}

class Badge {
  final String id;
  final String name;
  final String description;
  final String? icon;

  Badge({
    required this.id,
    required this.name,
    required this.description,
    this.icon,
  });

  factory Badge.fromJson(Map<String, dynamic> json) => Badge(
        id: json['id'],
        name: json['name'],
        description: json['description'],
        icon: json['icon'],
      );
}

class UserBadge {
  final String id;
  final String userId;
  final String badgeId;
  final DateTime earnedAt;
  final Badge? badge;

  UserBadge({
    required this.id,
    required this.userId,
    required this.badgeId,
    required this.earnedAt,
    this.badge,
  });

  factory UserBadge.fromJson(Map<String, dynamic> json) => UserBadge(
        id: json['id'],
        userId: json['user_id'],
        badgeId: json['badge_id'],
        earnedAt: DateTime.parse(json['earned_at']),
        badge: json['badges'] != null ? Badge.fromJson(json['badges']) : null,
      );
}

class FamilyStats {
  final int stories;
  final int members;
  final int quests;

  FamilyStats({this.stories = 0, this.members = 0, this.quests = 0});
}
