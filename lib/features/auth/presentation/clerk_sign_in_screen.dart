import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/providers/app_providers.dart';

/// Renders Clerk's prebuilt sign-in / sign-up UI (`ClerkAuthentication`),
/// supporting email+password, email code, phone SMS OTP, Google, and MFA,
/// themed to Timely Meditimely's calming Material 3 palette.
class ClerkSignInScreen extends ConsumerWidget {
  const ClerkSignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    if (!AppConfig.isClerkConfigured) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sign In with Clerk')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.key_outlined, size: 56, color: scheme.primary),
              const SizedBox(height: 16),
              Text(
                'Clerk Publishable Key Needed',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Pass --dart-define=CLERK_PUBLISHABLE_KEY=pk_test_... to enable live Email, Phone OTP, Google, and MFA sign-in via Clerk.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () async {
                  const demoId = 'demo_amina_local';
                  await ref
                      .read(authRepositoryProvider)
                      .setActiveUserId(demoId, isDemo: true);
                  ref.read(activeUserIdProvider.notifier).state = demoId;
                  ref.read(appUnlockedProvider.notifier).state = true;
                  if (context.mounted) context.go('/onboarding');
                },
                child: const Text('Continue with Local Preview Account'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go('/welcome'),
                child: const Text('Back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Welcome to Meditimely'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/welcome'),
        ),
      ),
      body: SafeArea(
        child: Theme(
          data: Theme.of(context).copyWith(
            colorScheme: scheme,
          ),
          child: ClerkErrorListener(
            child: ClerkAuthBuilder(
              signedInBuilder: (context, authState) {
                final clerkUser = authState.user;
                WidgetsBinding.instance.addPostFrameCallback((_) async {
                  if (clerkUser == null) return;
                  final userId = clerkUser.id;
                  ref.read(clerkJwtGetterProvider.notifier).state = () async {
                    final token = await authState.sessionToken();
                    return token?.jwt;
                  };
                  await ref
                      .read(authRepositoryProvider)
                      .setActiveUserId(userId, isDemo: false);
                  ref.read(activeUserIdProvider.notifier).state = userId;
                  final profile = await ref
                      .read(authRepositoryProvider)
                      .loadProfile(userId);
                  if (!context.mounted) return;
                  if (profile == null) {
                    ref.read(appUnlockedProvider.notifier).state = true;
                    context.go('/onboarding');
                  } else {
                    final lockEnabled = await ref
                        .read(appLockServiceProvider)
                        .isLockEnabled();
                    if (!context.mounted) return;
                    if (lockEnabled) {
                      context.go('/lock');
                    } else {
                      ref.read(appUnlockedProvider.notifier).state = true;
                      context.go('/home');
                    }
                  }
                });
                return const Center(
                  child: CircularProgressIndicator(),
                );
              },
              signedOutBuilder: (context, authState) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: ClerkAuthentication(),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
