import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../helper/domain/helper_models.dart';
import '../../helper/presentation/helper_avatar.dart';
import '../../auth/domain/user_profile.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController(text: 'Amina');
  final _ageCtrl = TextEditingController(text: '28');
  final _helperNameCtrl = TextEditingController(text: 'Nuru');
  final _pinCtrl = TextEditingController();

  String _language = 'en';
  ConditionProfile _condition = ConditionProfile.general;
  bool _discreetMode = false;
  bool _consentAccepted = true;
  DateTime? _dueDate;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _helperNameCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || !_consentAccepted) return;
    setState(() => _saving = true);

    final userId = ref.read(activeUserIdProvider) ?? 'demo_amina_local';
    final profile = UserProfile(
      clerkUserId: userId,
      displayName: _nameCtrl.text.trim(),
      age: int.tryParse(_ageCtrl.text.trim()) ?? 28,
      language: _language,
      condition: _condition,
      helperName: _helperNameCtrl.text.trim().isEmpty
          ? 'Nuru'
          : _helperNameCtrl.text.trim(),
      discreetMode: _discreetMode,
      dueDate: _condition == ConditionProfile.pregnancy ? _dueDate : null,
      onboardingCompleted: true,
    );

    await ref.read(authRepositoryProvider).saveProfile(profile);

    if (_pinCtrl.text.trim().length == 4) {
      await ref.read(appLockServiceProvider).setPin(_pinCtrl.text.trim());
    }

    await ref
        .read(notificationServiceProvider)
        .requestPermissionsAndBatteryGuidance();

    ref.read(appUnlockedProvider.notifier).state = true;
    if (mounted) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(Locale(_language));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('onboardingTitle'))),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Column(
                  children: [
                    HelperAvatar(
                      state: _condition == ConditionProfile.pregnancy
                          ? HelperAnimationState.pregnancy
                          : HelperAnimationState.wave,
                      size: 112,
                      helperName: _helperNameCtrl.text.trim().isEmpty
                          ? 'Nuru'
                          : _helperNameCtrl.text.trim(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _language == 'sw'
                          ? 'Habari! Mimi ni ${_helperNameCtrl.text.trim().isEmpty ? 'Nuru' : _helperNameCtrl.text.trim()}.'
                          : 'Hi! I’m ${_helperNameCtrl.text.trim().isEmpty ? 'Nuru' : _helperNameCtrl.text.trim()}, your wellness companion.',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: l10n.t('nameLabel'),
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  _language == 'sw'
                      ? 'Mipangilio ya ziada (si lazima)'
                      : 'More options (optional)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                children: [
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.t('ageLabel'),
                      prefixIcon: const Icon(Icons.cake_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _helperNameCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: l10n.t('helperNameLabel'),
                      prefixIcon: const Icon(Icons.auto_awesome_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Optional 4-digit Privacy PIN',
                      prefixIcon: Icon(Icons.pin_outlined),
                    ),
                  ),
                  SwitchListTile(
                    value: _discreetMode,
                    onChanged: (v) => setState(() => _discreetMode = v),
                    title: Text(l10n.t('discreetModeLabel')),
                    subtitle: Text(l10n.t('discreetModeHint')),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                l10n.t('languageLabel'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en', label: Text('English')),
                  ButtonSegment(value: 'sw', label: Text('Kiswahili')),
                ],
                selected: {_language},
                onSelectionChanged: (sel) =>
                    setState(() => _language = sel.first),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.t('conditionLabel'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ConditionProfile.values.map((c) {
                  final selected = c == _condition;
                  return ChoiceChip(
                    label: Text(c.label(_language)),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _condition = c;
                        // Keep HIV/ART discreet mode ON by default for privacy
                        if (c == ConditionProfile.hivArt) {
                          _discreetMode = true;
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              if (_condition == ConditionProfile.pregnancy) ...[
                const SizedBox(height: 14),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  tileColor: scheme.secondaryContainer.withValues(alpha: 0.4),
                  leading: const Icon(Icons.child_friendly_outlined),
                  title: Text(
                    _dueDate == null
                        ? 'Select estimated due date'
                        : 'Due date: ${_dueDate!.toLocal().toString().split(' ').first}',
                  ),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          DateTime.now().add(const Duration(days: 150)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 300)),
                    );
                    if (picked != null) setState(() => _dueDate = picked);
                  },
                ),
              ],
              const SizedBox(height: 10),
              Card(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('medicalDisclaimerTitle'),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.t('medicalDisclaimerBody'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _consentAccepted,
                        onChanged: (v) =>
                            setState(() => _consentAccepted = v ?? false),
                        title: Text(
                          _language == 'sw'
                              ? 'Nakubali sera ya faragha na ninatambua kuwa app hii ni msaada wa matumizi ya dawa tu.'
                              : 'I understand this app supports adherence only and consent to private encrypted storage.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: (_saving || !_consentAccepted) ? null : _submit,
                child: _saving
                    ? const CircularProgressIndicator()
                    : Text(
                        _language == 'sw'
                            ? 'Anza Safari Yangu'
                            : 'Start My Journey',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
