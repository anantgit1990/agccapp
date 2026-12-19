import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// "AG" monogram with the AG CAPITAL CONNECT wordmark.
class AgLogo extends StatelessWidget {
  const AgLogo({
    super.key,
    this.size = 72,
    this.showName = true,
    this.light = true,
  });

  final double size;
  final bool showName;

  /// Light text, for navy backgrounds.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final nameColor = light ? Colors.white : AppColors.navyDark;
    return Semantics(
      label: 'AG Capital Connect',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size * 1.3,
            height: size,
            child: CustomPaint(painter: _MonogramPainter()),
          ),
          if (showName) ...[
            SizedBox(height: size * 0.18),
            Text(
              'AG CAPITAL',
              style: TextStyle(
                color: nameColor,
                fontSize: size * 0.3,
                fontWeight: FontWeight.w600,
                letterSpacing: size * 0.06,
              ),
            ),
            Text(
              'CONNECT',
              style: TextStyle(
                color: nameColor,
                fontSize: size * 0.3,
                fontWeight: FontWeight.w600,
                letterSpacing: size * 0.06,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MonogramPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE9CF8B), AppColors.gold, Color(0xFFA9822F)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    final tp = TextPainter(
      text: TextSpan(
        text: 'AG',
        style: TextStyle(
          fontSize: size.height * 0.92,
          fontWeight: FontWeight.w300,
          letterSpacing: -size.height * 0.08,
          foreground: paint,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Thin gold waves along the bottom of navy screens.
class GoldWaves extends StatelessWidget {
  const GoldWaves({super.key, this.height = 160});

  final double height;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _WavesPainter()),
    ),
  );
}

class _WavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 9; i++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.gold.withValues(alpha: 0.12 + i * 0.03);
      final path = Path();
      for (var x = 0.0; x <= size.width; x += 4) {
        final y =
            size.height * (0.55 + i * 0.04) +
            sin(x / size.width * pi * 2 + i * 0.35) *
                size.height *
                (0.12 + i * 0.01);
        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Full-screen navy background with the gold waves at the bottom.
class NavyBackground extends StatelessWidget {
  const NavyBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.navyLight, AppColors.navy, AppColors.navyDark],
      ),
    ),
    child: Stack(
      children: [
        const Positioned(left: 0, right: 0, bottom: 0, child: GoldWaves()),
        Positioned.fill(child: child),
      ],
    ),
  );
}

/// "Step 2 of 5" with a progress bar, for the customer onboarding screens.
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.step,
    required this.total,
    required this.label,
  });

  final int step;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: step / total,
          minHeight: 5,
          backgroundColor: AppColors.border,
          color: AppColors.gold,
        ),
      ),
    ],
  );
}

enum PillTone { success, warning, danger, info, neutral, gold }

/// Small rounded status label.
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, required this.tone, this.icon});

  final String label;
  final PillTone tone;
  final IconData? icon;

  static (Color, Color) colors(PillTone tone) => switch (tone) {
    PillTone.success => (AppColors.successBg, AppColors.success),
    PillTone.warning => (AppColors.warningBg, AppColors.warning),
    PillTone.danger => (AppColors.dangerBg, AppColors.danger),
    PillTone.info => (AppColors.infoBg, AppColors.info),
    PillTone.neutral => (AppColors.neutralBg, AppColors.muted),
    PillTone.gold => (AppColors.goldLight, const Color(0xFF7A5A12)),
  };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colors(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          // Wraps onto a second line rather than overflowing when space is tight.
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Semi-circular score gauge, 0–100 by default. [min]/[max] set another range (e.g. CIBIL's
/// 300–900) and [color] overrides the default 0–100 colour bands.
class ScoreGauge extends StatelessWidget {
  const ScoreGauge({
    super.key,
    required this.score,
    this.size = 200,
    this.min = 0,
    this.max = 100,
    this.color,
  });

  final int score;
  final double size;
  final int min;
  final int max;
  final Color? color;

  static Color colorFor(int score) => score >= 70
      ? AppColors.success
      : score >= 50
      ? AppColors.warning
      : AppColors.danger;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Score $score out of $max',
    child: SizedBox(
      width: size,
      height: size * 0.6,
      child: CustomPaint(
        painter: _GaugePainter(
          (score - min) / (max - min),
          color ?? colorFor(score),
        ),
        child: Align(
          alignment: const Alignment(0, 0.75),
          child: Text.rich(
            TextSpan(
              text: '$score',
              style: TextStyle(
                fontSize: size * 0.2,
                fontWeight: FontWeight.w800,
                color: AppColors.navyDark,
              ),
              children: [
                TextSpan(
                  text: '/$max',
                  style: TextStyle(
                    fontSize: size * 0.08,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.fraction, this.color);

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.075;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.width - stroke,
    );
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.border;
    canvas.drawArc(rect, pi, pi, false, track);
    canvas.drawArc(
      rect,
      pi,
      pi * fraction.clamp(0, 1),
      false,
      track..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.fraction != fraction || old.color != color;
}

/// Circle with a person's initials.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {super.key, this.radius = 22});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final initials = parts.isEmpty
        ? '?'
        : (parts.first[0] + (parts.length > 1 ? parts.last[0] : ''))
              .toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.goldLight,
      foregroundColor: AppColors.navyDark,
      child: Text(
        initials,
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: radius * 0.75),
      ),
    );
  }
}
