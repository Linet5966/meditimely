import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../domain/pregnancy_profile.dart';

class PregnancyJourneyCard extends StatelessWidget {
  const PregnancyJourneyCard({
    super.key,
    required this.dueDate,
    required this.language,
    required this.onClinicVisitDone,
  });

  final DateTime dueDate;
  final String language;
  final VoidCallback onClinicVisitDone;

  @override
  Widget build(BuildContext context) {
    final snapshot = PregnancySnapshot.fromDueDate(dueDate);
    final l10n = AppLocalizations(Locale(language));
    final scheme = Theme.of(context).colorScheme;

    return Card(
      color: scheme.tertiaryContainer.withValues(alpha: 0.42),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.favorite_outline_rounded, color: scheme.tertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l10n.t('pregnancyJourney')} • Week ${snapshot.gestationalWeek}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(label: Text('Trimester ${snapshot.trimester}')),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              snapshot.tip(language),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  '${snapshot.daysUntilDue} days to due date',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: onClinicVisitDone,
                  icon: const Icon(Icons.task_alt_rounded),
                  label: Text(l10n.t('clinicVisitDone')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
