import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/assistant/assistant_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/onboarding_screen.dart';
import 'features/auth/reset_password_screen.dart';
import 'features/auth/signup_screen.dart';
import 'features/explore/explore_screen.dart';
import 'features/explore/peer_profile_screen.dart';
import 'features/explore/propose_screen.dart';
import 'features/home/home_shell.dart';
import 'features/leaderboard/leaderboard_screen.dart';
import 'features/messages/chat_screen.dart';
import 'features/messages/messages_screen.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/profile/edit_profile_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/profile/settings_screen.dart';
import 'features/sessions/review_screen.dart';
import 'features/sessions/session_detail_screen.dart';
import 'features/sessions/sessions_screen.dart';
import 'features/studio/studio_screen.dart';
import 'state/providers.dart';
import 'widgets/common.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// Auth-aware router. Rules:
/// - signed out -> /login (signup + reset allowed)
/// - signed in, profile loading -> /splash
/// - signed in, not onboarded -> /onboarding
/// - otherwise -> the app shell
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authStateProvider);
  final profile = ref.watch(myProfileProvider);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final user = auth.valueOrNull;
      final isAuthRoute = loc == '/login' || loc == '/signup' || loc == '/reset-password';

      // Study Studio works offline with no account, so guests can use it.
      final isStudioRoute = loc.startsWith('/studio');
      if (auth.isLoading) {
        return (loc == '/splash' || isStudioRoute) ? null : '/splash';
      }
      if (user == null) return (isAuthRoute || isStudioRoute) ? null : '/login';

      if (profile.isLoading) {
        return (loc == '/splash' || isStudioRoute) ? null : '/splash';
      }
      final me = profile.valueOrNull;
      if (me == null) return (loc == '/splash' || isStudioRoute) ? null : '/splash';
      if (!me.onboarded) {
        return (loc == '/onboarding' || isStudioRoute) ? null : '/onboarding';
      }
      if (isAuthRoute || loc == '/splash' || loc == '/onboarding') return '/explore';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const _SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
      GoRoute(path: '/reset-password', builder: (_, __) => const ResetPasswordScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/explore', builder: (_, __) => const ExploreScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/studio-home', builder: (_, __) => const StudioScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/sessions', builder: (_, __) => const SessionsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/messages', builder: (_, __) => const MessagesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/u/:userId',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => PeerProfileScreen(userId: state.pathParameters['userId']!),
      ),
      GoRoute(
        path: '/u/:userId/propose',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => ProposeScreen(
          userId: state.pathParameters['userId']!,
          preselectedSkill: state.uri.queryParameters['skill'],
        ),
      ),
      GoRoute(
        path: '/sessions/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => SessionDetailScreen(sessionId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/sessions/:id/review',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => ReviewScreen(sessionId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/messages/:sessionId',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => ChatScreen(sessionId: state.pathParameters['sessionId']!),
      ),
      GoRoute(
        path: '/studio',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const StudioScreen(),
      ),
      GoRoute(
        path: '/studio/focus',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const FocusTimerScreen(),
      ),
      GoRoute(
        path: '/studio/flashcards',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const FlashcardsScreen(),
      ),
      GoRoute(
        path: '/studio/roadmaps',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const RoadmapsScreen(),
      ),
      GoRoute(
        path: '/studio/goals',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const GoalsScreen(),
      ),
      GoRoute(
        path: '/assistant',
        builder: (_, __) => const AssistantScreen(),
      ),
      GoRoute(
        path: '/leaderboard',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const LeaderboardScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const SettingsScreen(),
      ),
    ],
  );
});

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Logo(),
            SizedBox(height: 20),
            Text(
              'SkillSwap Campus',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.8),
            ),
            SizedBox(height: 8),
            Text('Teach. Learn. Swap — free.', style: TextStyle(color: Color(0xFF64748B))),
            SizedBox(height: 28),
            SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3)),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF0284C7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 48),
    );
  }
}

/// Re-export so screens can show snackbars without extra imports.
void showMessage(BuildContext context, String message) => showSnack(context, message);
