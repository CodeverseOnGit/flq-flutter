import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'utils/constants.dart';
import 'theme/app_theme.dart';
import 'store/app_state.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/family/family_screen.dart';
import 'screens/stories/stories_screen.dart';
import 'screens/stories/story_detail_screen.dart';
import 'screens/stories/create_story_screen.dart';
import 'screens/timeline/timeline_screen.dart';
import 'screens/quests/quests_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'widgets/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    anonKey: AppConstants.supabaseAnonKey,
  );

  runApp(const FamilyLegacyApp());
}

class FamilyLegacyApp extends StatelessWidget {
  const FamilyLegacyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..initialize(),
      child: Consumer<AppState>(
        builder: (context, state, _) {
          final router = _buildRouter(state);
          return MaterialApp.router(
            title: 'Family Legacy Quest',
            theme: AppTheme.theme,
            routerConfig: router,
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }

  GoRouter _buildRouter(AppState state) {
    return GoRouter(
      initialLocation: '/dashboard',
      redirect: (context, routerState) {
        if (state.loading) return null;
        final isAuth = state.isAuthenticated;
        final isAuthRoute = routerState.matchedLocation.startsWith('/login') ||
            routerState.matchedLocation.startsWith('/signup') ||
            routerState.matchedLocation.startsWith('/forgot-password');
        if (!isAuth && !isAuthRoute) return '/login';
        if (isAuth && isAuthRoute) return '/dashboard';
        return null;
      },
      refreshListenable: state,
      routes: [
        // Auth routes
        GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
        GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
        GoRoute(
            path: '/forgot-password',
            builder: (_, __) => const ForgotPasswordScreen()),

        // App shell with bottom nav
        ShellRoute(
          builder: (context, state, child) => MainShell(child: child),
          routes: [
            GoRoute(
                path: '/dashboard',
                builder: (_, __) => const DashboardScreen()),
            GoRoute(path: '/family', builder: (_, __) => const FamilyScreen()),
            GoRoute(
                path: '/stories', builder: (_, __) => const StoriesScreen()),
            GoRoute(
                path: '/timeline',
                builder: (_, __) => const TimelineScreen()),
            GoRoute(
                path: '/quests', builder: (_, __) => const QuestsScreen()),
            GoRoute(
                path: '/profile',
                builder: (_, __) => const ProfileScreen()),
            GoRoute(
                path: '/notifications',
                builder: (_, __) => const NotificationsScreen()),
          ],
        ),

        // Full-screen routes outside shell
        GoRoute(
          path: '/stories/:id',
          builder: (_, state) =>
              StoryDetailScreen(storyId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/stories/new',
          builder: (_, __) => const CreateStoryScreen(),
        ),
      ],
    );
  }
}
