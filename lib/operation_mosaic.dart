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
        frame.left + frame.width * x / 10,
        frame.top + frame.height * y / 10,
        frame.left + frame.width * (x + 1) / 10,
        frame.top + frame.height * (y + 1) / 10);
  }

  // A diagonal wave, with a short overlap between neighbouring flips.
  static double flip(int cell, double ms) {
    final t = ((ms - (cell % 10 + cell ~/ 10) * 18) / 310)
        .clamp(0.0, 1.0).toDouble();
    final remaining = 1 - t;
    return 1 - remaining * remaining * remaining;
  }
  static const flipEnd = 634.0;
  static const end = 1050.0;
}

/// Reduced motion keeps the outline and the confirmed progress bar, without
/// masking the image. Accessible navigation alone does not request this mode.
bool _operationArtworkEnabled(BuildContext context) =>
    !MediaQuery.disableAnimationsOf(context);

class OperationFrameEffect extends StatelessWidget {
  final int percent;
  final bool active, complete, lightweight;
  final VoidCallback onFinish;
  final GlobalKey? flightRegion;
  const OperationFrameEffect(
      {super.key,
      required this.percent,
      required this.complete,
      required this.lightweight,
      required this.onFinish,
      this.flightRegion,
      this.active = true});

  @override
  Widget build(BuildContext context) => _operationArtworkEnabled(context)
      ? OperationMosaic(
          percent: percent,
          flightRegion: flightRegion,
          active: active,
          complete: complete,
          lightweight: lightweight,
          onFinish: onFinish)
      : NeonFrame(
          active: active,
          complete: complete,
          animate: false,
          lightweight: lightweight,
          onFinish: onFinish);
}

class OperationMosaic extends StatefulWidget {
  final int percent;
  final bool active, complete, lightweight;
  final VoidCallback onFinish;
  final GlobalKey? flightRegion;
  const OperationMosaic(
      {super.key,
      required this.percent,
      required this.complete,
      required this.lightweight,
      required this.onFinish,
      this.flightRegion,
      this.active = true});

  @override
  State<OperationMosaic> createState() => _OperationMosaicState();
}

class _OperationMosaicState extends State<OperationMosaic>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final anchor = GlobalKey();
  final flightCanvas = GlobalKey();
  final portal = OverlayPortalController()..show();
  final scene = _MosaicScene();
  late final Ticker ticker = createTicker(tick);
  Duration last = Duration.zero;
  bool notified = false;
  bool foreground = true;
  bool tickerEnabled = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    foreground = lifecycle == null ||
        lifecycle == AppLifecycleState.resumed ||
        lifecycle == AppLifecycleState.detached;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    tickerEnabled = TickerMode.of(context);
    sync();
  }

  @override
  void didUpdateWidget(OperationMosaic old) {
    super.didUpdateWidget(old);
    if (!widget.active && old.active) {
      notified = false;
      scene.reset();
    }
    sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    sync();
  }

  void sync() {
    if (!widget.active || notified) {
      ticker.stop();
      return;
    }
    scene.lightweight = widget.lightweight;
    scene.report(MosaicPlan.count(widget.percent.toDouble(), complete: false));
    if (widget.complete) scene.finish();
    final moving = scene.finishing || scene.landed < scene.target;
    if (!foreground || !tickerEnabled || !moving) {
      ticker.stop();
    } else if (!ticker.isActive) {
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
      notified = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.complete && widget.active) widget.onFinish();
      });
    } else if (!scene.finishing && scene.landed >= scene.target) {
      ticker.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    scene.faces.dispose();
    scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();
    return OverlayPortal(
        controller: portal,
        child: IgnorePointer(
            child: RepaintBoundary(
                key: anchor,
                child: CustomPaint(
                    painter: MosaicTilePainter._(scene), willChange: true))),
        overlayChildBuilder: (context) => SizedBox.expand(
            child: IgnorePointer(
                child: RepaintBoundary(
                    child: CustomPaint(
                        key: flightCanvas,
                        painter: MosaicFlightPainter._(
                            scene, anchor, flightCanvas, widget.flightRegion),
                        willChange: true)))));
  }
}

class _MosaicScene extends ChangeNotifier {
  final faces = ValueNotifier<int>(0);
  static const approach = 360.0, spacing = 4.0;
  final starts = List<double>.filled(100, 0);
  final carriers = List<bool>.filled(100, false);
  double elapsed = 0;
  int target = 0, landed = 0;
  double? revealAt;
  bool lightweight = false;
  bool get finishing => revealAt != null;
  double get reveal => finishing ? elapsed - revealAt! : -1;
  int get flying {
    var n = 0;
    for (var i = landed; i < target && starts[i] <= elapsed; i++) {
      if (carriers[i]) n++;
    }
    return n;
  }

  void reset() {
    elapsed = 0;
    target = landed = 0;
    revealAt = null;
    faces.value++;
    notifyListeners();
  }

  void report(int next) {
    final group = math.max(1, ((next - target) / 4).ceil());
    for (var i = target; i < next; i++) {
      carriers[i] = (i - target + 1) % group == 0 || i + 1 == next;
      // Reports only queue landings. Even a single percent gets a full
      // visible approach, and later batches never jump a butterfly ahead.
      starts[i] = i == 0 ? elapsed : math.max(elapsed, starts[i - 1] + spacing);
    }
    if (next > target) target = next;
  }

  void finish() {
    if (finishing) return;
    report(100);
    revealAt = starts[99] + approach + 100;
  }

  void step(double ms) {
    final before = landed;
    final previous = reveal;
    elapsed += ms;
    while (landed < target && elapsed >= starts[landed] + approach) {
      landed++;
    }
    if (before != landed || (reveal >= 0 && previous < MosaicPlan.flipEnd)) faces.value++;
    notifyListeners();
  }
}

class MosaicTilePainter extends CustomPainter {
  final _MosaicScene scene;
  MosaicTilePainter._(this.scene) : super(repaint: scene.faces);
  int get tiles => scene.landed;
  double get revealMillis => scene.reveal;
  static const paper = Color(0xba1d2335);
  static const glint = Color(0xffedf5ff);
  // Sample the startup artwork at ten columns, keeping its pigment palette.
  static final inks = List<Color>.generate(100, (cell) {
    final x = ((cell % 10 + .5) * .8).floor();
    return Color.lerp(_CrystalFlight._tileColours[(cell ~/ 10) * 8 + x],
        glint, .26)!.withAlpha(190);
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || scene.reveal >= MosaicPlan.flipEnd) return;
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
        final angle = math.pi * t;
        final width = math.cos(angle);
        if (width < 0) {
          final gap = rect.width * (1 + width) / 2;
          pen.color = paper;
          canvas.drawRect(
              Rect.fromLTRB(rect.left, rect.top, rect.left + gap, rect.bottom),
              pen);
          canvas.drawRect(
              Rect.fromLTRB(
                  rect.right - gap, rect.top, rect.right, rect.bottom),
              pen);
          canvas.drawRect(rect,
              pen..color = Colors.black.withAlpha((145 * (1 + width)).round()));
          continue;
        }
        canvas.drawRect(rect, pen..color = paper);
        canvas.save();
        canvas.translate(rect.center.dx, rect.center.dy);
        canvas.transform((Matrix4.identity()
              ..setEntry(3, 2, .18 / rect.width)
              ..rotateY(angle))
            .storage);
        final face = rect.shift(-rect.center).deflate(.55);
        canvas.drawRect(
            face,
            pen
              ..color = Color.lerp(
                  inks[cell], const Color(0xffeadbff), .45 * math.sin(angle))!);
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
class MosaicFlightPainter extends CustomPainter {
  final _MosaicScene scene;
  final GlobalKey anchor, flightCanvas;
  final GlobalKey? flightRegion;
  MosaicFlightPainter._(this.scene, this.anchor, this.flightCanvas,
      this.flightRegion) : super(repaint: scene);
  int get flying => scene.flying;
  double get flightMillis => scene.elapsed;
  double get revealMillis => scene.reveal;

  RenderBox? _box(GlobalKey key) {
    final object = key.currentContext?.findRenderObject();
    return object is RenderBox && object.attached && object.hasSize ? object : null;
  }

  Rect _localBounds(RenderBox box, RenderBox overlay) => Rect.fromPoints(
      overlay.globalToLocal(box.localToGlobal(Offset.zero)),
      overlay.globalToLocal(box.localToGlobal(box.size.bottomRight(Offset.zero))));

  Rect? paintBounds(Size size) {
    final viewport = Offset.zero & size;
    final region = flightRegion;
    if (region == null) return viewport;
    final pane = _box(region), overlay = _box(flightCanvas);
    if (pane == null || overlay == null) return null;
    final bounds = _localBounds(pane, overlay);
    return bounds.isFinite ? viewport.intersect(bounds) : null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final box = _box(anchor), overlay = _box(flightCanvas);
    final clip = paintBounds(size);
    if (box == null || overlay == null || clip == null || clip.isEmpty) return;
    final frame = _localBounds(box, overlay);
    if (!frame.isFinite || frame.isEmpty) return;
    // Auto's route overlay can cross the frame, but cannot paint over the
    // controls. Use the laid-out pane so drag, rotation and insets stay exact.
    canvas.save();
    canvas.clipRect(clip, doAntiAlias: false);
    final unit = frame.shortestSide / 10;
    final ms = scene.reveal;
    if (ms < 0) {
      var shown = 0;
      for (var i = scene.landed; i < scene.target; i++) {
        final start = scene.starts[i];
        if (scene.elapsed < start || shown >= (scene.lightweight ? 4 : 6)) break;
        if (!scene.carriers[i]) continue;
        shown++;
        final t = (scene.elapsed - start) / _MosaicScene.approach;
        final destination = MosaicPlan.tile(frame, MosaicPlan.cells[i]).center;
        fly(canvas, size, destination, unit, i, t, false);
      }
    } else {
      // Departures start inside the frame. Only the portion beyond its
      // silhouette is visible, including partially occluded wing tips.
      canvas.save();
      canvas.clipRect(frame.inflate(3), clipOp: ui.ClipOp.difference);
      for (var i = 0; i < (scene.lightweight ? 4 : 7); i++) {
        final t = (ms - 280 - i * 25) / 500;
        if (t >= 0 && t < 1) {
          fly(canvas, size, frame.center, unit, i * 5, t, true);
        }
      }
      canvas.restore();
    }
    final power = ms < 0
        ? 0.0
        : Curves.easeOut.transform((ms / 220).clamp(0.0, 1.0).toDouble()) *
            (1 -
                Curves.easeInOut.transform(
                    ((ms - 420) / 630).clamp(0.0, 1.0).toDouble()));
    final rim =
        RRect.fromRectAndRadius(frame.inflate(3), const Radius.circular(5));
    final pen = Paint()..style = PaintingStyle.stroke;
    if (power > 0 && !highContrast) {
      for (final width in const [18.0, 10.0, 4.0]) {
        canvas.drawRRect(
            rim,
            pen
              ..strokeWidth = width
              ..color = const Color(0xffd4dfff)
                  .withAlpha((power * 210 / width).round()));
      }
    }
    canvas.drawRRect(
        rim,
        pen
          ..strokeWidth = 1.6 + power
          ..color = Color.lerp(
                  const Color(0xff9bb3d6), const Color(0xfff2faff), power)!
              .withAlpha((255 * (ms < 0 ? .60 : math.max(power, .60 * (1 - ms / 420))))
                  .round()));
    canvas.restore();
  }

  void fly(Canvas canvas, Size size, Offset target, double unit, int i,
      double t, bool leaving) {
    final plan = StartupMosaicTimeline.planAt(
        i % (StartupMosaicTimeline.pixelCount - 1) + 1);
    final angle = plan.angle + (leaving ? math.pi : 0);
    final dir = Offset.fromDirection(angle);
    final normal = Offset(-dir.dy, dir.dx);
    final dx = dir.dx > 0 ? size.width - target.dx : target.dx;
    final dy = dir.dy > 0 ? size.height - target.dy : target.dy;
    final distance = math.min(dx / dir.dx.abs(), dy / dir.dy.abs()) + unit * 2;
    final outside = target + dir * distance;
    final a = target + (dir * .27 + normal * plan.bendA) * distance;
    final b = target + (dir * .72 + normal * plan.bendB) * distance;
    // Arrivals decelerate to a gentle stop at the tile; departures still
    // accelerate out of the frame after a successful reveal.
    final u = leaving ? t * (.6 + .4 * t) : (1 - t) * (1 - t);
    final tangent = _CrystalFlight._tangent(target, a, b, outside, u);
    final point = _CrystalFlight._curve(target, a, b, outside, u) +
        normal *
            (unit * .22 * math.sin(3 * math.pi * t) * math.sin(math.pi * t));
    final fold = StartupMosaicTimeline.wingFoldAt(scene.elapsed, plan.hz,
        phase: plan.phase, amplitude: plan.amplitude);
    final width = unit *
        math.max(1.25, plan.size * 1.65) *
        (leaving ? 1.0 : 1 - math.pow(t, 5).toDouble());
    _CrystalFlight._butterfly(canvas, point, width,
        tangent.direction + (leaving ? math.pi / 2 : -math.pi / 2), fold,
        bias: .1 * math.sin(plan.phase + scene.elapsed * .02));
  }

  @override
  bool shouldRepaint(MosaicFlightPainter old) =>
      flightRegion != null || old.flightRegion != flightRegion ||
      old.scene != scene || old.anchor != anchor || old.flightCanvas != flightCanvas;
}

