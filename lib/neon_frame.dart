part of 'main.dart';

/// Both operations share the same perimeter motion and completion timing.
/// Auto uses a subtle violet accent to distinguish analysis from delivery.
enum NeonFrameStyle { transfer, analysis }

/// Decorative only. Neither progress reports nor changes in the work stage
/// drive this clock. The separate progress bar still shows confirmed work.
class NeonFrame extends StatefulWidget {
  final bool active, complete, animate, lightweight, waitingForTap, showTrail;
  final VoidCallback onFinish;
  final NeonFrameStyle style;
  const NeonFrame({super.key, this.active = true, required this.complete,
      required this.animate, required this.lightweight, required this.onFinish,
      this.waitingForTap = false, this.showTrail = true,
      this.style = NeonFrameStyle.transfer});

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
  bool completionRim = false, completionTrail = false, completionTap = false;

  @override
  void initState() {
    super.initState();
    sync();
  }

  @override
  void didUpdateWidget(NeonFrame old) {
    super.didUpdateWidget(old);
    sync(old);
  }

  void sync([NeonFrame? previous]) {
    if (!widget.active) {
      ticker.stop();
      accepted = null;
      notified = false;
      completionRim = completionTrail = completionTap = false;
      clock.value = Duration.zero;
      return;
    }
    if (widget.complete && accepted == null) {
      accepted = clock.value;
      // Carry exactly the light that was visible into the completion glow.
      // Transfer switches off its moving trail in the accepted state.
      completionRim = previous?.active == true && previous?.complete == false &&
          previous?.animate == true;
      completionTap = completionRim && previous!.waitingForTap;
      completionTrail = completionRim && previous!.showTrail && !completionTap;
    }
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
                accepted == null ? widget.waitingForTap : completionTap,
                accepted == null ? widget.showTrail : completionTrail,
                completionRim, widget.style)))));
  }
}

class _NeonGeometry {
  Size? size;
  NeonFrameStyle? style;
  late Path path;
  late ui.PathMetric metric;
  late ui.Shader glow;

  void prepare(Size next, NeonFrameStyle nextStyle) {
    if (size == next && style == nextStyle) return;
    size = next;
    style = nextStyle;
    final rect = (Offset.zero & next).deflate(NeonFramePainter.spill);
    path = Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(NeonFramePainter.cornerRadius)));
    metric = path.computeMetrics().first;
    glow = LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: nextStyle == NeonFrameStyle.analysis
          ? const [Color(0xfff4f0ff), Color(0xffd6c9ff), Color(0xffadc4ff),
              Color(0xffeef5ff)]
          : const [Color(0xffeff9ff), Color(0xffbdefff), Color(0xff99b9ed),
              Color(0xffedf1ff)],
    ).createShader(rect);
  }

  Offset at(double turn) => metric.getTangentForOffset(
      (turn % 1.0) * metric.length)!.position;
}

class NeonFramePainter extends CustomPainter {
  static const spill = 18.0;
  // The on-screen artwork and the perimeter light share this geometry.
  static const cornerRadius = 12.0;
  static const duration = Duration(milliseconds: 1050);
  static const _lapMicros = 3200000;
  final ValueNotifier<Duration> _clock;
  final _NeonGeometry _geometry;
  final Duration? _accepted;
  final bool _animate, _lightweight, _contrast, _completionRim;
  final bool waitingForTap, showsTrail;
  final NeonFrameStyle style;
  final _rimPaint=Paint()..style=PaintingStyle.stroke;
  NeonFramePainter._(this._clock, this._geometry, this._accepted,
      this._animate, this._lightweight, this._contrast,
      this.waitingForTap, this.showsTrail, this._completionRim, this.style) : super(repaint: _clock);

  double get phase => (_clock.value.inMicroseconds % _lapMicros) / _lapMicros;
  double get _ms => _accepted == null ? 0 :
      (_clock.value - _accepted!).inMicroseconds / 1000;
  double get _rise => Curves.easeOut.transform((_ms / 220).clamp(0.0, 1.0).toDouble());
  double get glow => _rise *
      (1 - Curves.easeInOut.transform(((_ms - 350) / 700).clamp(0.0, 1.0).toDouble()));

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide <= 2 * spill + 2) return;
    _geometry.prepare(size, style);
    final pen = _rimPaint;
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
    // Crossfade the live rim into the rising glow rather than dropping
    // its light for one frame at the moment of acceptance.
    stroke(_geometry.glow, 1, _accepted == null ? .38 :
        _completionRim ? .38 * (1 - _rise) : 0);
    final blend = glow;
    final trail = 1 - Curves.easeInOut.transform((_ms / 180).clamp(0.0, 1.0).toDouble());
    if (waitingForTap) {
      // Match the corner shown by the NFC guide; this is a cue, not
      // a measurement of the physical antenna's location.
      final corner = Offset(size.width - spill - 8, spill + 8);
      final wave = (_clock.value.inMicroseconds % 1750000) / 1750000;
      final breathe = .5 - .5 * math.cos(wave * 2 * math.pi);
      if (trail > 0) {
        if (!_contrast) {
          canvas.drawCircle(corner, 6 + 3 * breathe, Paint()
              ..color = const Color(0xffbdefff).withOpacity((.12 + .13 * breathe) * trail));
        }
        canvas.drawCircle(corner, 2 + breathe, Paint()
            ..color = const Color(0xffeffaff).withOpacity((.72 + .28 * breathe) * trail));
      }
      if (_accepted == null) return;
    }
    if (showsTrail && trail > 0) {
      // Travel by arc length, not polar angle. Both ends move at constant
      // speed through the rounded corners and across the path seam.
      final tip = _geometry.at(phase);
      final start = (_geometry.at(phase - .21) - center).direction;
      final span = ((tip - center).direction - start) % (math.pi * 2);
      final end = span / (math.pi * 2);
      final shader = SweepGradient(
        colors: style == NeonFrameStyle.analysis
            ? const [Color(0x00a6a2ff), Color(0x33a6a2ff), Color(0x66b3a9ff),
                Color(0xffc2b1fa), Color(0xffd6c9ff), Color(0xfff4f7ff),
                Color(0x00d6c9ff), Color(0x00a6a2ff)]
            : const [Color(0x0091ceff), Color(0x3391ceff), Color(0x669fcaff),
                Color(0xff99d9f8), Color(0xffbdefff), Color(0xfff3fcff),
                Color(0x00bdefff), Color(0x0091ceff)],
        stops: [0, end * .23, end * .46, end * .72, end * .94, end,
            end + .004, 1],
        transform: GradientRotation(start),
      ).createShader(Offset.zero & size);
      light(shader, trail);
      if (!_contrast && !_lightweight) {
        if(style==NeonFrameStyle.transfer){
          canvas.save();
          canvas.clipRect((Offset.zero & size).deflate(spill),clipOp:ui.ClipOp.difference);
          final radius=math.min(82.0,size.shortestSide*.28);
          if(radius>0)canvas.drawCircle(tip,radius,Paint()
            ..shader=ui.Gradient.radial(tip,radius,[
              Color.fromARGB((46*trail).round(),120,207,255),const Color(0x0047daff)]));
          canvas.restore();
        }
        canvas.drawCircle(tip, 16, Paint()
          ..shader = ui.Gradient.radial(tip, 16, [
            style == NeonFrameStyle.analysis
                ? Color.fromARGB((180 * trail).round(), 173, 154, 255)
                : Color.fromARGB((180 * trail).round(), 97, 239, 255),
            style == NeonFrameStyle.analysis
                ? const Color(0x00a6a2ff) : const Color(0x0047daff)]));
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
      showsTrail != old.showsTrail || _completionRim != old._completionRim || style != old.style;
}
