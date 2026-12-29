part of 'main.dart';

/// One landing packet per displayed percent. Native completion alone
/// unlocks packet 100; each packet contains 100 fine crystals.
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
  static double flip(int cell, double ms) =>
      _flipAfter((cell % 10 + cell ~/ 10) * 18.0, ms);

  static double _flipAfter(double delay, double ms) {
    final t = ((ms - delay) / 310).clamp(0.0, 1.0).toDouble();
    final remaining = 1 - t;
    return 1 - remaining * remaining * remaining;
  }
  static const flipEnd = 634.0;
  static const end = 1050.0;
}

/// Each landing packet is a group of 100 consecutive microcrystals in the
/// centre-out order. Retain the proven percent cadence and visible comets,
/// while the finer radius makes the bloom round instead of blocky.
abstract final class CrystalGrid {
  static const side = 100;
  static const perPacket = 100;
  static const total = side * side;
  static int _radius(int cell) {
    final x = 2 * (cell % side) - side + 1;
    final y = 2 * (cell ~/ side) - side + 1;
    return x * x + y * y;
  }
  static final cells = List<int>.unmodifiable(List.generate(total, (i) => i)
    ..sort((a, b) {
      final ring = _radius(a).compareTo(_radius(b));
      if (ring != 0) return ring;
      double angle(int i) => math.atan2(i ~/ side - 49.5, i % side - 49.5);
      return angle(a).compareTo(angle(b));
    }));
  static int destination(int packet) =>
      cells[packet * perPacket + (MosaicPlan.cells[packet] * 37) % perPacket];
  static int count(int landed) => landed * perPacket;
  static int diagonal(int cell) => cell % side + cell ~/ side;
  static double diagonalFlip(int diagonal, double ms) =>
      MosaicPlan._flipAfter(diagonal * (324 / (2 * (side - 1))), ms);
  static double flip(int cell, double ms) => diagonalFlip(diagonal(cell), ms);
  static Rect tile(Rect frame, int cell) {
    final x = cell % side, y = cell ~/ side;
    return Rect.fromLTRB(frame.left + frame.width * x / side,
        frame.top + frame.height * y / side,
        frame.left + frame.width * (x + 1) / side,
        frame.top + frame.height * (y + 1) / side);
  }
}

/// Reduced motion keeps the outline and the confirmed progress bar, without
/// masking the image. Accessible navigation alone does not request this mode.
bool _operationArtworkEnabled(BuildContext context) =>
    _effectiveMotion(context)!=AnimationLevel.off &&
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
    scene.renderer?.dispose();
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
  _CrystalGridRenderer? renderer;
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

  /// The public packet counter remains percent-based; this is the actual
  /// number of fine crystals confirmed on screen.
  int get crystals => CrystalGrid.count(scene.landed);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || scene.reveal >= MosaicPlan.flipEnd) return;
    if (crystals == 0) {
      canvas.drawRect(Offset.zero & size, Paint()..color = paper);
      return;
    }
    (scene.renderer ??= _CrystalGridRenderer()).paint(canvas, size,
        crystals, scene.reveal, scene.lightweight, highContrast);
  }

  @override
  bool shouldRepaint(MosaicTilePainter old) => old.scene != scene;
}

/// Three tiny reusable sprite faces. A dense mosaic is submitted as a single
/// atlas batch, not 10,000 individual
/// rounded rectangles, paths and gradient shaders every animation frame.
class _CrystalGridRenderer {
  static const sprite = 16.0;
  static const _diagonals = CrystalGrid.side * 2 - 1;
  final transforms = Float32List(CrystalGrid.total * 4);
  final colours = Int32List(CrystalGrid.total);
  static final _settledTransforms = Float32List.fromList([
    for (final cell in CrystalGrid.cells) ...[
      1.0, 0.0, (cell % CrystalGrid.side) * sprite,
      (cell ~/ CrystalGrid.side) * sprite,
    ],
  ]);
  final flips = Float64List(_diagonals);
  final alphas = Int32List(_diagonals);
  static final sources = List.generate(3, (style) {
    final rects = Float32List(CrystalGrid.total * 4);
    for (var i = 0; i < rects.length; i += 4) {
      rects[i] = style * sprite;
      rects[i + 1] = 0;
      rects[i + 2] = (style + 1) * sprite;
      rects[i + 3] = sprite;
    }
    return rects;
  });
  static final _tints = Int32List.fromList([
    for (final cell in CrystalGrid.cells) _ink(cell),
  ]);
  static final _settledColours = Int32List.fromList([
    for (final tint in _tints) 0xff000000 | tint,
  ]);
  static int _ink(int cell) {
    final x = cell % CrystalGrid.side, y = cell ~/ CrystalGrid.side;
    // Interpolate the familiar opal colours instead of drawing 100 visible
    // blocks of a single hue through the finer mosaic.
    final fx = ((x + .5) / 10 - .5).clamp(0.0, 9.0).toDouble();
    final fy = ((y + .5) / 10 - .5).clamp(0.0, 9.0).toDouble();
    final ix = fx.floor(), iy = fy.floor();
    final nx = math.min(ix + 1, 9), ny = math.min(iy + 1, 9);
    final inks = MosaicTilePainter.inks;
    final base = Color.lerp(
        Color.lerp(inks[iy * 10 + ix], inks[iy * 10 + nx], fx - ix),
        Color.lerp(inks[ny * 10 + ix], inks[ny * 10 + nx], fx - ix),
        fy - iy)!;
    // Subpixel facets get slight deterministic colour variation without
    // introducing a noisy random flicker between frames.
    final hash = (x * 37 + y * 53 + (x ^ y) * 11) % 19;
    return Color.lerp(base, hash < 8 ? const Color(0xff7789b6)
        : MosaicTilePainter.glint, .08 + (hash % 8) * .025)!.value & 0x00ffffff;
  }

  final ui.Image image = _buildAtlas();
  final pen = Paint()..filterQuality = FilterQuality.low;

  static ui.Image _buildAtlas() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (var style = 0; style < 3; style++) {
      canvas.save();
      canvas.translate(style * sprite, 0);
      final face = const Rect.fromLTWH(.6, .6, 14.8, 14.8);
      final round = RRect.fromRectAndRadius(face, const Radius.circular(.9));
      final fill = Paint()..color = const Color(0xcbe9f0ff);
      if (style == 0) {
        fill.shader = ui.Gradient.linear(face.topLeft, face.bottomRight,
            const [Color(0xe8ffffff), Color(0xb4bac7e0)]);
      }
      canvas.drawRRect(round, fill);
      canvas.drawRRect(round.deflate(.45), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = style == 2 ? 1.4 : .75
        ..color = style == 2 ? const Color(0xfaffffff) : const Color(0xd0ffffff));
      if (style == 0) {
        final facet = Path()..moveTo(2, 2)..lineTo(13.5, 2)
          ..lineTo(2, 10)..close();
        canvas.drawPath(facet, Paint()..color = const Color(0x46ffffff));
      }
      canvas.restore();
    }
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync((3 * sprite).toInt(), sprite.toInt());
    } finally {
      picture.dispose();
    }
  }

  void dispose() => image.dispose();

  void paint(Canvas canvas, Size size, int count, double reveal,
      bool lightweight, bool contrast) {
    if (reveal < 0) {
      canvas.drawRect(Offset.zero & size, Paint()..color = MosaicTilePainter.paper);
    } else {
      for (var d = 0; d < _diagonals; d++) {
        final t = CrystalGrid.diagonalFlip(d, reveal);
        flips[d] = t;
        alphas[d] = (255 * (1 - t)).round();
      }
      // The translucent undercoat follows the same diagonal easing as the
      // crystals, in one soft mask instead of another 10,000 atlas entries.
      canvas.save();
      canvas.scale(size.width, size.height);
      final stops = List<double>.generate(17, (i) => i / 16);
      final paper = MosaicTilePainter.paper;
      final mask = ui.Gradient.linear(Offset.zero, const Offset(1, 1), [
        for (final stop in stops)
          paper.withAlpha((paper.alpha * (1 - CrystalGrid.diagonalFlip(
              (stop * (_diagonals - 1)).round(), reveal))).round()),
      ], stops);
      canvas.drawRect(const Rect.fromLTWH(0, 0, 1, 1), Paint()..shader = mask);
      canvas.restore();
    }
    var visible = count;
    if (reveal >= 0) {
      visible = 0;
      for (var i = 0; i < count; i++) {
        final cell = CrystalGrid.cells[i];
        final d = CrystalGrid.diagonal(cell);
        final alpha = alphas[d];
        if (alpha == 0) continue;
        final scale = 1 - .40 * flips[d];
        final inset = (1 - scale) * sprite / 2;
        final j = visible * 4, original = i * 4;
        transforms[j] = scale;
        transforms[j + 1] = 0;
        transforms[j + 2] = _settledTransforms[original + 2] + inset;
        transforms[j + 3] = _settledTransforms[original + 3] + inset;
        colours[visible] = (alpha << 24) | _tints[i];
        visible++;
      }
    }
    if (visible == 0) return;
    final n = visible * 4;
    canvas.save();
    canvas.scale(size.width / (CrystalGrid.side * sprite),
        size.height / (CrystalGrid.side * sprite));
    // The same source atlas and bounded reusable buffers are used for every
    // frame. The overlay comets remain a handful of large visible sparks.
    canvas.drawRawAtlas(image,
        Float32List.sublistView(reveal < 0 ? _settledTransforms : transforms, 0, n),
        Float32List.sublistView(sources[contrast ? 2 : lightweight ? 1 : 0], 0, n),
        Int32List.sublistView(reveal < 0 ? _settledColours : colours, 0, visible),
        BlendMode.modulate, null, pen);
    canvas.restore();
  }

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
        final destination = CrystalGrid.tile(frame, CrystalGrid.destination(i)).center;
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

