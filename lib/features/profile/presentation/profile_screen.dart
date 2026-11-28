import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../appointments/data/appointment_repository.dart';
import '../../health_log/data/health_log_repository.dart';
import '../../medications/application/medication_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    final profile = ref.read(userProfileProvider).valueOrNull;
    final meds = ref.read(medicationsStreamProvider).valueOrNull ?? const [];
    final sugars = ref.read(bloodSugarStreamProvider).valueOrNull ?? const [];
    final appts = ref.read(appointmentsStreamProvider).valueOrNull ?? const [];

    final exportJson = const JsonEncoder.withIndent('  ').convert({
      'exported_at': DateTime.now().toIso8601String(),
      'profile': profile?.toJson(),
      'medications': meds.map((m) => m.toJson()).toList(),
      'blood_sugar_readings': sugars.map((s) => s.toJson()).toList(),
      'appointments': appts.map((a) => a.toJson()).toList(),
    });

    await SharePlus.instance.share(
      ShareParams(
        text: exportJson,
        subject: 'Timely Meditimely Health Data Export',
      ),
    );
  }

  Future<void> _confirmDeleteData(BuildContext context, WidgetRef ref) async {
    final userId = ref.read(activeUserIdProvider);
    if (userId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All My Data?'),
        content: const Text(
          'This permanently erases your local medications, logs, blood sugar records, appointments, PIN, and sends a cleanup request to the server.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authRepositoryProvider).deleteAllUserData(userId);
      ref.read(activeUserIdProvider.notifier).state = null;
      ref.read(appUnlockedProvider.notifier).state = false;
      if (context.mounted) context.go('/welcome');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final l10n = AppLocalizations(Locale(lang));
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(title: Text(l10n.t('navProfile'))),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                if (profile != null) ...[
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          profile.displayName.isEmpty
                              ? 'U'
                              : profile.displayName[0].toUpperCase(),
                        ),
                      ),
                      title: Text(profile.displayName),
                      subtitle: Text(
                        '${profile.helperName} • ${profile.discreetMode ? 'Discreet Mode ON' : profile.condition.label(lang)}',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: profile.discreetMode,
                          onChanged: (v) => ref
                              .read(authRepositoryProvider)
                              .saveProfile(profile.copyWith(discreetMode: v)),
                          title: Text(l10n.t('discreetModeLabel')),
                          subtitle: Text(l10n.t('discreetModeHint')),
                        ),
                        SwitchListTile(
                          value: profile.language == 'sw',
                          onChanged: (v) => ref
                              .read(authRepositoryProvider)
                              .saveProfile(
                                profile.copyWith(language: v ? 'sw' : 'en'),
                              ),
                          title: const Text('Kiswahili Language'),
                        ),
                        SwitchListTile(
                          value: profile.reduceMotion,
                          onChanged: (v) => ref
                              .read(authRepositoryProvider)
                              .saveProfile(profile.copyWith(reduceMotion: v)),
                          title: const Text('Reduce motion animations'),
                        ),
                        SwitchListTile(
                          value: profile.highContrast,
                          onChanged: (v) => ref
                              .read(authRepositoryProvider)
                              .saveProfile(profile.copyWith(highContrast: v)),
                          title: const Text('High contrast accessibility'),
                        ),
                        SwitchListTile(
                          value: profile.clinicianReportConsented,
                          onChanged: (v) => ref
                              .read(authRepositoryProvider)
                              .saveProfile(
                                profile.copyWith(clinicianReportConsented: v),
                              ),
                          title: const Text('Share weekly report with clinician'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.brightness_6_outlined),
                        title: const Text('Appearance'),
                        trailing: DropdownButton<ThemeMode>(
                          value: themeMode,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(
                              value: ThemeMode.system,
                              child: Text('System'),
                            ),
                            DropdownMenuItem(
                              value: ThemeMode.light,
                              child: Text('Light'),
                            ),
                            DropdownMenuItem(
                              value: ThemeMode.dark,
                              child: Text('Dark'),
                            ),
                          ],
                          onChanged: (m) {
                            if (m != null) {
                              ref.read(themeModeProvider.notifier).state = m;
                            }
                          },
                        ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.group_outlined),
                        title: Text(l10n.t('caregivers')),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/caregivers'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.battery_saver_outlined),
                        title: const Text('Battery & Alarm Reliability'),
                        subtitle: const Text(
                          'Allow exact alarms so reminders fire on time',
                        ),
                        onTap: () => ref
                            .read(notificationServiceProvider)
                            .requestIgnoreBatteryOptimizations(),
                      ),
                      ListTile(
                        leading: const Icon(Icons.download_outlined),
                        title: const Text('Export My Health Data (JSON)'),
                        onTap: () => _exportData(context, ref),
                      ),
                      ListTile(
                        leading: Icon(
                          Icons.delete_forever_outlined,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        title: Text(
                          'Delete My Data',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        onTap: () => _confirmDeleteData(context, ref),
                      ),
                      ListTile(
                        leading: const Icon(Icons.logout_rounded),
                        title: const Text('Sign Out'),
                        onTap: () async {
                          await ref
                              .read(authRepositoryProvider)
                              .signOutLocalOnly();
                          ref.read(activeUserIdProvider.notifier).state = null;
                          ref.read(appUnlockedProvider.notifier).state = false;
                          if (context.mounted) context.go('/welcome');
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('medicalDisclaimerTitle'),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${l10n.t('medicalDisclaimerBody')}\n\nEmergency (Kenya/EA): ${AppConstants.kenyaEmergencyNumber} • Red Cross: ${AppConstants.kenyaRedCross}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
