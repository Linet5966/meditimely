import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../helper/application/helper_controller.dart';
import '../../helper/domain/helper_models.dart';
import '../data/appointment_repository.dart';
import '../domain/appointment.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends ConsumerState<AppointmentsScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  Future<void> _showAddDialog() async {
    final titleCtrl = TextEditingController();
    final facilityCtrl = TextEditingController();
    var category = AppointmentCategory.clinicVisit;
    final date = _selectedDay;
    var time = const TimeOfDay(hour: 9, minute: 30);

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Visit / Lab / Refill'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Title (e.g. ANC Checkup)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: facilityCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Clinic / Pharmacy',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<AppointmentCategory>(
                  initialValue: category,
                  items: AppointmentCategory.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.label('en')),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${DateFormat.yMMMd().format(date)} at ${time.format(ctx)}',
                  ),
                  trailing: const Icon(Icons.schedule),
                  onTap: () async {
                    final pickedTime = await showTimePicker(
                      context: ctx,
                      initialTime: time,
                    );
                    if (pickedTime != null) {
                      setLocal(() => time = pickedTime);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final profile = ref.read(userProfileProvider).valueOrNull;
                final userId =
                    ref.read(activeUserIdProvider) ?? 'demo_amina_local';
                final when = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  time.hour,
                  time.minute,
                );
                await ref.read(appointmentRepositoryProvider).createQuickVisit(
                      clerkUserId: userId,
                      title: titleCtrl.text.trim(),
                      category: category,
                      scheduledAt: when,
                      facilityName: facilityCtrl.text.trim().isEmpty
                          ? null
                          : facilityCtrl.text.trim(),
                      discreetMode: profile?.discreetMode ?? false,
                      language: profile?.language ?? 'en',
                    );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    facilityCtrl.dispose();

    if (created == true && mounted) {
      final lang = ref.read(userProfileProvider).valueOrNull?.language ?? 'en';
      ref.read(helperControllerProvider.notifier).reactToEvent(
            HelperAppEvent.clinicReminder,
            language: lang,
          );
    }
  }

  void _exportToDeviceCalendar(Appointment appt, bool discreetMode) {
    final event = Event(
      title: discreetMode ? 'Personal Appointment' : appt.title,
      description: discreetMode
          ? 'Scheduled routine check-in'
          : (appt.notes ?? appt.category.label('en')),
      location: discreetMode ? '' : (appt.facilityName ?? ''),
      startDate: appt.scheduledAt,
      endDate: appt.scheduledAt.add(const Duration(hours: 1)),
    );
    Add2Calendar.addEvent2Cal(event);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final l10n = AppLocalizations(Locale(lang));
    final appointments =
        ref.watch(appointmentsStreamProvider).valueOrNull ?? const [];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(l10n.t('navAppointments')),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.tonalIcon(
                  onPressed: _showAddDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Visit'),
                ),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: TableCalendar<Appointment>(
                      firstDay: DateTime.now().subtract(const Duration(days: 90)),
                      lastDay: DateTime.now().add(const Duration(days: 365)),
                      focusedDay: _focusedDay,
                      selectedDayPredicate: (d) => isSameDay(d, _selectedDay),
                      eventLoader: (day) => appointments
                          .where((a) => isSameDay(a.scheduledAt, day))
                          .toList(),
                      onDaySelected: (selected, focused) {
                        setState(() {
                          _selectedDay = selected;
                          _focusedDay = focused;
                        });
                      },
                      calendarStyle: CalendarStyle(
                        selectedDecoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                        ),
                        todayDecoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ...appointments.map(
                  (appt) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: appt.completed
                            ? scheme.secondaryContainer
                            : scheme.primaryContainer,
                        child: Icon(
                          appt.completed
                              ? Icons.check_rounded
                              : Icons.local_hospital_outlined,
                        ),
                      ),
                      title: Text(appt.title),
                      subtitle: Text(
                        '${DateFormat.yMMMd().add_jm().format(appt.scheduledAt)}'
                        '${appt.facilityName != null ? ' • ${appt.facilityName}' : ''}',
                      ),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Add to device calendar',
                            icon: const Icon(Icons.calendar_month_outlined),
                            onPressed: () => _exportToDeviceCalendar(
                              appt,
                              profile?.discreetMode ?? false,
                            ),
                          ),
                          if (!appt.completed)
                            FilledButton.tonal(
                              onPressed: () async {
                                await ref
                                    .read(appointmentRepositoryProvider)
                                    .markVisitDone(appt);
                                ref
                                    .read(helperControllerProvider.notifier)
                                    .reactToEvent(
                                      HelperAppEvent.streakMilestone,
                                      language: lang,
                                    );
                              },
                              child: Text(l10n.t('clinicVisitDone')),
                            ),
                        ],
                      ),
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
