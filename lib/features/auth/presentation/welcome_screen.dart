import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../helper/domain/helper_models.dart';
import '../../helper/presentation/helper_avatar.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              scheme.primaryContainer.withValues(alpha: 0.45),
              scheme.surface,
              scheme.secondaryContainer.withValues(alpha: 0.25),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Center(
                  child: const HelperAvatar(
                    state: HelperAnimationState.wave,
                    size: 164,
                    helperName: 'Nuru',
                    reduceMotion: false,
                  )
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .scale(begin: const Offset(0.9, 0.9)),
                ),
                const SizedBox(height: 28),
                Text(
                  AppConfig.appName,
                  textAlign: TextAlign.center,
                  style: textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.t('welcomeTitle'),
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.12),
                const SizedBox(height: 14),
                Text(
                  l10n.t('welcomeSubtitle'),
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ).animate().fadeIn(delay: 250.ms),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: CalmDecorations.glassCard(scheme),
                  child: Row(
                    children: [
                      Icon(Icons.shield_outlined, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Private by design • PIN/Biometric lock • Discreet mode ready',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.go('/sign-in'),
                  icon: const Icon(Icons.verified_user_outlined),
                  label: Text(l10n.t('getStarted')),
                ),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    const demoId = 'demo_amina_local';
                    await ref
                        .read(authRepositoryProvider)
                        .setActiveUserId(demoId, isDemo: true);
                    ref.read(activeUserIdProvider.notifier).state = demoId;
                    ref.read(appUnlockedProvider.notifier).state = true;
                    if (context.mounted) {
                      context.go('/onboarding');
                    }
                  },
                  icon: const Icon(Icons.explore_outlined),
                  label: Text(l10n.t('offlineDemo')),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
