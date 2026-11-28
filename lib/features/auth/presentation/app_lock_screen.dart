import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';

/// Biometric + 4-digit PIN gate layered on top of the Clerk session.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  String _pin = '';
  String? _error;
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _tryBiometrics();
  }

  Future<void> _tryBiometrics() async {
    final lock = ref.read(appLockServiceProvider);
    final bioEnabled = await lock.isBiometricEnabled();
    final canBio = await lock.canUseBiometrics();
    if (!mounted) return;
    setState(() => _biometricAvailable = bioEnabled && canBio);

    if (bioEnabled && canBio) {
      final ok = await lock.authenticateBiometric(
        localizedReason: 'Unlock your private health companion',
      );
      if (ok && mounted) {
        ref.read(appUnlockedProvider.notifier).state = true;
        context.go('/home');
      }
    }
  }

  Future<void> _onDigit(String digit) async {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == 4) {
      final ok = await ref.read(appLockServiceProvider).verifyPin(_pin);
      if (!mounted) return;
      if (ok) {
        ref.read(appUnlockedProvider.notifier).state = true;
        context.go('/home');
      } else {
        setState(() {
          _pin = '';
          _error = 'Incorrect PIN. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: scheme.primaryContainer,
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 34,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.t('unlockApp'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.t('enterPin'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  final filled = i < _pin.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? scheme.primary : Colors.transparent,
                      border: Border.all(color: scheme.primary, width: 2),
                    ),
                  );
                }),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: scheme.error),
                ),
              ],
              const SizedBox(height: 28),
              _PinPad(
                onDigit: _onDigit,
                onBackspace: () {
                  if (_pin.isNotEmpty) {
                    setState(() => _pin = _pin.substring(0, _pin.length - 1));
                  }
                },
                onBiometric: _biometricAvailable ? _tryBiometrics : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinPad extends StatelessWidget {
  const _PinPad({
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row
                  .map(
                    (d) => _PinKey(label: d, onTap: () => onDigit(d)),
                  )
                  .toList(),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            if (onBiometric != null)
              IconButton.filledTonal(
                onPressed: onBiometric,
                icon: const Icon(Icons.fingerprint),
                iconSize: 28,
                constraints: const BoxConstraints.tightFor(width: 68, height: 68),
              )
            else
              const SizedBox(width: 68, height: 68),
            _PinKey(label: '0', onTap: () => onDigit('0')),
            IconButton(
              onPressed: onBackspace,
              icon: const Icon(Icons.backspace_outlined),
              constraints: const BoxConstraints.tightFor(width: 68, height: 68),
            ),
          ],
        ),
      ],
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 68,
      child: FilledButton.tonal(
        onPressed: onTap,
        style: FilledButton.styleFrom(shape: const CircleBorder()),
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
    );
  }
}
