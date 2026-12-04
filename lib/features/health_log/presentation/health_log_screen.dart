import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/blood_sugar_evaluator.dart';
import '../data/health_log_repository.dart';
import '../domain/blood_sugar_reading.dart';

class HealthLogScreen extends ConsumerStatefulWidget {
  const HealthLogScreen({super.key});

  @override
  ConsumerState<HealthLogScreen> createState() => _HealthLogScreenState();
}

class _HealthLogScreenState extends ConsumerState<HealthLogScreen> {
  String _unit = 'mmol/L';

  void _openNumberPadSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SugarNumberPadSheet(initialUnit: _unit),
    );
  }

  void _openScheduleTestDialog() async {
    final profile = ref.read(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    const selectedContext = SugarContext.fasting;
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 7, minute: 0),
    );
    if (picked == null || !mounted) return;

    final now = DateTime.now();
    var target = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
    if (target.isBefore(now)) target = target.add(const Duration(days: 1));

    await ref.read(healthLogRepositoryProvider).scheduleSugarTestReminder(
          context: selectedContext,
          when: target,
          discreetMode: profile?.discreetMode ?? false,
          language: lang,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Blood sugar check reminder set for ${picked.format(context)}.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final l10n = AppLocalizations(Locale(lang));
    final readings = ref.watch(bloodSugarStreamProvider).valueOrNull ?? const [];
    final scheme = Theme.of(context).colorScheme;

    final chartItems = readings.take(14).toList().reversed.toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(l10n.t('navHealth')),
            actions: [
              IconButton(
                onPressed: _openScheduleTestDialog,
                tooltip: 'Schedule test reminder',
                icon: const Icon(Icons.alarm_add_outlined),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.tonalIcon(
                  onPressed: _openNumberPadSheet,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.t('logBloodSugar')),
                ),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'mmol/L', label: Text('mmol/L')),
                    ButtonSegment(value: 'mg/dL', label: Text('mg/dL')),
                  ],
                  selected: {_unit},
                  onSelectionChanged: (s) => setState(() => _unit = s.first),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang == 'sw'
                              ? 'Mwenendo wa Sukari'
                              : 'Blood Sugar Trend',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 200,
                          child: chartItems.isEmpty
                              ? Center(
                                  child: Text(
                                    lang == 'sw'
                                        ? 'Bado hakuna vipimo. Gusa "Rekodi Sukari" kuanza.'
                                        : 'No readings yet. Tap "Log Blood Sugar" to add your first check.',
                                    textAlign: TextAlign.center,
                                  ),
                                )
                              : LineChart(
                                  LineChartData(
                                    gridData: const FlGridData(show: true),
                                    titlesData: const FlTitlesData(
                                      topTitles: AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false),
                                      ),
                                      rightTitles: AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false),
                                      ),
                                    ),
                                    borderData: FlBorderData(show: false),
                                    lineBarsData: [
                                      LineChartBarData(
                                        isCurved: true,
                                        color: scheme.primary,
                                        barWidth: 3.5,
                                        dotData: const FlDotData(show: true),
                                        belowBarData: BarAreaData(
                                          show: true,
                                          color: scheme.primary
                                              .withValues(alpha: 0.14),
                                        ),
                                        spots: [
                                          for (var i = 0;
                                              i < chartItems.length;
                                              i++)
                                            FlSpot(
                                              i.toDouble(),
                                              double.parse(
                                                BloodSugarEvaluator.fromMmol(
                                                  chartItems[i].valueMmol,
                                                  _unit,
                                                ).toStringAsFixed(1),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ...readings.map((r) {
                  final eval = BloodSugarEvaluator.evaluate(
                    valueMmol: r.valueMmol,
                    context: r.context.code,
                    language: lang,
                    lowThresholdMmol:
                        profile?.sugarLowThreshold ?? AppConstants.lowMmol,
                    highThresholdMmol: profile?.sugarHighThreshold ??
                        AppConstants.highPostMealMmol,
                  );
                  final displayVal =
                      BloodSugarEvaluator.fromMmol(r.valueMmol, _unit);
                  final badgeColor = switch (eval.level) {
                    BloodSugarLevel.inRange => scheme.secondary,
                    BloodSugarLevel.low ||
                    BloodSugarLevel.elevated =>
                      AppConstants.severeLowMmol > 0 ? Colors.amber : scheme.tertiary,
                    BloodSugarLevel.severeLow ||
                    BloodSugarLevel.severeHigh =>
                      scheme.error,
                  };

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: badgeColor.withValues(alpha: 0.2),
                        child: Icon(Icons.water_drop_outlined, color: badgeColor),
                      ),
                      title: Text(
                        '${displayVal.toStringAsFixed(_unit == 'mmol/L' ? 1 : 0)} $_unit • ${r.context.label(lang)}',
                      ),
                      subtitle: Text(
                        '${DateFormat.MMMd().add_jm().format(r.recordedAt)}\n${eval.headline}: ${eval.guidance}',
                      ),
                      isThreeLine: true,
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SugarNumberPadSheet extends ConsumerStatefulWidget {
  const _SugarNumberPadSheet({required this.initialUnit});

  final String initialUnit;

  @override
  ConsumerState<_SugarNumberPadSheet> createState() =>
      _SugarNumberPadSheetState();
}

class _SugarNumberPadSheetState extends ConsumerState<_SugarNumberPadSheet> {
  String _digits = '';
  late String _unit;
  SugarContext _context = SugarContext.fasting;

  @override
  void initState() {
    super.initState();
    _unit = widget.initialUnit;
  }

  void _press(String key) {
    if (key == '.' && _digits.contains('.')) return;
    if (_digits.length >= 5) return;
    setState(() => _digits += key);
  }

  Future<void> _submit() async {
    final raw = double.tryParse(_digits);
    if (raw == null || raw <= 0) return;

    final profile = ref.read(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final userId = ref.read(activeUserIdProvider) ?? 'demo_amina_local';
    final valueMmol = BloodSugarEvaluator.toMmol(raw, _unit);

    await ref.read(healthLogRepositoryProvider).logReading(
          clerkUserId: userId,
          valueMmol: valueMmol,
          context: _context,
        );

    final eval = BloodSugarEvaluator.evaluate(
      valueMmol: valueMmol,
      context: _context.code,
      language: lang,
    );

    if (!mounted) return;
    Navigator.of(context).pop();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(eval.headline),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(eval.guidance),
            if (eval.requiresEmergencyAction) ...[
              const SizedBox(height: 12),
              Text(
                'Emergency (Kenya / East Africa): ${AppConstants.kenyaEmergencyNumber} • Red Cross: ${AppConstants.kenyaRedCross}',
                style: TextStyle(
                  color: Theme.of(ctx).colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', '⌫'],
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _digits.isEmpty ? '0.0 $_unit' : '$_digits $_unit',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: SugarContext.values
                .map(
                  (c) => ChoiceChip(
                    label: Text(c.label(lang)),
                    selected: _context == c,
                    onSelected: (_) => setState(() => _context = c),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          for (final row in keys)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: row.map((k) {
                  return SizedBox(
                    width: 84,
                    height: 54,
                    child: FilledButton.tonal(
                      onPressed: () {
                        if (k == '⌫') {
                          if (_digits.isNotEmpty) {
                            setState(
                              () => _digits =
                                  _digits.substring(0, _digits.length - 1),
                            );
                          }
                        } else {
                          _press(k);
                        }
                      },
                      child: Text(
                        k,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _digits.isEmpty ? null : _submit,
              child: Text(lang == 'sw' ? 'Hifadhi Kipimo' : 'Save Reading'),
            ),
          ),
        ],
      ),
    );
  }
}
