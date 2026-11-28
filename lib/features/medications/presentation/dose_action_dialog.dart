import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../auth/domain/user_profile.dart';
import '../../helper/application/helper_controller.dart';
import '../../helper/domain/helper_models.dart';
import '../../helper/presentation/helper_avatar.dart';
import '../application/medication_providers.dart';
import '../domain/medication.dart';

/// Warm in-app reminder view showing the animated helper reacting to
/// Taken / Snooze / Skip (with reason).
class DoseActionDialog extends ConsumerStatefulWidget {
  const DoseActionDialog({
    super.key,
    required this.item,
  });

  final TodayDoseItem item;

  @override
  ConsumerState<DoseActionDialog> createState() => _DoseActionDialogState();
}

class _DoseActionDialogState extends ConsumerState<DoseActionDialog> {
  HelperAnimationState _localHelperState = HelperAnimationState.encourage;
  String? _skipReason;
  bool _showSkipReasons = false;

  Future<void> _handleAction(DoseStatus status) async {
    final profile = ref.read(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final discreet = profile?.discreetMode ?? false;

    if (status == DoseStatus.taken) {
      HapticFeedback.mediumImpact();
      setState(() => _localHelperState = HelperAnimationState.celebrate);
      ref.read(helperControllerProvider.notifier).reactToEvent(
            HelperAppEvent.doseTaken,
            language: lang,
            condition: profile?.condition ?? ConditionProfile.general,
          );
    } else {
      setState(() => _localHelperState = HelperAnimationState.concerned);
      ref.read(helperControllerProvider.notifier).reactToEvent(
            status == DoseStatus.snoozed
                ? HelperAppEvent.doseSnoozed
                : HelperAppEvent.doseSkipped,
            language: lang,
          );
    }

    await ref.read(medicationRepositoryProvider).logDoseAction(
          medication: widget.item.medication,
          scheduledAt: widget.item.scheduledAt,
          status: status,
          discreetMode: discreet,
          language: lang,
          skipReason: _skipReason,
        );

    if (mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 550));
      if (mounted) Navigator.of(context).pop(status);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final l10n = AppLocalizations(Locale(lang));
    final med = widget.item.medication;
    final timeLabel = DateFormat.jm().format(widget.item.scheduledAt);
    final reasons = lang == 'sw'
        ? ['Niko nje ya nyumba', 'Sina chakula bado', 'Nilihisi kichefuchefu', 'Nimeshauriwa na daktari']
        : ['Away from home', 'Waiting for meal', 'Feeling unwell', 'Clinician advised'];

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HelperAvatar(
              state: _localHelperState,
              size: 88,
              helperName: profile?.helperName ?? 'Nuru',
              heroTag: null,
              reduceMotion: profile?.reduceMotion ?? false,
            ),
            const SizedBox(height: 12),
            Text(
              '${med.name} • ${med.dosage}',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              '$timeLabel${med.withFood ? (lang == 'sw' ? ' • na chakula' : ' • with food') : ''}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 18),
            if (!_showSkipReasons) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _handleAction(DoseStatus.taken),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(l10n.t('taken')),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _handleAction(DoseStatus.snoozed),
                      icon: const Icon(Icons.snooze_rounded),
                      label: Text(l10n.t('snooze')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _showSkipReasons = true),
                      icon: const Icon(Icons.fast_forward_rounded),
                      label: Text(l10n.t('skip')),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Text(
                lang == 'sw'
                    ? 'Sababu (si lazima—hakuna hukumu):'
                    : 'Optional reason (never judged):',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: reasons
                    .map(
                      (r) => ChoiceChip(
                        label: Text(r),
                        selected: _skipReason == r,
                        onSelected: (_) => setState(() => _skipReason = r),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => setState(() => _showSkipReasons = false),
                      child: const Text('Back'),
                    ),
                  ),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _handleAction(DoseStatus.skipped),
                      child: Text(l10n.t('skip')),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
