import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/app_lock_screen.dart';
import '../../features/auth/presentation/clerk_sign_in_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/caregivers/presentation/caregivers_screen.dart';
import '../../features/home/presentation/main_shell.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../providers/app_providers.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final userId = ref.watch(activeUserIdProvider);
  final unlocked = ref.watch(appUnlockedProvider);

  return GoRouter(
    initialLocation: '/welcome',
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final isPublic = loc == '/welcome' || loc == '/sign-in';

      if (userId == null) {
        return isPublic ? null : '/welcome';
      }

      if (!unlocked && loc != '/lock' && loc != '/onboarding') {
        return '/lock';
      }

      if (userId != null && unlocked && isPublic) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (_, __) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (_, __) => const ClerkSignInScreen(),
      ),
      GoRoute(
        path: '/lock',
        builder: (_, __) => const AppLockScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) => const MainShell(),
      ),
      GoRoute(
        path: '/caregivers',
        builder: (_, __) => const CaregiversScreen(),
      ),
    ],
  );
});
