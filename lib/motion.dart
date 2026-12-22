part of 'main.dart';

// Timings are shared by the editor and transfer UI, never by native work.
abstract final class _Motion {
  static const instant = 80, fast = 140, normal = 180, emphasis = 240;
  static const progress = 200, phase = 160, flow = 1600;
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

// Keep visuals bounded by reported work. A repeated update must not restart
// an in-flight animation, and disabled motion must snap to the actual target.
void _retargetProgress(AnimationController progress, double target,
    double previousTarget, {required bool animate, Curve curve = Curves.easeOutSine}) {
  if (!animate || target < progress.value) {
    if (progress.value != target || progress.isAnimating) progress.value = target;
  } else if (target != progress.value &&
      (!progress.isAnimating || target != previousTarget)) {
    // The controller samples elapsed vsync time, not a per-frame increment.
    // Retarget from the currently displayed fraction, so dropped or faster
    // frames change sampling density without changing the motion duration.
    progress.animateTo(target,
        duration: const Duration(milliseconds: _Motion.progress), curve: curve);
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

// Shared perimeter geometry. Only the edge is painted; the image is not
// masked, filtered or re-rendered to show progress.
void _paintOperationOutline(Canvas canvas, Size size, {
    required double progress, required double flow,
    required Color color, required Color track,
    bool complete = false, bool sweep = false, bool animate = true,
    bool staticSweep = false, bool highlight = true, double inset = 1.5}) {
    if (size.shortestSide < 26) return;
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
    strokeSegment(start, end, pen);
    if (!highlight || highContrast || end <= start) return;

    // A short tint fades into the existing accent rather than adding a heavy
    // blur, changing the artwork, or painting beyond acknowledged progress.
    const neon = Color(0xff35bfff);
    final head = math.min(32.0, end - start);
    for (var i = 0; i < 8; i++) {
      final t = (i + 1) / 8;
      pen.color = Color.lerp(color, neon, .70 * t * t)!;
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

  CustomPainter outline() => _AutoOutlinePainter(progress, flow,
      _accentInk, _hairline, indeterminate, animate);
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
  _AutoOutlinePainter(this.progress, this.flow, this.color, this.track,
      this.sweep, this.animate)
      : super(repaint: sweep && animate ? flow : progress);

  @override
  void paint(Canvas canvas, Size size) => _paintOperationOutline(canvas, size,
      progress: progress.value, flow: flow.value, color: color, track: track,
      sweep: sweep, animate: animate, staticSweep: true);

  @override
  bool shouldRepaint(_AutoOutlinePainter old) =>
      progress != old.progress || flow != old.flow || color != old.color ||
      track != old.track || sweep != old.sweep || animate != old.animate;
}

