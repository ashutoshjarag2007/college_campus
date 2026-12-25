import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Theme palette required by the student dashboard spec.
class AppColors {
  static const primary = Color(0xFF2563EB); // royal blue
  static const secondary = Color(0xFF7C3AED); // purple
  static const accent = Color(0xFF06B6D4); // cyan
  static const success = Color(0xFF16A34A); // green
  static const absent = Color(0xFFEF4444); // red
  static const pending = Color(0xFFF59E0B); // orange
  static const bg = Color(0xFFF0F6FF); // very light blue
}

Color pctColor(double pct) =>
    pct >= 75 ? AppColors.success : pct >= 65 ? AppColors.pending : AppColors.absent;

String pctLabel(double pct) =>
    pct >= 75 ? 'Good Attendance' : 'Low Attendance';

/// Fade-in + slide-up entrance animation.
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final Duration delay;
  final double offset;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 24,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        final start = (delay.inMilliseconds / 600).clamp(0.0, 0.9);
        final local = ((t - start) / (1 - start)).clamp(0.0, 1.0);
        final curved = Curves.easeOutCubic.transform(local);
        return Opacity(
          opacity: curved,
          child: Transform.translate(
            offset: Offset(0, offset * (1 - curved)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Animated number count-up.
class CountUpText extends StatelessWidget {
  final double value;
  final int decimals;
  final TextStyle? style;
  final String suffix;

  const CountUpText({
    super.key,
    required this.value,
    this.decimals = 0,
    this.style,
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        '${v.toStringAsFixed(decimals)}$suffix',
        style: style,
      ),
    );
  }
}

/// Animated circular progress ring.
class PercentRing extends StatelessWidget {
  final double percent; // 0-100
  final double size;
  final double strokeWidth;
  final Widget? center;

  const PercentRing({
    super.key,
    required this.percent,
    this.size = 140,
    this.strokeWidth = 12,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: (percent / 100).clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => CustomPaint(
        size: Size.square(size),
        painter: _RingPainter(
          progress: t,
          strokeWidth: strokeWidth,
          color: pctColor(percent),
        ),
        child: child,
      ),
      child: center,
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color color;

  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [color.withValues(alpha: 0.7), color],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

/// Animated linear progress bar (0-100).
class AnimatedPercentBar extends StatelessWidget {
  final double percent;
  final double height;

  const AnimatedPercentBar({
    super.key,
    required this.percent,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: (percent / 100).clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: t,
          minHeight: height,
          backgroundColor: Colors.white.withValues(alpha: 0.35),
          valueColor: AlwaysStoppedAnimation(pctColor(percent)),
        ),
      ),
    );
  }
}

/// Scale-down press animation wrapper.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );
  }
}

/// Shimmer placeholder for loading states.
class ShimmerBox extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;

  const ShimmerBox({
    super.key,
    required this.height,
    this.width,
    this.radius = 12,
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            colors: [
              Colors.grey.shade300,
              Colors.grey.shade100,
              Colors.grey.shade300,
            ],
            stops: [
              (_c.value - 0.3).clamp(0.0, 1.0),
              _c.value.clamp(0.0, 1.0),
              (_c.value + 0.3).clamp(0.0, 1.0),
            ],
          ),
        ),
      ),
    );
  }
}
