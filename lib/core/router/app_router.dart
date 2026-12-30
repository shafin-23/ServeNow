
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/chat/presentation/screens/chat_inbox_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/notifications/presentation/screens/notification_screen.dart';
import '../../features/onboarding/presentation/screens/welcome_screen.dart';
import '../../features/profile/data/models/profile_model.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/services/presentation/screens/all_services_screen.dart';
import '../../features/services/presentation/screens/category_services_screen.dart';

class AppRouter {
  AppRouter._();

  static final _authRefreshNotifier = _AuthRefreshNotifier();

  static final GoRouter router = GoRouter(
    initialLocation: '/welcome',
    refreshListenable: _authRefreshNotifier,

    redirect: (context, state) {
      final session = Supabase.instance.client.auth.currentSession;
      final isLoggedIn = session != null;

      final isAuthRoute =
          state.matchedLocation == '/welcome' ||
              state.matchedLocation == '/login' ||
              state.matchedLocation == '/signup';

      if (!isLoggedIn && !isAuthRoute) {
        return '/welcome';
      }

      if (isLoggedIn && isAuthRoute) {
        return '/';
      }

      return null;
    },

    routes: [
      // Welcome / Onboarding
      GoRoute(
        path: '/welcome',
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),

      // Home
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),

      // Login
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      // Signup
      GoRoute(
        path: '/signup',
        name: 'signup',
        builder: (context, state) => const SignupScreen(),
      ),

      // Profile
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),

      // Edit Profile
      GoRoute(
        path: '/edit-profile',
        name: 'edit-profile',
        builder: (context, state) {
          final profile = state.extra as ProfileModel;

          return EditProfileScreen(profile: profile);
        },
      ),

      // Category Services
      GoRoute(
        path: '/category/:categoryId',
        name: 'category-services',
        builder: (context, state) {
          final categoryId =
          state.pathParameters['categoryId']!;

          final categoryName =
              state.uri.queryParameters['name'] ?? 'Services';

          return CategoryServicesScreen(
            categoryId: categoryId,
            categoryName: categoryName,
          );
        },
      ),

      // All Services / Search
      GoRoute(
        path: '/services',
        name: 'all-services',
        builder: (context, state) {
          final query = state.uri.queryParameters['q'] ?? '';
          final categoryId = state.uri.queryParameters['categoryId'];
          final openFilter = state.uri.queryParameters['filter'] == 'true';

          return AllServicesScreen(
            initialQuery: query,
            initialCategoryId: categoryId,
            openFilterOnStart: openFilter,
          );
        },
      ),

      // Notifications
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (context, state) => const NotificationScreen(),
      ),

      // Chat Inbox
      GoRoute(
        path: '/chat',
        name: 'chat',
        builder: (context, state) => const ChatInboxScreen(),
      ),
    ],
  );
}

class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier() {
    Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      notifyListeners();
    });
  }
}
