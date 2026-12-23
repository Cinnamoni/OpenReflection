part of 'main.dart';

/// Decorative only. Neither progress reports nor changes in the work stage
/// drive this clock. The separate progress bar still shows confirmed work.
class NeonFrame extends StatefulWidget {
  final bool active, complete, animate, lightweight, waitingForTap, showTrail;
  final VoidCallback onFinish;
  const NeonFrame({super.key, this.active = true, required this.complete,
      required this.animate, required this.lightweight, required this.onFinish,
      this.waitingForTap = false, this.showTrail = true});

  @override
  State<NeonFrame> createState() => _NeonFrameState();
}

class _NeonFrameState extends State<NeonFrame> with SingleTickerProviderStateMixin {
  final clock = ValueNotifier<Duration>(Duration.zero);
  final geometry = _NeonGeometry();
  late final Ticker ticker = createTicker(tick);
  Duration last = Duration.zero;
  Duration? accepted;
  bool notified = false;

  @override
  void initState() {
    super.initState();
    sync();
  }

  @override
  void didUpdateWidget(NeonFrame old) {
    super.didUpdateWidget(old);
    sync();
  }

  void sync() {
    if (!widget.active) {
      ticker.stop();
      accepted = null;
      notified = false;
      clock.value = Duration.zero;
      return;
    }
    if (widget.complete) accepted ??= clock.value;
    if (!widget.animate || notified) {
      ticker.stop();
      if (widget.complete) finish();
    } else if (!ticker.isActive) {
      last = Duration.zero;
      ticker.start();
    }
  }

  void tick(Duration now) {
    clock.value += _visualStep(now - last);
    last = now;
    if (accepted != null && clock.value - accepted! >= NeonFramePainter.duration) {
      ticker.stop();
      finish();
    }
  }

  void finish() {
    if (notified) return;
    notified = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.active && widget.complete) widget.onFinish();
    });
  }

  @override
  void dispose() {
    ticker.dispose();
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();
    // Reserve space for light outside the frame without changing its layout.
    const spill = NeonFramePainter.spill;
    return Positioned.fill(left: -spill, right: -spill, top: -spill, bottom: -spill,
        child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(
            willChange: widget.animate,
            painter: NeonFramePainter._(clock, geometry, accepted,
                widget.animate, widget.lightweight, highContrast,
                widget.waitingForTap, widget.showTrail)))));
  }
}

class _NeonGeometry {
  Size? size;
  late Path path;
  late ui.PathMetric metric;
  late ui.Shader glow;

  void prepare(Size next) {
    if (size == next) return;
    size = next;
    final rect = (Offset.zero & next).deflate(NeonFramePainter.spill);
    path = Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)));
    metric = path.computeMetrics().first;
    glow = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xffeff9ff), Color(0xffbdefff), Color(0xff99b9ed),
        Color(0xffedf1ff)],
    ).createShader(rect);
  }

  Offset at(double turn) => metric.getTangentForOffset(
      (turn % 1.0) * metric.length)!.position;
}

class NeonFramePainter extends CustomPainter {
  static const spill = 18.0;
  static const duration = Duration(milliseconds: 1050);
  static const _lapMicros = 3200000;
  final ValueNotifier<Duration> _clock;
  final _NeonGeometry _geometry;
  final Duration? _accepted;
  final bool _animate, _lightweight, _contrast;
  final bool waitingForTap, showsTrail;
  NeonFramePainter._(this._clock, this._geometry, this._accepted,
      this._animate, this._lightweight, this._contrast,
      this.waitingForTap, this.showsTrail) : super(repaint: _clock);

  double get phase => (_clock.value.inMicroseconds % _lapMicros) / _lapMicros;
  double get _ms => _accepted == null ? 0 :
      (_clock.value - _accepted!).inMicroseconds / 1000;
  double get glow => Curves.easeOut.transform((_ms / 220).clamp(0.0, 1.0).toDouble()) *
      (1 - Curves.easeInOut.transform(((_ms - 350) / 700).clamp(0.0, 1.0).toDouble()));

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide <= 2 * spill + 2) return;
    _geometry.prepare(size);
    final pen = Paint()..style = PaintingStyle.stroke;
    final center = size.center(Offset.zero);
    void stroke(ui.Shader shader, double width, double strength) {
      if (strength <= 0) return;
      canvas.drawPath(_geometry.path, pen..shader = shader..strokeWidth = width
          ..color = Colors.white.withAlpha((255 * strength).round()));
    }
    void light(ui.Shader shader, double strength) {
      if (!_contrast) {
        if (!_lightweight) stroke(shader, 18, .085 * strength);
        stroke(shader, 10, .17 * strength);
        stroke(shader, 5, .36 * strength);
      }
      stroke(shader, _contrast ? 3 : 1.7, strength);
    }

    if (!_animate) {
      stroke(_geometry.glow, 1.5, .85);
      return;
    }
    if (_accepted == null) {
      stroke(_geometry.glow, 1, .38);
      if (waitingForTap) {
        // Match the corner shown by the NFC guide; this is a cue, not
        // a measurement of the physical antenna's location.
        final corner = Offset(size.width - spill - 8, spill + 8);
        final wave = (_clock.value.inMicroseconds % 1750000) / 1750000;
        final breathe = .5 - .5 * math.cos(wave * 2 * math.pi);
        if (!_contrast) {
          canvas.drawCircle(corner, 6 + 3 * breathe, Paint()
              ..color = const Color(0xffbdefff).withOpacity(.12 + .13 * breathe));
        }
        canvas.drawCircle(corner, 2 + breathe, Paint()
            ..color = const Color(0xffeffaff).withOpacity(.72 + .28 * breathe));
        return;
      }
    }
    final blend = glow;
    final trail = 1 - Curves.easeInOut.transform((_ms / 180).clamp(0.0, 1.0).toDouble());
    if (showsTrail && trail > 0) {
      // Travel by arc length, not polar angle. Both ends move at constant
      // speed through the rounded corners and across the path seam.
      final tip = _geometry.at(phase);
      final start = (_geometry.at(phase - .21) - center).direction;
      final span = ((tip - center).direction - start) % (math.pi * 2);
      final end = span / (math.pi * 2);
      final shader = SweepGradient(
        colors: const [Color(0x0091ceff), Color(0x3391ceff), Color(0x669fcaff),
            Color(0xff99d9f8), Color(0xffbdefff), Color(0xfff3fcff),
            Color(0x00bdefff), Color(0x0091ceff)],
        stops: [0, end * .23, end * .46, end * .72, end * .94, end,
            end + .004, 1],
        transform: GradientRotation(start),
      ).createShader(Offset.zero & size);
      light(shader, trail);
      if (!_contrast && !_lightweight) {
        canvas.drawCircle(tip, 16, Paint()
          ..shader = ui.Gradient.radial(tip, 16, [
            Color.fromARGB((180 * trail).round(), 97, 239, 255),
            const Color(0x0047daff)]));
      }
      canvas.drawCircle(tip, 2.2, Paint()..color = Colors.white.withAlpha((trail * 255).round()));
    }
    if (blend > 0) light(_geometry.glow, blend);
  }

  @override
  bool shouldRepaint(NeonFramePainter old) =>
      _clock != old._clock || _accepted != old._accepted ||
      _animate != old._animate || _lightweight != old._lightweight ||
      _contrast != old._contrast || waitingForTap != old.waitingForTap ||
      showsTrail != old.showsTrail;
}
