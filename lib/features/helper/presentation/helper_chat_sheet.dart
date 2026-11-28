import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../application/helper_controller.dart';
import '../domain/helper_models.dart';
import 'helper_avatar.dart';

/// Helper Chat bottom sheet wired to the n8n `/helper-chat` webhook using the
/// Clerk JWT Bearer token, with offline safety fallback & crisis detection.
class HelperChatSheet extends ConsumerStatefulWidget {
  const HelperChatSheet({super.key});

  @override
  ConsumerState<HelperChatSheet> createState() => _HelperChatSheetState();
}

class _HelperChatSheetState extends ConsumerState<HelperChatSheet> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _uuid = const Uuid();
  final List<HelperChatMessage> _messages = [];
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider).valueOrNull;
    final helperName = profile?.helperName ?? 'Nuru';
    final isSw = profile?.language == 'sw';
    _messages.add(
      HelperChatMessage(
        id: _uuid.v4(),
        isUser: false,
        text: isSw
            ? 'Habari ${profile?.displayName ?? ''}! Mimi ni $helperName. Unaweza kuniuliza kuhusu ratiba yako, vidokezo vya utulivu, au jinsi ya kujiandaa kwa kliniki.'
            : 'Hi ${profile?.displayName ?? ''}! I’m $helperName. Ask me about staying on track, calming breathing tips, or preparing questions for your clinic.',
        timestamp: DateTime.now(),
        stateCue: HelperAnimationState.wave,
      ),
    );
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  bool _looksLikeEmergency(String text) {
    final lower = text.toLowerCase();
    const keywords = [
      'suicide',
      'kill myself',
      'self harm',
      'chest pain',
      'can\'t breathe',
      'cannot breathe',
      'unconscious',
      'emergency',
      'kujiua',
      'maumivu ya kifua',
      'kupumua',
    ];
    return keywords.any(lower.contains);
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    final profile = ref.read(userProfileProvider).valueOrNull;
    final lang = profile?.language ?? 'en';
    final helperName = profile?.helperName ?? 'Nuru';

    setState(() {
      _messages.add(
        HelperChatMessage(
          id: _uuid.v4(),
          isUser: true,
          text: text,
          timestamp: DateTime.now(),
        ),
      );
      _inputCtrl.clear();
      _sending = true;
    });

    ref.read(helperControllerProvider.notifier).reactToEvent(
          HelperAppEvent.chatReplying,
          language: lang,
          customMessage: '...',
        );

    String replyText;
    HelperAnimationState cue = HelperAnimationState.encourage;

    if (_looksLikeEmergency(text)) {
      cue = HelperAnimationState.concerned;
      replyText = lang == 'sw'
          ? 'Pole sana kusikia unapitia wakati mgumu au dalili hatari. Tafadhali wasiliana na huduma za dharura (${AppConstants.kenyaEmergencyNumber} / Red Cross ${AppConstants.kenyaRedCross}) au nenda kliniki iliyo karibu nawe mara moja. Huko peke yako.'
          : 'I’m so sorry you’re going through this. Please contact local emergency services (${AppConstants.kenyaEmergencyNumber} / Red Cross ${AppConstants.kenyaRedCross}) or visit the nearest clinic right away. You are not alone.';
    } else {
      try {
        final history = _messages
            .take(6)
            .map((m) => {'role': m.isUser ? 'user' : 'assistant', 'content': m.text})
            .toList();

        final res = await ref.read(apiClientProvider).postWebhook(
          '/helper-chat',
          {
            'message': text,
            'history': history,
            'helper_name': helperName,
            'language': lang,
            'discreet_mode': profile?.discreetMode ?? false,
          },
        );

        replyText = (res['reply'] as String?) ??
            _offlineSafeReply(text, lang, helperName);
        cue = HelperAnimationState.fromBackendCue(res['animation_state'] as String?);
      } catch (_) {
        replyText = _offlineSafeReply(text, lang, helperName);
      }
    }

    if (!mounted) return;
    setState(() {
      _messages.add(
        HelperChatMessage(
          id: _uuid.v4(),
          isUser: false,
          text: replyText,
          timestamp: DateTime.now(),
          stateCue: cue,
        ),
      );
      _sending = false;
    });

    ref
        .read(helperControllerProvider.notifier)
        .applyBackendCue(cue.cueKey, reply: replyText);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _offlineSafeReply(String input, String lang, String helperName) {
    final lower = input.toLowerCase();
    final isSw = lang == 'sw';
    if (lower.contains('miss') || lower.contains('skip') || lower.contains('kosa')) {
      return isSw
          ? 'Ni sawa, sote husahau mara moja moja. Usiongeze dozi mbili kwa pamoja bila ushauri wa daktari; wasiliana na kliniki yako ukiwa na shaka.'
          : 'It’s okay—everyone misses sometimes. Never double up a dose without checking with your clinician or pharmacist.';
    }
    if (lower.contains('breath') || lower.contains('stress') || lower.contains('calm')) {
      return isSw
          ? 'Tupumue pamoja: vuta pumzi taratibu kwa sekunde 4, shikilia sekunde 4, kisha toa nje taratibu.'
          : 'Let’s take a calm breath together: inhale gently for 4 seconds, hold for 4, and exhale slowly.';
    }
    return isSw
        ? 'Asante kwa kushirikisha hilo. Mimi $helperName siwezi kutoa uchunguzi wa kitabibu au kubadili dozi, hivyo tafadhali zungumza na kliniki yako kwa maswali ya kiafya.'
        : 'Thank you for sharing that. While I ($helperName) cannot diagnose or change doses, I’m cheering you on—please check with your clinic for medical questions.';
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final helperState = ref.watch(helperControllerProvider);
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  HelperAvatar(
                    state: helperState.animationState,
                    isTalking: helperState.isTalking,
                    size: 56,
                    helperName: profile?.helperName ?? 'Nuru',
                    reduceMotion: profile?.reduceMotion ?? false,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.helperName ?? 'Nuru',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'Supportive wellness companion • Never diagnoses',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return Align(
                    alignment:
                        msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      constraints: const BoxConstraints(maxWidth: 300),
                      decoration: BoxDecoration(
                        color: msg.isUser
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(msg.text),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: (profile?.language == 'sw')
                            ? 'Andika ujumbe...'
                            : 'Ask something warm or calming...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
