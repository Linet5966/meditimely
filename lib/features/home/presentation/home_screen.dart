import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/blood_sugar_evaluator.dart';
import '../../appointments/data/appointment_repository.dart';
import '../../auth/domain/user_profile.dart';
import '../../health_log/data/health_log_repository.dart';
import '../../helper/application/helper_controller.dart';
import '../../helper/data/helper_dialogue_bank.dart';
import '../../helper/domain/helper_models.dart';
import '../../helper/presentation/helper_avatar.dart';
import '../../helper/presentation/helper_chat_sheet.dart';
import '../../helper/presentation/helper_speech_bubble.dart';
import '../../medications/application/medication_providers.dart';
import '../../medications/domain/medication.dart';
import '../../medications/presentation/add_medication_sheet.dart';
import '../../medications/presentation/dose_action_dialog.dart';
import '../../pregnancy/presentation/pregnancy_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final ConfettiController _confettiCtrl;
  int _lastBurstCount = 0;

  @override
  void initState() {
    super.initState();
    _confettiCtrl = ConfettiController(duration: const Duration(seconds: 2));
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final l10n = AppLocalizations(Locale(lang));
    final helperUi = ref.watch(helperControllerProvider);
    final doses = ref.watch(todaysDosesProvider);
    final progress = ref.watch(dailyProgressProvider);
    final streak = ref.watch(adherenceStreakDaysProvider);
    final readings = ref.watch(bloodSugarStreamProvider).valueOrNull ?? const [];
    final appointments =
        ref.watch(appointmentsStreamProvider).valueOrNull ?? const [];
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = profile?.reduceMotion ?? false;

    if (helperUi.celebrateBurstCount > _lastBurstCount && !reduceMotion) {
      _lastBurstCount = helperUi.celebrateBurstCount;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _confettiCtrl.play();
      });
    }

    final greeting = helperUi.currentMessage.isNotEmpty
        ? helperUi.currentMessage
        : HelperDialogueBank.greetingFor(
            name: profile?.displayName ?? 'Friend',
            language: lang,
            condition: profile?.condition ?? ConditionProfile.general,
            now: DateTime.now(),
            streakDays: streak,
            discreetMode: profile?.discreetMode ?? false,
          );

    final nextVisit = appointments.where((a) => !a.completed).firstOrNull;
    final latestSugar = readings.firstOrNull;
    final dailyAffirmation = HelperDialogueBank.pickAffirmation(language: lang);

    return Stack(
      children: [
        Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar.large(
                title: Text(
                  (profile?.discreetMode ?? false)
                      ? l10n.t('discreetTitle')
                      : l10n.t('appTitle'),
                ),
                actions: [
                  IconButton(
                    tooltip: l10n.t('askHelper'),
                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                    onPressed: () {
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => const HelperChatSheet(),
                      );
                    },
                  ),
                ],
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                sliver: SliverList.list(
                  children: [
                    // Hero Helper + Animated Daily Progress Ring
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: CalmDecorations.softHeroGradient(scheme),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 118,
                                    height: 118,
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween(begin: 0, end: progress),
                                      duration: reduceMotion
                                          ? Duration.zero
                                          : const Duration(milliseconds: 700),
                                      builder: (context, value, _) {
                                        return CircularProgressIndicator(
                                          value: value,
                                          strokeWidth: 7,
                                          backgroundColor: scheme.surface
                                              .withValues(alpha: 0.45),
                                          color: scheme.primary,
                                        );
                                      },
                                    ),
                                  ),
                                  HelperAvatar(
                                    state: helperUi.animationState,
                                    isTalking: helperUi.isTalking,
                                    moodIntensity: helperUi.moodIntensity,
                                    size: 96,
                                    helperName: profile?.helperName ?? 'Nuru',
                                    reduceMotion: reduceMotion,
                                    onTap: () {
                                      ref
                                          .read(helperControllerProvider.notifier)
                                          .showRandomAffirmation(language: lang);
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          '${(progress * 100).round()}% • ${l10n.t('todayProgress')}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
                                                color: scheme.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const Spacer(),
                                        if (streak > 0)
                                          Chip(
                                            visualDensity: VisualDensity.compact,
                                            label: Text('$streak d'),
                                            avatar: const Icon(
                                              Icons.local_fire_department_rounded,
                                              size: 16,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    HelperSpeechBubble(
                                      text: greeting,
                                      reduceMotion: reduceMotion,
                                      onFinishedTyping: () => ref
                                          .read(
                                            helperControllerProvider.notifier,
                                          )
                                          .finishTalking(),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: () {
                                    showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      builder: (_) => const HelperChatSheet(),
                                    );
                                  },
                                  icon: const Icon(Icons.forum_outlined),
                                  label: Text(l10n.t('askHelper')),
                                ),
                              ),
                              const SizedBox(width: 10),
                              IconButton.filledTonal(
                                tooltip: 'Calm breathing',
                                onPressed: () {
                                  ref
                                      .read(helperControllerProvider.notifier)
                                      .reactToEvent(
                                        HelperAppEvent.breathingExercise,
                                        language: lang,
                                      );
                                },
                                icon: const Icon(Icons.air_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 350.ms),
                    const SizedBox(height: 16),

                    // Pregnancy Journey Card (if Pregnancy mode + due date)
                    if (profile?.condition == ConditionProfile.pregnancy &&
                        profile?.dueDate != null) ...[
                      PregnancyJourneyCard(
                        dueDate: profile!.dueDate!,
                        language: lang,
                        onClinicVisitDone: () {
                          HapticFeedback.mediumImpact();
                          ref
                              .read(helperControllerProvider.notifier)
                              .reactToEvent(
                                HelperAppEvent.pregnancyCheckIn,
                                language: lang,
                                customMessage: lang == 'sw'
                                    ? 'Hongera kwa kuhudhuria kliniki ya ANC! Najivunia sana.'
                                    : 'Clinic visit checked in! So proud of how you care for you and baby.',
                              );
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Daily Affirmation Card
                    Card(
                      color: scheme.secondaryContainer.withValues(alpha: 0.45),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(Icons.wb_sunny_outlined, color: scheme.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.t('dailyAffirmation'),
                                    style:
                                        Theme.of(context).textTheme.labelMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    dailyAffirmation,
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Today's Doses Timeline
                    Row(
                      children: [
                        Text(
                          l10n.t('todaysDoses'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const Spacer(),
                        TextButton.icon(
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
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (doses.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(l10n.t('emptyDoses')),
                        ),
                      )
                    else
                      ...doses.map(
                        (item) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: item.isCompleted
                                  ? scheme.secondaryContainer
                                  : scheme.primaryContainer,
                              child: Icon(
                                item.isCompleted
                                    ? Icons.check_rounded
                                    : Icons.medication_outlined,
                              ),
                            ),
                            title: Text(
                              '${item.medication.name} ${item.medication.dosage}',
                            ),
                            subtitle: Text(
                              '${DateFormat.jm().format(item.scheduledAt)}'
                              '${item.medication.withFood ? ' • with food' : ''}'
                              '${item.log != null ? ' • ${item.log!.status.name}' : ''}',
                            ),
                            trailing: item.isCompleted
                                ? const Icon(Icons.verified_rounded)
                                : FilledButton.tonal(
                                    onPressed: () {
                                      showDialog<DoseStatus>(
                                        context: context,
                                        builder: (_) =>
                                            DoseActionDialog(item: item),
                                      );
                                    },
                                    child: Text(l10n.t('taken')),
                                  ),
                            onTap: () {
                              showDialog<DoseStatus>(
                                context: context,
                                builder: (_) => DoseActionDialog(item: item),
                              );
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),

                    // Quick Snapshot Carousel (Blood Sugar + Next Visit)
                    SizedBox(
                      height: 132,
                      child: CarouselView(
                        itemExtent: 265,
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    l10n.t('nextBloodSugar'),
                                    style:
                                        Theme.of(context).textTheme.labelLarge,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    latestSugar == null
                                        ? 'No reading logged yet'
                                        : '${BloodSugarEvaluator.fromMmol(latestSugar.valueMmol, profile?.sugarUnit ?? 'mmol/L').toStringAsFixed(1)} ${profile?.sugarUnit ?? 'mmol/L'}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    l10n.t('nextClinicVisit'),
                                    style:
                                        Theme.of(context).textTheme.labelLarge,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    nextVisit == null
                                        ? 'No upcoming visit scheduled'
                                        : '${nextVisit.title} • ${DateFormat.MMMd().format(nextVisit.scheduledAt)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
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
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiCtrl,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            colors: const [
              AppTheme.tealPrimary,
              AppTheme.softGreen,
              AppTheme.warmCoral,
              AppTheme.calmAmber,
            ],
          ),
        ),
      ],
    );
  }
}
