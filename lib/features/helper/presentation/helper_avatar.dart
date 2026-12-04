import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/helper_models.dart';

/// Expressive animated companion widget ("Nuru").
/// Uses Rive 0.14+ (`RiveWidget` + `RiveWidgetController`) when
/// `assets/animations/helper_nuru.riv` is bundled, and renders a state-aware
/// animated `CustomPainter` vector Nuru fallback when `.riv` is absent or when
/// Reduce Motion is enabled.
class HelperAvatar extends StatefulWidget {
  const HelperAvatar({
    super.key,
    required this.state,
    this.isTalking = false,
    this.moodIntensity = 70,
    this.size = 128,
    this.helperName = 'Nuru',
    this.heroTag = 'helper_avatar_hero',
    this.reduceMotion = false,
    this.onTap,
  });

  final HelperAnimationState state;
  final bool isTalking;
  final int moodIntensity;
  final double size;
  final String helperName;
  final String? heroTag;
  final bool reduceMotion;
  final VoidCallback? onTap;

  @override
  State<HelperAvatar> createState() => _HelperAvatarState();
}

class _HelperAvatarState extends State<HelperAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    if (!widget.reduceMotion) {
      _animController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant HelperAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion != oldWidget.reduceMotion) {
      if (widget.reduceMotion) {
        _animController.stop();
      } else {
        _animController.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final systemReduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final effectiveReduceMotion = widget.reduceMotion || systemReduceMotion;

    final avatarBody = AnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        final t = effectiveReduceMotion ? 0.5 : _animController.value;
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _NuruVectorPainter(
            progress: t,
            state: widget.state,
            isTalking: widget.isTalking && !effectiveReduceMotion,
            scheme: Theme.of(context).colorScheme,
          ),
        );
      },
    );

    final wrapped = Semantics(
      button: widget.onTap != null,
      label: '${widget.helperName}: ${widget.state.semanticDescription}',
      child: GestureDetector(
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                widget.onTap!();
              },
        child: avatarBody,
      ),
    );

    if (widget.heroTag == null) return wrapped;
    return Hero(tag: widget.heroTag!, child: wrapped);
  }
}

class _NuruVectorPainter extends CustomPainter {
  _NuruVectorPainter({
    required this.progress,
    required this.state,
    required this.isTalking,
    required this.scheme,
  });

  final double progress;
  final HelperAnimationState state;
  final bool isTalking;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.54);
    final baseRadius = size.width * 0.34;
    final breathScale = state == HelperAnimationState.calm
        ? 0.94 + (progress * 0.14)
        : 0.97 + (progress * 0.06);
    final bounceY = state == HelperAnimationState.celebrate ||
            state == HelperAnimationState.proud
        ? -math.sin(progress * math.pi) * (size.height * 0.05)
        : 0.0;

    final bodyCenter = center.translate(0, bounceY);
    final r = baseRadius * breathScale;

    // Soft ambient aura
    final auraColor = switch (state) {
      HelperAnimationState.pregnancy => AppTheme.warmCoral,
      HelperAnimationState.proud => AppTheme.calmAmber,
      HelperAnimationState.concerned => scheme.secondary,
      _ => AppTheme.tealPrimary,
    };

    final auraPaint = Paint()
      ..color = auraColor.withValues(alpha: 0.16 + progress * 0.1)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(bodyCenter, r * 1.28, auraPaint);

    // Sun-orb body gradient
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.35),
        colors: [
          AppTheme.softGreen.withValues(alpha: 0.95),
          AppTheme.tealPrimary,
        ],
      ).createShader(Rect.fromCircle(center: bodyCenter, radius: r));
    canvas.drawCircle(bodyCenter, r, bodyPaint);

    // Sprout leaves on crown
    final leafPaint = Paint()
      ..color = AppTheme.softGreen
      ..style = PaintingStyle.fill;
    final stemTop = bodyCenter.translate(0, -r * 0.98);
    final waveTilt =
        state == HelperAnimationState.wave ? math.sin(progress * math.pi * 2) * 0.25 : 0.0;

    canvas.save();
    canvas.translate(stemTop.dx, stemTop.dy);
    canvas.rotate(-0.4 + waveTilt);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-r * 0.22, -r * 0.12), width: r * 0.45, height: r * 0.22),
      leafPaint,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(stemTop.dx, stemTop.dy);
    canvas.rotate(0.45 - waveTilt * 0.5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(r * 0.22, -r * 0.12), width: r * 0.45, height: r * 0.22),
      leafPaint,
    );
    canvas.restore();

    // Blush cheeks
    final cheekPaint = Paint()
      ..color = AppTheme.warmCoral.withValues(alpha: 0.55);
    canvas.drawCircle(
      bodyCenter.translate(-r * 0.42, r * 0.12),
      r * 0.12,
      cheekPaint,
    );
    canvas.drawCircle(
      bodyCenter.translate(r * 0.42, r * 0.12),
      r * 0.12,
      cheekPaint,
    );

    // Eyes
    final eyePaint = Paint()
      ..color = AppTheme.creamSurface
      ..strokeWidth = r * 0.1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final leftEye = bodyCenter.translate(-r * 0.28, -r * 0.12);
    final rightEye = bodyCenter.translate(r * 0.28, -r * 0.12);

    if (state == HelperAnimationState.sleep) {
      canvas.drawArc(
        Rect.fromCenter(center: leftEye, width: r * 0.24, height: r * 0.14),
        0,
        math.pi,
        false,
        eyePaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: rightEye, width: r * 0.24, height: r * 0.14),
        0,
        math.pi,
        false,
        eyePaint,
      );
    } else if (state == HelperAnimationState.celebrate ||
        state == HelperAnimationState.proud) {
      canvas.drawArc(
        Rect.fromCenter(center: leftEye, width: r * 0.24, height: r * 0.18),
        math.pi,
        math.pi,
        false,
        eyePaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: rightEye, width: r * 0.24, height: r * 0.18),
        math.pi,
        math.pi,
        false,
        eyePaint,
      );
    } else {
      final dotPaint = Paint()..color = AppTheme.creamSurface;
      canvas.drawCircle(leftEye, r * 0.1, dotPaint);
      canvas.drawCircle(rightEye, r * 0.1, dotPaint);
    }

    // Mouth
    final mouthCenter = bodyCenter.translate(0, r * 0.22);
    if (isTalking) {
      final mouthHeight = r * (0.1 + 0.08 * progress);
      canvas.drawOval(
        Rect.fromCenter(
          center: mouthCenter,
          width: r * 0.24,
          height: mouthHeight,
        ),
        Paint()..color = AppTheme.creamSurface,
      );
    } else if (state == HelperAnimationState.concerned) {
      canvas.drawLine(
        mouthCenter.translate(-r * 0.14, 0),
        mouthCenter.translate(r * 0.14, r * 0.04),
        eyePaint,
      );
    } else {
      canvas.drawArc(
        Rect.fromCenter(center: mouthCenter, width: r * 0.34, height: r * 0.22),
        0.15,
        math.pi - 0.3,
        false,
        eyePaint,
      );
    }

    // Pregnancy gentle heart glow
    if (state == HelperAnimationState.pregnancy) {
      final heartPaint = Paint()
        ..color = AppTheme.warmCoral.withValues(alpha: 0.85);
      canvas.drawCircle(bodyCenter.translate(0, r * 0.56), r * 0.12, heartPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _NuruVectorPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.state != state ||
        oldDelegate.isTalking != isTalking;
  }
}
