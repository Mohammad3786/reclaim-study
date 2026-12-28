import 'dart:math';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class SurfaceCard extends StatelessWidget {
  final Widget child;
  final ReclaimPalette palette;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double radius;

  const SurfaceCard({
    super.key,
    required this.child,
    required this.palette,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.color,
    this.borderColor,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? palette.border, width: 1),
        boxShadow: palette.isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : [
                BoxShadow(
                  color: const Color(0xFF16202A).withValues(alpha: 0.05),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final ReclaimPalette palette;

  const SectionHeader({
    super.key,
    required this.title,
    required this.palette,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onAction,
            child: Text(
              actionLabel!,
              style: TextStyle(
                color: palette.accent,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Serene layered alpine mountain twilight painted smoothly behind the Focus screen.
class AlpineBackdropPainter extends CustomPainter {
  final ReclaimPalette palette;
  final bool isBreak;
  final bool isRunning;

  AlpineBackdropPainter({
    required this.palette,
    this.isBreak = false,
    this.isRunning = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          palette.skyTop,
          isBreak ? palette.secondary.withValues(alpha: palette.isDark ? 0.14 : 0.18) : palette.skyMid,
          palette.bg,
        ],
        stops: const [0.0, 0.56, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // Subtle atmospheric horizon glow behind the ring
    final glowCenter = Offset(w * 0.5, h * 0.42);
    final glowColor = isBreak ? palette.secondary : palette.accent;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          glowColor.withValues(alpha: isRunning ? 0.18 : 0.09),
          glowColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: w * 0.62));
    canvas.drawCircle(glowCenter, w * 0.62, glowPaint);

    // Subtle stars in dark themes
    if (palette.isDark) {
      final rnd = Random(7);
      final starPaint = Paint();
      for (int i = 0; i < 28; i++) {
        final sx = rnd.nextDouble() * w;
        final sy = rnd.nextDouble() * h * 0.52;
        final sr = 0.7 + rnd.nextDouble() * 1.1;
        starPaint.color = palette.textPrimary.withValues(alpha: 0.09 + rnd.nextDouble() * 0.22);
        canvas.drawCircle(Offset(sx, sy), sr, starPaint);
      }
    }

    // Far mountain ridge
    final farPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.74)
      ..lineTo(w * 0.18, h * 0.64)
      ..lineTo(w * 0.36, h * 0.72)
      ..lineTo(w * 0.56, h * 0.59)
      ..lineTo(w * 0.78, h * 0.70)
      ..lineTo(w * 0.92, h * 0.63)
      ..lineTo(w, h * 0.69)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(farPath, Paint()..color = palette.mountainFar.withValues(alpha: 0.85));

    // Mid mountain ridge
    final midPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.80)
      ..lineTo(w * 0.24, h * 0.70)
      ..lineTo(w * 0.44, h * 0.78)
      ..lineTo(w * 0.68, h * 0.67)
      ..lineTo(w * 0.86, h * 0.76)
      ..lineTo(w, h * 0.73)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(midPath, Paint()..color = palette.mountainMid);

    // Near mountain ridge
    final nearPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.88)
      ..lineTo(w * 0.28, h * 0.82)
      ..lineTo(w * 0.52, h * 0.87)
      ..lineTo(w * 0.77, h * 0.81)
      ..lineTo(w, h * 0.86)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(nearPath, Paint()..color = palette.mountainNear);
  }

  @override
  bool shouldRepaint(covariant AlpineBackdropPainter oldDelegate) =>
      oldDelegate.palette.id != palette.id ||
      oldDelegate.isBreak != isBreak ||
      oldDelegate.isRunning != isRunning;
}

/// Custom circular focus progress ring with subtle tick marks & glowing active tip.
class FocusRingPainter extends CustomPainter {
  final double progress; // 0..1
  final Color trackColor;
  final Color activeColor;
  final Color tipGlowColor;
  final bool isRunning;

  FocusRingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.tipGlowColor,
    required this.isRunning,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (min(size.width, size.height) / 2) - 18;
    const strokeWidth = 10.0;

    // Outer subtle dial ticks
    final tickPaint = Paint()
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 60; i++) {
      final isMajor = i % 5 == 0;
      final angle = (i / 60) * 2 * pi - pi / 2;
      final inner = radius - (isMajor ? 22 : 17);
      final outer = radius - 12;
      tickPaint.color = trackColor.withValues(alpha: isMajor ? 0.85 : 0.4);
      canvas.drawLine(
        Offset(center.dx + cos(angle) * inner, center.dy + sin(angle) * inner),
        Offset(center.dx + cos(angle) * outer, center.dy + sin(angle) * outer),
        tickPaint,
      );
    }

    // Track circle
    final trackPaint = Paint()
      ..color = trackColor.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Active arc
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0.002) {
      final sweep = clamped * 2 * pi;
      final rect = Rect.fromCircle(center: center, radius: radius);

      // Soft ambient glow behind active arc
      final glowPaint = Paint()
        ..color = activeColor.withValues(alpha: isRunning ? 0.30 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 8
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawArc(rect, -pi / 2, sweep, false, glowPaint);

      final arcPaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -pi / 2, sweep, false, arcPaint);

      // Bright glowing tip dot
      final tipAngle = -pi / 2 + sweep;
      final tip = Offset(
        center.dx + cos(tipAngle) * radius,
        center.dy + sin(tipAngle) * radius,
      );
      canvas.drawCircle(tip, 8, Paint()..color = tipGlowColor.withValues(alpha: 0.32));
      canvas.drawCircle(tip, 5, Paint()..color = tipGlowColor);
    }
  }

  @override
  bool shouldRepaint(covariant FocusRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.isRunning != isRunning;
}

/// Minimalist geometric companion mascot ("Nori") inspired by Regain's Rega buddy.
class NoriBuddy extends StatelessWidget {
  final ReclaimPalette palette;
  final double size;
  final bool focusing;

  const NoriBuddy({
    super.key,
    required this.palette,
    this.size = 34,
    this.focusing = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _NoriPainter(palette: palette, focusing: focusing),
    );
  }
}

class _NoriPainter extends CustomPainter {
  final ReclaimPalette palette;
  final bool focusing;

  _NoriPainter({required this.palette, required this.focusing});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;

    canvas.drawCircle(c, r, Paint()..color = palette.accentSoft);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = palette.accent.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Subtle mountain ears
    final leftEar = Path()
      ..moveTo(c.dx - r * 0.58, c.dy - r * 0.45)
      ..lineTo(c.dx - r * 0.38, c.dy - r * 0.92)
      ..lineTo(c.dx - r * 0.14, c.dy - r * 0.62)
      ..close();
    final rightEar = Path()
      ..moveTo(c.dx + r * 0.58, c.dy - r * 0.45)
      ..lineTo(c.dx + r * 0.38, c.dy - r * 0.92)
      ..lineTo(c.dx + r * 0.14, c.dy - r * 0.62)
      ..close();
    canvas.drawPath(leftEar, Paint()..color = palette.accent);
    canvas.drawPath(rightEar, Paint()..color = palette.accent);

    // Calm eyes
    final eyePaint = Paint()..color = palette.textPrimary;
    if (focusing) {
      final linePaint = Paint()
        ..color = palette.textPrimary
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(c.dx - r * 0.42, c.dy - r * 0.05),
        Offset(c.dx - r * 0.16, c.dy - r * 0.05),
        linePaint,
      );
      canvas.drawLine(
        Offset(c.dx + r * 0.16, c.dy - r * 0.05),
        Offset(c.dx + r * 0.42, c.dy - r * 0.05),
        linePaint,
      );
    } else {
      canvas.drawCircle(Offset(c.dx - r * 0.28, c.dy - r * 0.08), r * 0.12, eyePaint);
      canvas.drawCircle(Offset(c.dx + r * 0.28, c.dy - r * 0.08), r * 0.12, eyePaint);
    }

    // Tiny amber beak
    final beak = Path()
      ..moveTo(c.dx - r * 0.12, c.dy + r * 0.12)
      ..lineTo(c.dx + r * 0.12, c.dy + r * 0.12)
      ..lineTo(c.dx, c.dy + r * 0.30)
      ..close();
    canvas.drawPath(beak, Paint()..color = palette.secondary);
  }

  @override
  bool shouldRepaint(covariant _NoriPainter oldDelegate) =>
      oldDelegate.palette.id != palette.id || oldDelegate.focusing != focusing;
}

class WeeklyBarChart extends StatelessWidget {
  final List<int> minutes; // 7 values oldest..today
  final List<String> labels;
  final int goalMinutes;
  final ReclaimPalette palette;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const WeeklyBarChart({
    super.key,
    required this.minutes,
    required this.labels,
    required this.goalMinutes,
    required this.palette,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final peak = max(goalMinutes, minutes.fold(60, max));
    return SizedBox(
      height: 170,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final goalRatio = (goalMinutes / peak).clamp(0.05, 0.96);
          return Stack(
            children: [
              // Dashed goal line
              Positioned(
                left: 0,
                right: 0,
                bottom: 28 + goalRatio * 114,
                child: Row(
                  children: [
                    Expanded(
                      child: CustomPaint(
                        painter: _DashedLinePainter(color: palette.secondary.withValues(alpha: 0.48)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Goal ${formatMinutes(goalMinutes)}',
                      style: TextStyle(
                        color: palette.secondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(minutes.length, (i) {
                  final v = minutes[i];
                  final ratio = (v / peak).clamp(0.0, 1.0);
                  final isSel = i == selectedIndex;
                  final hitGoal = v >= goalMinutes;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelect(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            v > 0 ? formatMinutes(v) : '',
                            style: TextStyle(
                              color: isSel ? palette.accent : palette.textMuted,
                              fontSize: 10,
                              fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                              fontFeatures: TabularText.features,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            width: isSel ? 24 : 20,
                            height: max(6.0, ratio * 114),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? palette.accent
                                  : hitGoal
                                      ? palette.accent.withValues(alpha: 0.65)
                                      : palette.surfaceAlt,
                              borderRadius: BorderRadius.circular(8),
                              border: isSel
                                  ? Border.all(color: palette.textPrimary.withValues(alpha: 0.25), width: 1)
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            labels[i],
                            style: TextStyle(
                              color: isSel ? palette.textPrimary : palette.textMuted,
                              fontSize: 11,
                              fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(min(x + 4, size.width), 0), paint);
      x += 8;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) => oldDelegate.color != color;
}

class SubjectDonutPainter extends CustomPainter {
  final List<MapEntry<SubjectTag, int>> data;
  final Color emptyColor;

  SubjectDonutPainter({required this.data, required this.emptyColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final total = data.fold(0, (a, e) => a + e.value);

    if (total == 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = emptyColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14,
      );
      return;
    }

    double start = -pi / 2;
    const gap = 0.05;
    for (final entry in data) {
      final sweep = (entry.value / total) * 2 * pi;
      final paint = Paint()
        ..color = entry.key.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, start + gap / 2, max(0.02, sweep - gap), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant SubjectDonutPainter oldDelegate) => true;
}

class HeatmapGrid extends StatelessWidget {
  final int Function(DateTime) getMinutes;
  final ReclaimPalette palette;
  final int weeks;

  const HeatmapGrid({
    super.key,
    required this.getMinutes,
    required this.palette,
    this.weeks = 13,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayIdx = now.weekday - 1; // 0=Mon..6=Sun
    final totalDays = weeks * 7;

    Color cellColor(int mins) {
      if (mins <= 0) return palette.surfaceAlt;
      if (mins < 30) return palette.accent.withValues(alpha: 0.28);
      if (mins < 75) return palette.accent.withValues(alpha: 0.52);
      if (mins < 150) return palette.accent.withValues(alpha: 0.78);
      return palette.accent;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 4.0;
        final cellSize = ((constraints.maxWidth - (weeks - 1) * spacing) / weeks).clamp(10.0, 22.0);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(weeks, (w) {
            return Column(
              children: List.generate(7, (d) {
                final daysAgo = (weeks - 1 - w) * 7 + (todayIdx - d);
                if (daysAgo < 0 || daysAgo > totalDays) {
                  return SizedBox(width: cellSize, height: cellSize + spacing);
                }
                final dt = now.subtract(Duration(days: daysAgo));
                final mins = getMinutes(dt);
                return Container(
                  margin: const EdgeInsets.only(bottom: spacing),
                  width: cellSize,
                  height: cellSize,
                  decoration: BoxDecoration(
                    color: cellColor(mins),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            );
          }),
        );
      },
    );
  }
}
