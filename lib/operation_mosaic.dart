part of 'main.dart';

/// One cell per displayed percent. Native completion alone unlocks cell 100.
abstract final class MosaicPlan {
  static final cells = List<int>.unmodifiable(
      List.generate(100, (i) => i)..shuffle(math.Random(0x51f7)));
  static int count(double percent, {required bool complete}) =>
      (percent + 1e-9).floor().clamp(0, complete ? 100 : 99).toInt();

  static Rect tile(Rect frame, int cell) {
    final x = cell % 10, y = cell ~/ 10;
    return Rect.fromLTRB(
        frame.left + frame.width * x / 10, frame.top + frame.height * y / 10,
        frame.left + frame.width * (x + 1) / 10, frame.top + frame.height * (y + 1) / 10);
  }

  // A diagonal wave, with a short overlap between neighbouring flips.
  static double flip(int cell, double ms) =>
      ((ms - (cell % 10 + cell ~/ 10) * 28) / 420).clamp(0.0, 1.0).toDouble();
  static const end = 2550.0;
}

class OperationMosaic extends StatefulWidget {
  final Animation<double> progress;
  final int percent;
  final bool active, complete, animate, lightweight;
  final VoidCallback onFinish;
  const OperationMosaic({super.key, required this.progress, required this.percent,
    required this.complete, required this.animate, required this.lightweight,
    required this.onFinish, this.active = true});

  @override
  State<OperationMosaic> createState() => _OperationMosaicState();
}

class _OperationMosaicState extends State<OperationMosaic>
    with SingleTickerProviderStateMixin {
  final anchor = GlobalKey();
  final portal = OverlayPortalController()..show();
  final scene = _MosaicScene();
  late final Ticker ticker = createTicker(tick);
  Duration last = Duration.zero;
  bool notified = false;

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(syncProgress);
    sync();
  }

  @override
  void didUpdateWidget(OperationMosaic old) {
    super.didUpdateWidget(old);
    if (widget.progress != old.progress) {
      old.progress.removeListener(syncProgress);
      widget.progress.addListener(syncProgress);
    }
    sync();
  }

  void syncProgress() {
    if (!widget.active || !widget.animate || scene.finishing) return;
    // Auto resets its bar as the result panel opens. Keep all landed cells.
    scene.advanceTo(math.min(scene.target.toDouble(), widget.progress.value * 100));
  }

  void sync() {
    if (!widget.active) {
      ticker.stop();
      return;
    }
    final target = MosaicPlan.count(widget.percent.toDouble(), complete: false);
    scene.lightweight = widget.lightweight;
    if (!widget.animate) {
      ticker.stop();
      scene.advanceTo(widget.complete ? 100 : target.toDouble());
      if (widget.complete) finish();
      return;
    }
    if (widget.complete) {
      scene.finish();
    } else {
      scene.report(target);
      syncProgress();
    }
    if (!ticker.isActive && (scene.finishing || scene.value < scene.target)) {
      last = Duration.zero;
      ticker.start();
    }
  }

  void tick(Duration now) {
    final dt = _visualStep(now - last);
    last = now;
    scene.step(dt.inMicroseconds / 1000);
    if (scene.finishing && scene.reveal >= MosaicPlan.end) {
      ticker.stop();
      finish();
    } else if (!scene.finishing && scene.value >= scene.target) {
      ticker.stop();
    }
  }

  void finish() {
    if (notified) return;
    notified = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.complete && widget.active) widget.onFinish();
    });
  }

  @override
  void dispose() {
    widget.progress.removeListener(syncProgress);
    ticker.dispose();
    scene.faces.dispose();
    scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active || (!widget.animate && widget.complete)) {
      return const SizedBox.shrink();
    }
    final mask = IgnorePointer(child: RepaintBoundary(key: anchor, child:
        CustomPaint(painter: MosaicTilePainter._(scene), willChange: widget.animate)));
    if (!widget.animate) return mask;
    return OverlayPortal(controller: portal, child: mask,
        overlayChildBuilder: (context) => SizedBox.expand(child: IgnorePointer(
            child: RepaintBoundary(child: CustomPaint(
                painter: _MosaicFlight(scene, anchor), willChange: true)))));
  }
}

class _MosaicScene extends ChangeNotifier {
  // Wingbeats only repaint the flight overlay. The grid redraws on
  // landings and during the flip, then stays transparent through the glow.
  final faces = ValueNotifier<int>(0);
  double value = 0, elapsed = 0;
  int target = 0;
  final starts = List<double>.filled(100, 0);
  double? _finishAt;
  double _from = 0, _duration = 0;
  bool lightweight = false;
  bool get finishing => _finishAt != null;
  double get reveal => finishing ? elapsed - _finishAt! - _duration - 100 : -1;
  int get landed => MosaicPlan.count(value, complete: finishing);

  void report(int next) {
    if (next <= target) return;
    for (var i = target; i < next; i++) {
      // Spread large reports across the display clock. A new batch cannot
      // redirect an existing butterfly or send it back off screen.
      starts[i] = math.max(value, i + 1.0 - (lightweight ? 6 : 14));
    }
    target = next;
  }

  void advanceTo(double next) {
    if (next <= value) return;
    final before = landed;
    value = (next - target).abs() < 1e-9 ? target.toDouble() : next;
    if (landed != before) faces.value++;
    notifyListeners();
  }

  void finish() {
    if (finishing) return;
    report(100);
    _from = value;
    _duration = (100 - value).clamp(1.0, 100.0).toDouble() * 8 + 420;
    _finishAt = elapsed;
  }

  void step(double ms) {
    final before = landed;
    final previous = reveal;
    elapsed += ms;
    if (finishing) {
      final t = ((elapsed - _finishAt!) / _duration).clamp(0.0, 1.0).toDouble();
      value = _from + (100 - _from) * Curves.easeInOutSine.transform(t);
    }
    if (before != landed || (reveal >= 0 && previous < 924)) faces.value++;
    notifyListeners();
  }
}

class MosaicTilePainter extends CustomPainter {
  final _MosaicScene scene;
  MosaicTilePainter._(this.scene) : super(repaint: scene.faces);
  int get tiles => scene.landed;
  double get revealMillis => scene.reveal;
  static const paper = Color(0xff151222);
  // Sample the startup artwork at ten columns, keeping its pigment palette.
  static final inks = List<Color>.generate(100, (cell) {
    final x = ((cell % 10 + .5) * .8).floor();
    return _CrystalFlight._tileColours[(cell ~/ 10) * 8 + x];
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || scene.reveal >= 924) return;
    final frame = Offset.zero & size;
    final pen = Paint()..isAntiAlias = false;
    if (scene.reveal < 0) canvas.drawRect(frame, pen..color = paper);
    for (var i = 0; i < scene.landed; i++) {
      final cell = MosaicPlan.cells[i];
      final rect = MosaicPlan.tile(frame, cell);
      final t = MosaicPlan.flip(cell, scene.reveal);
      if (t == 1) continue;
      if (scene.reveal >= 0) {
        // Open the reverse face directly onto the live texture or Image.
        // No GPU readback, extra image decode or 100 separate image widgets.
        final angle = math.pi * Curves.easeInOutSine.transform(t);
        final width = math.cos(angle);
        if (width < 0) {
          final gap = rect.width * (1 + width) / 2;
          pen.color = paper;
          canvas.drawRect(Rect.fromLTRB(rect.left, rect.top,
              rect.left + gap, rect.bottom), pen);
          canvas.drawRect(Rect.fromLTRB(rect.right - gap, rect.top,
              rect.right, rect.bottom), pen);
          canvas.drawRect(rect, pen..color =
              Colors.black.withAlpha((145 * (1 + width)).round()));
          continue;
        }
        canvas.drawRect(rect, pen..color = paper);
        canvas.save();
        canvas.translate(rect.center.dx, rect.center.dy);
        canvas.transform((Matrix4.identity()
          ..setEntry(3, 2, .18 / rect.width)
          ..rotateY(angle)).storage);
        final face = rect.shift(-rect.center).deflate(.55);
        canvas.drawRect(face, pen..color = Color.lerp(inks[cell],
            const Color(0xffeadbff), .45 * math.sin(angle))!);
        canvas.restore();
      } else {
        final face = rect.deflate(.55);
        canvas.drawRect(face, pen..color = inks[cell]);
        canvas.drawRect(Rect.fromLTWH(face.left, face.top, face.width, .8),
            pen..color = const Color(0x28ffffff));
      }
    }
  }

  @override
  bool shouldRepaint(MosaicTilePainter old) => old.scene != scene;
}

// Paint in the route overlay so flights cross the actual viewport boundary.
// The anchored mask stays inside the artwork and never covers the controls.
class _MosaicFlight extends CustomPainter {
  final _MosaicScene scene;
  final GlobalKey anchor;
  _MosaicFlight(this.scene, this.anchor) : super(repaint: scene);

  @override
  void paint(Canvas canvas, Size size) {
    final box = anchor.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize || size.isEmpty) return;
    final frame = Rect.fromPoints(box.localToGlobal(Offset.zero),
        box.localToGlobal(box.size.bottomRight(Offset.zero)));
    if (!frame.isFinite || frame.isEmpty) return;
    final unit = frame.shortestSide / 10;
    final ms = scene.reveal;
    if (ms < 0) {
      for (var i = scene.landed; i < scene.target; i++) {
        final start = scene.starts[i];
        if (scene.value < start) break;
        final t = ((scene.value - start) / (i + 1 - start)).clamp(0.0, 1.0).toDouble();
        final destination = MosaicPlan.tile(frame, MosaicPlan.cells[i]).center;
        fly(canvas, size, destination, unit, i, t, false);
      }
    } else {
      // Departures start inside the frame. Only the portion beyond its
      // silhouette is visible, including partially occluded wing tips.
      canvas.save();
      canvas.clipRect(frame.inflate(3), clipOp: ui.ClipOp.difference);
      for (var i = 0; i < (scene.lightweight ? 8 : 18); i++) {
        final t = (ms - 620 - i * 26) / 730;
        if (t >= 0 && t < 1) {
          fly(canvas, size, frame.center, unit, i * 5, t, true);
        }
      }
      canvas.restore();
    }
    final power = ms < 0 ? 0.0 :
        Curves.easeOut.transform((ms / 650).clamp(0.0, 1.0).toDouble()) *
        (1 - Curves.easeInOut.transform(((ms - 1450) / 1100).clamp(0.0, 1.0).toDouble()));
    final rim = RRect.fromRectAndRadius(frame.inflate(3), const Radius.circular(5));
    final pen = Paint()..style = PaintingStyle.stroke;
    if (power > 0 && !highContrast) {
      for (final width in const [28.0, 16.0, 8.0]) {
        canvas.drawRRect(rim, pen..strokeWidth = width
          ..color = const Color(0xffbb83ff).withAlpha((power * 520 / width).round()));
      }
    }
    canvas.drawRRect(rim, pen..strokeWidth = 1.6 + power
      ..color = Color.lerp(const Color(0xffa487cb), const Color(0xfff9efff), power)!
          .withAlpha((255 * (ms < 0 ? 1.0 : math.max(power, 1 - ms / 650))).round()));
  }

  void fly(Canvas canvas, Size size, Offset target, double unit, int i,
      double t, bool leaving) {
    final plan = StartupMosaicTimeline.planAt(i % (StartupMosaicTimeline.pixelCount - 1) + 1);
    final angle = plan.angle + (leaving ? math.pi : 0);
    final dir = Offset.fromDirection(angle);
    final normal = Offset(-dir.dy, dir.dx);
    final dx = dir.dx > 0 ? size.width - target.dx : target.dx;
    final dy = dir.dy > 0 ? size.height - target.dy : target.dy;
    final distance = math.min(dx / dir.dx.abs(), dy / dir.dy.abs()) + unit * 2;
    final outside = target + dir * distance;
    final a = target + (dir * .27 + normal * plan.bendA) * distance;
    final b = target + (dir * .72 + normal * plan.bendB) * distance;
    final u = leaving ? t * (.6 + .4 * t) : (1 - t) * (1 - .55 * t);
    final tangent = _CrystalFlight._tangent(target, a, b, outside, u);
    final point = _CrystalFlight._curve(target, a, b, outside, u) +
        normal * (unit * .22 * math.sin(3 * math.pi * t) * math.sin(math.pi * t));
    final fold = StartupMosaicTimeline.wingFoldAt(scene.elapsed, plan.hz,
        phase: plan.phase, amplitude: plan.amplitude);
    final width = unit * plan.size * (leaving ? 1.0 : 1 - math.pow(t, 5).toDouble());
    _CrystalFlight._butterfly(canvas, point, width,
        tangent.direction + (leaving ? math.pi / 2 : -math.pi / 2), fold,
        bias: .1 * math.sin(plan.phase + scene.elapsed * .02));
  }

  @override
  bool shouldRepaint(_MosaicFlight old) => old.scene != scene || old.anchor != anchor;
}
