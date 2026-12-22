part of 'main.dart';

// Timings are shared by the editor and transfer UI, never by native work.
abstract final class _Motion {
  static const instant = 80, fast = 140, normal = 180, emphasis = 240;
  static const progress = 200, phase = 160, flow = 1600;
  // Keep small acknowledgements flowing across the 180 ms transfer poll,
  // while giving bigger batches time to traverse intermediate percentages.
  static const progressMin = 240, progressMax = 1200;
  static const progressPerPercent = 16;
}

bool _motionEnabled(BuildContext context) =>
    !MediaQuery.disableAnimationsOf(context) &&
    !MediaQuery.of(context).accessibleNavigation &&
    TickerMode.of(context);

Duration _motion(BuildContext context, int ms) =>
    _motionEnabled(context) ? Duration(milliseconds: ms) : Duration.zero;

AnimationStyle _sheetMotion(BuildContext context) => AnimationStyle(
      duration: _motion(context, _Motion.normal),
      reverseDuration: _motion(context, _Motion.fast),
    );

// Keep visuals bounded by reported work. Retarget from the displayed value
// rather than starting a new tween at the last reported percentage. Repeated
// reports must not restart the animation; a correction must stop the old tween.
void _retargetProgress(AnimationController progress, double target,
    double previousTarget, {required bool animate, Curve curve = Curves.linear}) {
  if (!animate || target <= progress.value) {
    if (progress.value != target || progress.isAnimating) progress.value = target;
  } else if (!progress.isAnimating || target != previousTarget) {
    // Use a distance-based duration rather than squeezing every size of jump
    // into 200 ms. Elapsed vsync time makes this independent of refresh rate.
    final distance = target - progress.value;
    final ms = (distance * 100 * _Motion.progressPerPercent)
        .ceil().clamp(_Motion.progressMin, _Motion.progressMax).toInt();
    progress.animateTo(target, duration: Duration(milliseconds: ms), curve: curve);
  }
}

// This label listens to the same animation as the bar and perimeter. Only
// its small subtree rebuilds on a tick; the editor/artwork stays untouched.
// Semantics are supplied separately by the caller using the real reported
// percentage, not by the animated text.
class _OperationPercent extends StatelessWidget {
  final Animation<double> progress;
  final TextStyle? style;
  final Key? textKey;
  final bool indeterminate;
  final int maximum;
  final TextAlign textAlign;
  const _OperationPercent({required this.progress, this.style, this.textKey,
    this.indeterminate = false, this.maximum = 100,
    this.textAlign = TextAlign.end});

  @override
  Widget build(BuildContext context) {
    final resolved = DefaultTextStyle.of(context).style.merge(style);
    // Tabular figures plus a width reserved for the largest value prevent
    // the neighbouring content from shifting at 9 -> 10 or 99 -> 100.
    final measure = TextPainter(text: TextSpan(text: '$maximum%', style: resolved),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context), maxLines: 1)..layout();
    final width = measure.width.ceilToDouble();
    measure.dispose();
    return ExcludeSemantics(child: SizedBox(width: width,
      child: AnimatedBuilder(animation: progress, builder: (_, __) {
        final percent = (progress.value * 100 + 1e-9).floor()
            .clamp(0, maximum).toInt();
        return Text(indeterminate ? '—' : '$percent%', key: textKey,
          style: style, textAlign: textAlign, maxLines: 1);
      }),
    ));
  }
}

// A single-painted bar shared by Auto and Transfer. An unknown total uses a
// moving segment, never a fabricated percentage. No image work is scheduled.
class _OperationProgressBar extends StatelessWidget {
  final Animation<double> progress;
  final Animation<double>? flow;
  final Color color, track;
  final bool sweep, animate;
  const _OperationProgressBar({required this.progress, required this.color,
    required this.track, this.flow, this.sweep = false, this.animate = true});
  @override
  Widget build(BuildContext context) => RepaintBoundary(
      child: SizedBox(height: 5, width: double.infinity,
          child: CustomPaint(painter: _OperationBarPainter(
              progress, flow, color, track, sweep, animate))));
}

class _OperationBarPainter extends CustomPainter {
  final Animation<double> progress;
  final Animation<double>? flow;
  final Color color, track;
  final bool sweep, animate;
  _OperationBarPainter(this.progress, this.flow, this.color, this.track,
      this.sweep, this.animate)
      : super(repaint: sweep && animate ? flow : progress);

  @override
  void paint(Canvas canvas, Size size) {
    final full = RRect.fromRectAndRadius(Offset.zero & size,
        const Radius.circular(3));
    canvas.drawRRect(full, Paint()..color = track);
    canvas.save();
    canvas.clipRRect(full);
    final pen = Paint()..color = color;
    if (sweep) {
      final start = animate ? (flow?.value ?? 0) * size.width : 0.0;
      final end = start + .22 * size.width;
      canvas.drawRect(Rect.fromLTRB(start, 0, math.min(end, size.width),
          size.height), pen);
      if (end > size.width) {
        canvas.drawRect(Rect.fromLTRB(0, 0, end - size.width, size.height), pen);
      }
    } else {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width * progress.value,
          size.height), pen);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OperationBarPainter old) =>
      progress != old.progress || flow != old.flow || color != old.color ||
      track != old.track || sweep != old.sweep || animate != old.animate;
}

// Dim only the presentation stage, behind the artwork. The surrounding
// controls keep their theme and contrast, including in Light mode.
class _OperationRoom extends StatelessWidget {
  final bool active, animate;
  final Widget child;
  const _OperationRoom({required this.active, required this.animate,
    required this.child});

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand, clipBehavior: Clip.none, children: [
      Positioned.fill(child: IgnorePointer(child: AnimatedOpacity(
        key: const ValueKey('operation-room'),
        opacity: active && !highContrast ? 1 : 0,
        duration: animate ? const Duration(milliseconds: _Motion.emphasis)
            : Duration.zero,
        curve: Curves.easeInOutSine,
        child: const DecoratedBox(decoration: BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          gradient: RadialGradient(
            colors: [Color(0xff141724), Color(0xff080a10), Color(0xff030408)],
            stops: [0, .57, 1], radius: .85),
        )),
      ))),
      child,
    ]);
}

// Shared perimeter geometry; the light spill is a presentation-only overlay.
// No artwork pixels, exported files or native rendering settings are changed.
void _paintOperationOutline(Canvas canvas, Size size, {
    required double progress, required double flow,
    required Color color, required Color track,
    bool complete = false, bool sweep = false, bool animate = true,
    bool staticSweep = false, bool highlight = true, double inset = 1.5}) {
    if (size.shortestSide < 2 * inset + 24) return;
    final r = (Offset.zero & size).deflate(inset);
    const radius = 11.0;
    final path = Path()
      ..moveTo(r.center.dx, r.top)
      ..lineTo(r.right - radius, r.top)
      ..quadraticBezierTo(r.right, r.top, r.right, r.top + radius)
      ..lineTo(r.right, r.bottom - radius)
      ..quadraticBezierTo(r.right, r.bottom, r.right - radius, r.bottom)
      ..lineTo(r.left + radius, r.bottom)
      ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - radius)
      ..lineTo(r.left, r.top + radius)
      ..quadraticBezierTo(r.left, r.top, r.left + radius, r.top)
      ..close();
    final metric = path.computeMetrics().first;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final luminous = highlight && !highContrast;
    if (complete) {
      canvas.drawPath(path, pen);
      return;
    }

    // All distances are in logical pixels along the perimeter. In particular,
    // the leading accent follows corners and wraps through the top seam.
    void strokeSegment(double start, double end, Paint paint) {
      if (end <= start) return;
      if (start >= metric.length) {
        start -= metric.length;
        end -= metric.length;
      }
      canvas.drawPath(
          metric.extractPath(start, math.min(end, metric.length)), paint);
      if (end > metric.length) {
        canvas.drawPath(metric.extractPath(0, end - metric.length), paint);
      }
    }

    double start = 0;
    double end;
    if (sweep) {
      if (!animate && !staticSweep) {
        if (luminous) {
          canvas.drawPath(path, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4)
            ..color = color.withAlpha(100));
        }
        canvas.drawPath(path, pen);
        return;
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = track
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
      start = (animate ? flow : 0.0) * metric.length;
      end = start + .22 * metric.length;
    } else {
      end = metric.length * progress.clamp(0.0, 1.0);
    }
    if (end <= start) return;
    const neon = Color(0xff35bfff);
    if (luminous) {
      // Soft reflected light along the already completed line. One small
      // blurred stroke and a radial head halo keep the glow inexpensive.
      strokeSegment(start, end, Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 9
        ..color = color.withAlpha(125)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4.5));
      final tip = metric.getTangentForOffset(end % metric.length)?.position;
      if (tip != null) {
        const radius = 20.0;
        canvas.drawCircle(tip, radius, Paint()
          ..shader = ui.Gradient.radial(tip, radius,
            const [Color(0x9935bfff), Color(0x3835bfff), Color(0x0035bfff)],
            const [0, .36, 1]));
      }
      // A faint inner halo creates the impression of light washing over
      // the edge of the canvas without a filter on the artwork.
      strokeSegment(start, end, Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5.5
        ..color = color.withAlpha(80));
    }
    if (luminous) pen.strokeWidth = 2.8;
    strokeSegment(start, end, pen);
    if (!luminous) return;

    // A short, brighter blue filament fades into the luminous line.
    final head = math.min(32.0, end - start);
    for (var i = 0; i < 8; i++) {
      final t = (i + 1) / 8;
      pen.color = Color.lerp(color, neon, .77 * t * t)!;
      strokeSegment(end - head * (1 - i / 8), end, pen);
    }

}

// A single keyed fade never crossfades overlapping labels or shifts the image.
class _OperationFade extends StatelessWidget {
  final bool animate;
  final Widget child;
  const _OperationFade({required this.animate, required this.child, super.key});
  @override
  Widget build(BuildContext context) {
    if (!animate) return child;
    return TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: _Motion.phase),
        tween: Tween(begin: 0, end: 1), curve: Curves.easeOutCubic,
        child: child,
        builder: (_, opacity, child) => Opacity(opacity: opacity, child: child));
  }
}

class _OperationCheck extends StatelessWidget {
  final Color color;
  final bool animate;
  final double size;
  const _OperationCheck({required this.color, required this.animate,
    required this.size, super.key});
  @override
  Widget build(BuildContext context) {
    if (!animate) {
      return CustomPaint(size: Size.square(size), painter: _Check(1, color));
    }
    return TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: _Motion.progress),
        tween: Tween(begin: 0, end: 1), curve: Curves.easeOutCubic,
        builder: (_, v, __) =>
            CustomPaint(size: Size.square(size), painter: _Check(v, color)));
  }
}

class _Check extends CustomPainter {
  final double fraction;
  final Color color;
  const _Check(this.fraction, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(size.center(Offset.zero), size.width / 2,
        Paint()..color = color.withAlpha(40));
    final path = Path()
      ..moveTo(size.width * .25, size.height * .52)
      ..lineTo(size.width * .43, size.height * .70)
      ..lineTo(size.width * .76, size.height * .32);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
        metric.extractPath(0, metric.length * fraction),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_Check old) =>
      fraction != old.fraction || color != old.color;
}

// Auto uses the same progress timing and painters as Transfer. Keeping the
// controllers here limits animation frames to the small paint boundaries,
// rather than rebuilding the image editor or asking the native renderer to work.
class AutoProgressVisuals {
  final Animation<double> progress, flow;
  final bool animate, indeterminate;
  const AutoProgressVisuals(this.progress, this.flow, this.animate,
      this.indeterminate);

  Widget bar({required String label, String? value, Key? key}) =>
      Semantics(key: key, label: label, value: value,
          child: _OperationProgressBar(progress: progress, flow: flow,
              color: _accentInk, track: _hairline,
              sweep: indeterminate, animate: animate));

  Widget percentage({TextStyle? style, Key? key}) => _OperationPercent(
      progress: progress, indeterminate: indeterminate, textKey: key,
      style: style);

  CustomPainter outline({double inset = 1.5}) => _AutoOutlinePainter(
      progress, flow, highContrast ? _accentInk : accent,
      highContrast ? _hairline : accent.withAlpha(42),
      indeterminate, animate, inset);
}

class AutoProgressMotion extends StatefulWidget {
  final bool active, conserve;
  final int run;
  // Null is initial analysis, for which no numeric total is available.
  final double? fraction;
  final Widget Function(BuildContext, AutoProgressVisuals) builder;
  const AutoProgressMotion({required this.active, required this.run,
    required this.fraction, required this.conserve, required this.builder,
    super.key});

  @override
  State<AutoProgressMotion> createState() => _AutoProgressMotionState();
}

class _AutoProgressMotionState extends State<AutoProgressMotion>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController reveal = AnimationController(vsync: this);
  late final AnimationController flow = AnimationController(vsync: this,
      duration: const Duration(milliseconds: _Motion.flow));
  bool foreground = true, motionEnabled = true;
  double revealTarget = 0;
  bool get animate => foreground && motionEnabled && !widget.conserve;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    foreground = state == null || state == AppLifecycleState.resumed ||
        state == AppLifecycleState.detached;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    motionEnabled = _motionEnabled(context);
    sync();
  }

  @override
  void didUpdateWidget(AutoProgressMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.run != widget.run || (oldWidget.active && !widget.active)) {
      reveal.value = 0;
      revealTarget = 0;
      flow.value = 0;
    }
    sync();
  }

  void sync() {
    final unknown = widget.active && widget.fraction == null;
    if (animate && unknown) {
      if (!flow.isAnimating) flow.repeat();
    } else {
      flow.stop();
    }
    final target = widget.active
        ? (widget.fraction ?? 0.0).clamp(0.0, 1.0).toDouble() : 0.0;
    _retargetProgress(reveal, target, revealTarget,
        animate: animate && widget.active && !unknown);
    revealTarget = target;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final next = state == AppLifecycleState.resumed;
    if (next == foreground) return;
    setState(() => foreground = next);
    sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    reveal.dispose();
    flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context,
      AutoProgressVisuals(reveal, flow, animate, widget.fraction == null));
}

class _AutoOutlinePainter extends CustomPainter {
  final Animation<double> progress, flow;
  final Color color, track;
  final bool sweep, animate;
  final double inset;
  _AutoOutlinePainter(this.progress, this.flow, this.color, this.track,
      this.sweep, this.animate, this.inset)
      : super(repaint: sweep && animate ? flow : progress);

  @override
  void paint(Canvas canvas, Size size) => _paintOperationOutline(canvas, size,
      progress: progress.value, flow: flow.value, color: color, track: track,
      sweep: sweep, animate: animate, staticSweep: true, inset: inset);

  @override
  bool shouldRepaint(_AutoOutlinePainter old) =>
      progress != old.progress || flow != old.flow || color != old.color ||
      track != old.track || sweep != old.sweep || animate != old.animate ||
      inset != old.inset;
}


