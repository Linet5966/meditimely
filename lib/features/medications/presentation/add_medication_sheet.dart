import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../auth/domain/user_profile.dart';
import '../application/medication_providers.dart';
import '../domain/medication.dart';

class AddMedicationSheet extends ConsumerStatefulWidget {
  const AddMedicationSheet({super.key});

  @override
  ConsumerState<AddMedicationSheet> createState() => _AddMedicationSheetState();
}

class _AddMedicationSheetState extends ConsumerState<AddMedicationSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _pillsCtrl = TextEditingController(text: '30');
  final _clinicCtrl = TextEditingController();

  MedicationForm _form = MedicationForm.pill;
  bool _withFood = true;
  bool _trackRefill = false;
  final List<TimeOfDay> _times = [const TimeOfDay(hour: 8, minute: 0)];
  final Set<int> _days = {1, 2, 3, 4, 5, 6, 7};
  final DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  DateTime? _nextPickup;
  String? _photoPath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider).valueOrNull;
    if (profile?.condition == ConditionProfile.hivArt) {
      _trackRefill = true;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dosageCtrl.dispose();
    _pillsCtrl.dispose();
    _clinicCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 65,
      );
      if (picked != null) setState(() => _photoPath = picked.path);
    } catch (_) {}
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _times.isEmpty || _days.isEmpty) {
      return;
    }
    setState(() => _saving = true);

    final profile = ref.read(userProfileProvider).valueOrNull;
    final userId = ref.read(activeUserIdProvider) ?? 'demo_amina_local';
    final formattedTimes = _times
        .map(
          (t) =>
              '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
        )
        .toList();

    final supply = int.tryParse(_pillsCtrl.text.trim());
    final med = Medication(
      id: const Uuid().v4(),
      clerkUserId: userId,
      name: _nameCtrl.text.trim(),
      dosage: _dosageCtrl.text.trim(),
      form: _form,
      scheduleTimes: formattedTimes,
      daysOfWeek: _days.toList()..sort(),
      withFood: _withFood,
      startDate: _startDate,
      endDate: _endDate,
      photoPath: _photoPath,
      trackRefill: _trackRefill,
      pillsRemaining: _trackRefill ? (supply ?? 30) : null,
      supplyTotalPills: _trackRefill ? (supply ?? 30) : null,
      clinicOrPharmacy:
          _clinicCtrl.text.trim().isEmpty ? null : _clinicCtrl.text.trim(),
      nextPickupDate: _nextPickup,
    );

    await ref.read(medicationRepositoryProvider).saveMedication(
          med,
          discreetMode: profile?.discreetMode ?? false,
          language: profile?.language ?? 'en',
        );

    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final l10n = AppLocalizations(Locale(lang));
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.t('addMedicine'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Medicine name (e.g. Metformin)',
                  prefixIcon: Icon(Icons.medication_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _dosageCtrl,
                decoration: const InputDecoration(
                  labelText: 'Dosage (e.g. 500mg, 1 tablet, 5ml)',
                  prefixIcon: Icon(Icons.scale_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              SegmentedButton<MedicationForm>(
                segments: MedicationForm.values
                    .map(
                      (f) => ButtonSegment(
                        value: f,
                        label: Text(f.label(lang)),
                      ),
                    )
                    .toList(),
                selected: {_form},
                onSelectionChanged: (sel) => setState(() => _form = sel.first),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ..._times.asMap().entries.map((entry) {
                    return InputChip(
                      label: Text(entry.value.format(context)),
                      onDeleted: _times.length > 1
                          ? () => setState(() => _times.removeAt(entry.key))
                          : null,
                    );
                  }),
                  ActionChip(
                    avatar: const Icon(Icons.add_alarm_outlined, size: 18),
                    label: const Text('Add time'),
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: const TimeOfDay(hour: 20, minute: 0),
                      );
                      if (picked != null) setState(() => _times.add(picked));
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: List.generate(7, (idx) {
                  final weekday = idx + 1;
                  final selected = _days.contains(weekday);
                  return FilterChip(
                    label: Text(dayLabels[idx]),
                    selected: selected,
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _days.add(weekday);
                        } else if (_days.length > 1) {
                          _days.remove(weekday);
                        }
                      });
                    },
                  );
                }),
              ),
              SwitchListTile(
                value: _withFood,
                onChanged: (v) => setState(() => _withFood = v),
                title: const Text('Take with food'),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text(
                  _photoPath == null ? 'Add bottle/pill photo' : 'Photo attached',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickPhoto,
              ),
              SwitchListTile(
                value: _trackRefill,
                onChanged: (v) => setState(() => _trackRefill = v),
                title: const Text('Track pill supply & refill alerts'),
                subtitle: const Text(
                  'Auto-decrements on Taken and alerts at 7 & 3 days left',
                ),
              ),
              if (_trackRefill) ...[
                TextFormField(
                  controller: _pillsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Starting pill count (e.g. 30)',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _clinicCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Clinic / Pharmacy name (optional)',
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: Text(
                    _nextPickup == null
                        ? 'Set next pickup date (optional)'
                        : 'Pickup: ${_nextPickup!.toLocal().toString().split(' ').first}',
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          DateTime.now().add(const Duration(days: 28)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => _nextPickup = picked);
                  },
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const CircularProgressIndicator()
                    : const Text('Save Medicine & Schedule'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
