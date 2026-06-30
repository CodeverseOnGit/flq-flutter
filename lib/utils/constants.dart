class AppConstants {
  // ── Supabase ──────────────────────────────────────────────
  // Replace these with your actual Supabase credentials
  static const supabaseUrl = 'YOUR_SUPABASE_URL';
  static const supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';

  // ── Points ────────────────────────────────────────────────
  static const pointsPerStory = 20;
  static const pointsPerComment = 5;
  static const pointsPerReaction = 1;
  static const pointsPerQuest = 50;

  // ── Badge thresholds ──────────────────────────────────────
  static const badgeThresholds = {
    'Storyteller': 10,
    'Historian': 25,
    'Legacy Keeper': 50,
    'Memory Master': 100,
  };

  static const badgeIcons = {
    'Storyteller': '📖',
    'Historian': '🏛️',
    'Legacy Keeper': '🗝️',
    'Memory Master': '🧠',
  };

  // ── Reactions ─────────────────────────────────────────────
  static const reactions = ['❤️', '😄', '😢', '🎉', '👏', '🥰'];
}
