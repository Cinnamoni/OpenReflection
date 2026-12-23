part of 'main.dart';

/// Decorative only. Neither progress reports nor changes in the work stage
/// drive this clock. The separate progress bar still shows confirmed work.
class NeonFrame extends StatefulWidget {
  final bool active, complete, animate, lightweight;
  final VoidCallback onFinish;
  const NeonFrame({super.key, this.active = true, required this.complete,
      required this.animate, required this.lightweight, required this.onFinish});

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
                widget.animate, widget.lightweight, highContrast)))));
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
      colors: [Color(0xff6ffaff), Color(0xff638cff), Color(0xffbd80ff),
        Color(0xffff87cf), Color(0xff83eaff)],
    ).createShader(rect);
  }

  Offset at(double turn) => metric.getTangentForOffset(
      (turn % 1.0) * metric.length)!.position;
}

class NeonFramePainter extends CustomPainter {
  static const spill = 18.0;
  static const duration = Duration(milliseconds: 1800);
  static const _lapMicros = 3200000;
  final ValueNotifier<Duration> _clock;
  final _NeonGeometry _geometry;
  final Duration? _accepted;
  final bool _animate, _lightweight, _contrast;
  NeonFramePainter._(this._clock, this._geometry, this._accepted,
      this._animate, this._lightweight, this._contrast) : super(repaint: _clock);

  double get phase => (_clock.value.inMicroseconds % _lapMicros) / _lapMicros;
  double get _ms => _accepted == null ? 0 :
      (_clock.value - _accepted!).inMicroseconds / 1000;
  double get glow => Curves.easeOut.transform((_ms / 300).clamp(0.0, 1.0).toDouble()) *
      (1 - Curves.easeInOut.transform(((_ms - 720) / 1080).clamp(0.0, 1.0).toDouble()));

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
      stroke(shader, _contrast ? 4 : 2.8, strength);
    }

    if (!_animate) {
      stroke(_geometry.glow, 2.5, 1);
      return;
    }
    final blend = glow;
    final trail = 1 - Curves.easeInOut.transform((_ms / 350).clamp(0.0, 1.0).toDouble());
    if (trail > 0) {
      // Travel by arc length, not polar angle. Both ends move at constant
      // speed through the rounded corners and across the path seam.
      final tip = _geometry.at(phase);
      final start = (_geometry.at(phase - .34) - center).direction;
      final span = ((tip - center).direction - start) % (math.pi * 2);
      final end = span / (math.pi * 2);
      final shader = SweepGradient(
        colors: const [Color(0x00ff66c4), Color(0xaaff66c4), Color(0xffac68ff),
            Color(0xff477cff), Color(0xff44edff), Color(0xffefffff),
            Color(0x0044edff), Color(0x00ff66c4)],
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
      _contrast != old._contrast;
}
