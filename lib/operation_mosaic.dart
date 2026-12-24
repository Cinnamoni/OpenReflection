part of 'main.dart';

/// One cell per displayed percent. Native completion alone unlocks cell 100.
abstract final class MosaicPlan {
  // A crystal grows from the centre outwards. A deterministic angular
  // tie-break avoids a mechanical row-by-row fill within each ring.
  static final cells = List<int>.unmodifiable(List.generate(100, (i) => i)
    ..sort((a, b) {
      double radius(int i) => math.pow(i % 10 - 4.5, 2).toDouble() +
          math.pow(i ~/ 10 - 4.5, 2).toDouble();
      final ring = radius(a).compareTo(radius(b));
      if (ring != 0) return ring;
      double angle(int i) => math.atan2(i ~/ 10 - 4.5, i % 10 - 4.5);
      return angle(a).compareTo(angle(b));
    }));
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

  // A diagonal crystal reveal, overlapping neighbouring facets.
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
      // visible approach, and later batches never jump a spark ahead.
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
  static const paper = Color(0x86182030);
  static const glint = Color(0xfff4f5ff);
  // Opal colours echo the startup crystals but use a softer glass finish.
  static final inks = List<Color>.generate(100, (cell) {
    final x = ((cell % 10 + .5) * .8).floor();
    return Color.lerp(_CrystalFlight._tileColours[(cell ~/ 10) * 8 + x],
        const Color(0xffd8e6f9), .46)!;
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || scene.reveal >= MosaicPlan.flipEnd) return;
    final frame = Offset.zero & size;
    final pen = Paint();
    if (scene.reveal < 0) canvas.drawRect(frame, pen..color = paper);
    for (var i = 0; i < scene.landed; i++) {
      final cell = MosaicPlan.cells[i];
      final rect = MosaicPlan.tile(frame, cell);
      final t = MosaicPlan.flip(cell, scene.reveal);
      if (t == 1) continue;
      final opacity = 1 - t;
      if (scene.reveal >= 0) {
        canvas.drawRect(rect, pen..color = paper.withAlpha(
            (paper.alpha * opacity).round()));
      }
      final inset = math.min(1.2, rect.shortestSide * .06);
      final base = rect.deflate(inset);
      // Each facet recedes like a little glass shutter, exposing the actual
      // final image beneath it; no additional image sampling or readback.
      final face = Rect.fromCenter(center: base.center,
          width: base.width * (1 - .48 * t),
          height: base.height * (1 - .25 * t));
      final round = RRect.fromRectAndRadius(face,
          Radius.circular(math.min(3, face.shortestSide * .16)));
      final ink = inks[cell];
      final top = Color.lerp(ink, glint, .28)!;
      final bottom = Color.lerp(ink, const Color(0xff465376), .25)!;
      final solid = ink.withAlpha((190 * opacity).round());
      final fill = Paint()..color = solid;
      if (!scene.lightweight && !highContrast) {
        fill.shader = ui.Gradient.linear(face.topLeft, face.bottomRight,
            [top.withAlpha((205 * opacity).round()),
             bottom.withAlpha((170 * opacity).round())]);
      }
      canvas.drawRRect(round, fill);
      final rimAlpha = ((highContrast ? 230 : 125) * opacity).round();
      canvas.drawRRect(round.deflate(.45), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = highContrast ? 1.1 : .75
        ..color = glint.withAlpha(rimAlpha));
      if (!scene.lightweight && !highContrast) {
        // A single diagonal facet gives the material a tangible bevel.
        final flash = .14 + .20 * math.sin(math.pi * t);
        final bevel = Path()
          ..moveTo(face.left + face.width * .18, face.top + face.height * .12)
          ..lineTo(face.right - face.width * .10, face.top + face.height * .12)
          ..lineTo(face.left + face.width * .18, face.top + face.height * .63)
          ..close();
        canvas.drawPath(bevel, pen..color = glint.withAlpha(
            (255 * flash * opacity).round()));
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
      // Departing sparks scatter from behind the completed artwork.
      // Only the portion beyond the silhouette is visible.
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

  static const sparkColours = [
    Color(0xffc3b4ff), Color(0xff94e4f4), Color(0xffffd6ab),
    Color(0xffbcdbff), Color(0xffffc4ec),
  ];

  void fly(Canvas canvas, Size size, Offset target, double unit, int i,
      double t, bool leaving) {
    // Tiny orbiting comets use a golden-angle spread rather than the
    // startup butterflies' flight path. Each eases into a confirmed tile,
    // leaving a short, fading trail of refracted light.
    final angle = i * 2.3999632297 + (leaving ? math.pi : .25);
    final dir = Offset.fromDirection(angle);
    final dx = dir.dx > 0 ? size.width - target.dx : target.dx;
    final dy = dir.dy > 0 ? size.height - target.dy : target.dy;
    final edge = math.min(dx / math.max(.001, dir.dx.abs()),
        dy / math.max(.001, dir.dy.abs()));
    final distance = leaving ? edge + unit * 2 :
        math.min(edge + unit, unit * (4.6 + (i % 3) * .8));
    final turn = i.isEven ? 1.0 : -1.0;
    Offset pointAt(double time) {
      final u = time.clamp(0.0, 1.0).toDouble();
      final radial = leaving ? u * u : (1 - u) * (1 - u);
      final arc = turn * (leaving ? .25 * u : .95 * (1 - u)) *
          math.sin(math.pi * u);
      return target + Offset.fromDirection(angle + arc, distance * radial);
    }

    final point = pointAt(t);
    final tailCount = scene.lightweight ? 3 : 5;
    final hue = sparkColours[(i * 3 + i ~/ 5) % sparkColours.length];
    final fade = (leaving ? 1 - t : 1 - math.pow(t, 7)).clamp(0.0, 1.0).toDouble();
    final radius = unit * (.24 + .06 * math.sin(scene.elapsed * .018 + i));
    final pen = Paint();
    for (var j = tailCount; j >= 1; j--) {
      final age = j * .065;
      if (t < age) continue;
      final strength = (1 - j / (tailCount + 1)) * fade;
      canvas.drawCircle(pointAt(t - age), radius * (.40 + strength * .45),
          pen..color = hue.withAlpha((150 * strength).round()));
    }
    if (!scene.lightweight && !highContrast) {
      canvas.drawCircle(point, radius * 2.4,
          pen..color = hue.withAlpha((31 * fade).round()));
      canvas.drawCircle(point, radius * 1.50,
          pen..color = hue.withAlpha((69 * fade).round()));
    }
    // A crisp four-point crystal with small twinkle, not a butterfly.
    canvas.save();
    canvas.translate(point.dx, point.dy);
    canvas.rotate(angle + math.pi * t);
    final star = Path()
      ..moveTo(0, -radius * 1.65)
      ..lineTo(radius * .34, -radius * .38)
      ..lineTo(radius * 1.28, 0)
      ..lineTo(radius * .34, radius * .38)
      ..lineTo(0, radius * 1.65)
      ..lineTo(-radius * .34, radius * .38)
      ..lineTo(-radius * 1.28, 0)
      ..lineTo(-radius * .34, -radius * .38)
      ..close();
    canvas.drawPath(star, pen..color = hue.withAlpha((235 * fade).round()));
    canvas.drawCircle(Offset.zero, radius * .36,
        pen..color = Colors.white.withAlpha((255 * fade).round()));
    canvas.restore();
  }

  @override
  bool shouldRepaint(MosaicFlightPainter old) =>
      flightRegion != null || old.flightRegion != flightRegion ||
      old.scene != scene || old.anchor != anchor || old.flightCanvas != flightCanvas;
}

