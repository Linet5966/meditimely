import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/refill_calculator.dart';
import '../application/medication_providers.dart';
import '../domain/medication.dart';
import 'add_medication_sheet.dart';

class MedicinesScreen extends ConsumerStatefulWidget {
  const MedicinesScreen({super.key});

  @override
  ConsumerState<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends ConsumerState<MedicinesScreen> {
  String _query = '';
  String _filter = 'all'; // all | refill

  Future<void> _showRefillDialog(Medication med) async {
    final ctrl = TextEditingController(
      text: (med.supplyTotalPills ?? 30).toString(),
    );
    final isReset = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Supply • ${med.name}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'New pill count',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () async {
              final count = int.tryParse(ctrl.text.trim()) ?? 30;
              await ref.read(medicationRepositoryProvider).updatePillCount(
                    medication: med,
                    newPillCount: count,
                    isRefillReset: false,
                  );
              if (ctx.mounted) Navigator.pop(ctx, false);
            },
            child: const Text('Correct Count'),
          ),
          FilledButton(
            onPressed: () async {
              final count = int.tryParse(ctrl.text.trim()) ?? 30;
              await ref.read(medicationRepositoryProvider).updatePillCount(
                    medication: med,
                    newPillCount: count,
                    isRefillReset: true,
                    nextPickupDate: DateTime.now().add(Duration(days: count)),
                  );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Refilled'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (isReset == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Supply reset! Refill reminder updated.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final l10n = AppLocalizations(Locale(lang));
    final meds = ref.watch(medicationsStreamProvider).valueOrNull ?? const [];
    final refillAlerts = ref.watch(refillAlertsProvider);
    final streak = ref.watch(adherenceStreakDaysProvider);
    final scheme = Theme.of(context).colorScheme;

    final filtered = meds.where((m) {
      final matchesQuery = _query.isEmpty ||
          m.name.toLowerCase().contains(_query.toLowerCase());
      final matchesFilter = _filter == 'all' || m.trackRefill;
      return matchesQuery && matchesFilter;
    }).toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(l10n.t('navMedicines')),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const AddMedicationSheet(),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: Text(l10n.t('addMedicine')),
                ),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            sliver: SliverList.list(
              children: [
                SearchAnchor.bar(
                  barHintText: lang == 'sw'
                      ? 'Tafuta dawa zako...'
                      : 'Search your medicines...',
                  onChanged: (v) => setState(() => _query = v),
                  suggestionsBuilder: (context, controller) {
                    return meds
                        .where(
                          (m) => m.name
                              .toLowerCase()
                              .contains(controller.text.toLowerCase()),
                        )
                        .map(
                          (m) => ListTile(
                            title: Text(m.name),
                            subtitle: Text(m.dosage),
                            onTap: () {
                              controller.closeView(m.name);
                              setState(() => _query = m.name);
                            },
                          ),
                        );
                  },
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'all',
                      label: Text(lang == 'sw' ? 'Zote' : 'All Medicines'),
                    ),
                    ButtonSegment(
                      value: 'refill',
                      label: Text(l10n.t('refillTracker')),
                    ),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (s) => setState(() => _filter = s.first),
                ),
                const SizedBox(height: 14),
                if (refillAlerts.isNotEmpty) ...[
                  Card(
                    color: scheme.primaryContainer.withValues(alpha: 0.45),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${l10n.t('refillTracker')} • $streak-day streak',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final item in refillAlerts) ...[
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${item.med.name} • ${item.status.pillsRemaining} pills',
                              ),
                              subtitle: Text(
                                '${item.status.daysRemaining} ${l10n.t('daysLeft')}'
                                '${item.med.clinicOrPharmacy != null ? ' • ${item.med.clinicOrPharmacy}' : ''}'
                                '${item.med.nextPickupDate != null ? ' • Pickup ${DateFormat.MMMd().format(item.med.nextPickupDate!)}' : ''}',
                              ),
                              trailing: FilledButton.tonal(
                                onPressed: () => _showRefillDialog(item.med),
                                child: Text(l10n.t('refilledButton')),
                              ),
                            ),
                            if (item.status.alertLevel != RefillAlertLevel.none)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  item.status.buildAlertMessage(
                                    medicationName: item.med.name,
                                    facilityName: item.med.clinicOrPharmacy,
                                    discreetMode: profile?.discreetMode ?? false,
                                    language: lang,
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: scheme.tertiary),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (filtered.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.medication_liquid_outlined,
                            size: 48,
                            color: scheme.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            lang == 'sw'
                                ? 'Bado hujaongeza dawa. Gusa "Ongeza Dawa" kuanza.'
                                : 'No medicines added yet. Tap "Add Medicine" to begin gently.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...filtered.map(
                    (med) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: scheme.secondaryContainer,
                          child: Icon(
                            med.form == MedicationForm.syrup
                                ? Icons.local_drink_outlined
                                : (med.form == MedicationForm.injection
                                    ? Icons.vaccines_outlined
                                    : Icons.medication_outlined),
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                        title: Text('${med.name} • ${med.dosage}'),
                        subtitle: Text(
                          '${med.scheduleTimes.join(', ')}'
                          '${med.withFood ? ' • with food' : ''}',
                        ),
                        trailing: med.trackRefill
                            ? IconButton(
                                icon: const Icon(Icons.edit_note_rounded),
                                tooltip: 'Adjust pill count',
                                onPressed: () => _showRefillDialog(med),
                              )
                            : null,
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
