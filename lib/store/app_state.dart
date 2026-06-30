import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';

class AppState extends ChangeNotifier {
  User? _user;
  UserProfile? _profile;
  Family? _family;
  bool _loading = true;
  int _unreadNotifications = 0;

  User? get user => _user;
  UserProfile? get profile => _profile;
  Family? get family => _family;
  bool get loading => _loading;
  bool get isAuthenticated => _user != null;
  int get unreadNotifications => _unreadNotifications;

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();

    final session = SupabaseService.client.auth.currentSession;
    if (session != null) {
      _user = session.user;
      await _loadUserData();
    }

    _loading = false;
    notifyListeners();

    SupabaseService.client.auth.onAuthStateChange.listen((data) async {
      final event = data.event;
      if (event == AuthChangeEvent.signedIn) {
        _user = data.session?.user;
        await _loadUserData();
        notifyListeners();
      } else if (event == AuthChangeEvent.signedOut) {
        _user = null;
        _profile = null;
        _family = null;
        _unreadNotifications = 0;
        notifyListeners();
      }
    });
  }

  Future<void> _loadUserData() async {
    if (_user == null) return;
    try {
      _profile = await SupabaseService.getProfile(_user!.id);
      _family = await SupabaseService.getUserFamily(_user!.id);
      await _loadUnreadCount();
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  Future<void> refreshProfile() async {
    if (_user == null) return;
    _profile = await SupabaseService.getProfile(_user!.id);
    notifyListeners();
  }

  Future<void> refreshFamily() async {
    if (_user == null) return;
    _family = await SupabaseService.getUserFamily(_user!.id);
    notifyListeners();
  }

  Future<void> _loadUnreadCount() async {
    if (_user == null) return;
    final notifs = await SupabaseService.getNotifications(_user!.id);
    _unreadNotifications = notifs.where((n) => !n.read).length;
    notifyListeners();
  }

  void incrementUnread() {
    _unreadNotifications++;
    notifyListeners();
  }

  Future<void> markAllRead() async {
    if (_user == null) return;
    await SupabaseService.markAllNotificationsRead(_user!.id);
    _unreadNotifications = 0;
    notifyListeners();
  }
}
