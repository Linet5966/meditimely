import 'dart:async';

import 'package:flutter/material.dart';

/// Speech bubble with gentle typewriter reveal (respects reduceMotion).
class HelperSpeechBubble extends StatefulWidget {
  const HelperSpeechBubble({
    super.key,
    required this.text,
    this.reduceMotion = false,
    this.onFinishedTyping,
  });

  final String text;
  final bool reduceMotion;
  final VoidCallback? onFinishedTyping;

  @override
  State<HelperSpeechBubble> createState() => _HelperSpeechBubbleState();
}

class _HelperSpeechBubbleState extends State<HelperSpeechBubble> {
  Timer? _timer;
  int _visibleChars = 0;

  @override
  void initState() {
    super.initState();
    _startTyping();
  }

  @override
  void didUpdateWidget(covariant HelperSpeechBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _startTyping();
    }
  }

  void _startTyping() {
    _timer?.cancel();
    if (widget.reduceMotion || widget.text.isEmpty) {
      _visibleChars = widget.text.length;
      return;
    }
    _visibleChars = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 22), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_visibleChars >= widget.text.length) {
        timer.cancel();
        widget.onFinishedTyping?.call();
        return;
      }
      setState(() => _visibleChars++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shown = widget.reduceMotion
        ? widget.text
        : widget.text.substring(
            0,
            _visibleChars.clamp(0, widget.text.length),
          );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.92),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
          bottomLeft: Radius.circular(6),
        ),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Text(
        shown,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
            ),
      ),
    );
  }
}
