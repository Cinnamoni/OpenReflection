part of 'main.dart';

// Timings are shared by the editor and transfer UI, never by native work.
abstract final class _Motion {
  static const instant = 80, fast = 140, normal = 180, emphasis = 240;
  static const progress = 200, phase = 160, flow = 1600;
  // Keep small acknowledgements flowing across the 180 ms transfer poll,
  // while giving bigger batches time to traverse intermediate percentages.
  static const progressMin = 240, progressMax = 1200;
  static const progressPerPercent = 16;
  static const measuredProgressMax = 12000;
}

/// Estimates the time for a work unit from observed completions, not from
/// an assumed device speed. Each Auto phase and each transfer owns a fresh
/// estimate. A weighted average adapts to thermal and connection changes.
class OperationCadence {
  double? _microsecondsPerUnit;
  int samples = 0;
  void reset() { _microsecondsPerUnit = null; samples = 0; }
  void observe(Duration elapsed, {double units = 1}) {
    if (!units.isFinite || units <= 0 || elapsed.inMicroseconds <= 0) return;
    final sample = elapsed.inMicroseconds / units;
    if (!sample.isFinite) return;
    final prior = _microsecondsPerUnit;
    _microsecondsPerUnit = prior == null ? sample : .55 * prior + .45 * sample;
    samples++;
  }
  Duration? estimate(double units) {
    final rate = _microsecondsPerUnit;
    if (rate == null || !units.isFinite || units < 0) return null;
    return Duration(microseconds: (rate * units).clamp(0.0, 3600e6).round());
  }
}

// The illuminated perimeter is an estimated time-line, not a sequence of
// progress tweens. Re-estimation changes velocity smoothly without resetting
// position. Only actual completion allows the final 1.5% to fill.
class SteadyEdgeTimeline {
  static const pendingCap=.985;
  double position=0,velocity=0,elapsed=0;
  double? _deadline;
  double? _finishStart;
  double _finishPosition=0,_finishVelocity=0,_finishDuration=0;
  bool get finishing=>_finishStart!=null;
  bool get atPendingCap=>position>=pendingCap-.000001;
  bool get started=>_deadline!=null||finishing;

  void reset([double value=0]){
    position=value.clamp(0.0,1.0).toDouble();velocity=0;elapsed=0;
    _deadline=null;_finishStart=null;
  }
  void revise(Duration remaining){
    if(finishing)return;
    final seconds=(remaining.inMicroseconds/1e6).clamp(.4,3600.0).toDouble();
    final deadline=elapsed+seconds;
    final old=_deadline;
    // Absorb minor estimation jitter without changing the sweep speed.
    if(old==null||(deadline-old).abs()>math.max(.45,seconds*.08)){
      _deadline=deadline;
    }
    if(old==null)velocity=((1-position)/seconds).clamp(0.0,.6).toDouble();
  }
  void finish(){
    if(finishing||position>=1)return;
    _finishStart=elapsed;
    _finishPosition=position;
    _finishVelocity=velocity;
    // Do not hold back the native result: the final visual sweep is short.
    _finishDuration=((1-position)/math.max(velocity,.12)).clamp(.24,.8).toDouble();
  }
  double advance(Duration delta){
    final dt=delta.inMicroseconds/1e6;
    if(dt<=0||!started)return position;
    final before=elapsed;elapsed+=dt;
    if(finishing){
      final t=((elapsed-_finishStart!)/_finishDuration).clamp(0.0,1.0).toDouble();
      final distance=1-_finishPosition;
      // Monotone cubic Hermite: preserve entry speed where possible and
      // smoothly settle to zero velocity at the actual completion.
      final slope=(_finishVelocity*_finishDuration/math.max(distance,1e-9)).clamp(0.0,3.0);
      final q=t*t*(3-2*t)+slope*t*(1-t)*(1-t);
      position=math.max(position,_finishPosition+distance*q).clamp(0.0,1.0).toDouble();
      if(t>=1){position=1;velocity=0;}
      return position;
    }
    if(atPendingCap){position=pendingCap;velocity=0;return position;}
    final seconds=math.max(.4,_deadline!-before);
    // If the deadline slips, adapt speed on a 1.3-second time constant
    // instead of restarting a new animation at each reported work unit.
    final desired=math.min(((1-position)/seconds).clamp(0.0,.6),
      (pendingCap-position)/.32).toDouble();
    const tau=1.3;
    final decay=math.exp(-dt/tau);
    final distance=desired*dt+(velocity-desired)*tau*(1-decay);
    velocity=desired+(velocity-desired)*decay;
    position=math.min(pendingCap,position+math.max(0,distance));
    if(atPendingCap){position=pendingCap;velocity=0;}
    return position;
  }
}

/// Estimate the remaining whole Auto operation from the planned number of
/// drafts at each resolution. Timings learned on this device survive the
/// next Auto run in the editor, and new measurements update them.
class AutoDurationPlan {
  static const defaultsMs={150:40.0,300:160.0,600:640.0,1200:2560.0};
  final _learned=<int,OperationCadence>{};
  final _counts=<int,int>{};
  int _stage=150,_complete=0;
  void start(Map<int,int> counts){_counts..clear()..addAll(counts);_stage=150;_complete=0;}
  void beginStage(int width,int count){_stage=width;_counts[width]=count;_complete=0;}
  void observe(Duration elapsed){
    _learned.putIfAbsent(_stage,OperationCadence.new).observe(elapsed);
    _complete++;
  }
  double _unitMs(int width){
    final exact=_learned[width]?.estimate(1);
    if(exact!=null)return math.max(2.0,exact.inMicroseconds/1000);
    final seed=defaultsMs[width]??500.0;
    // Blend the conservative default with the nearest measured resolution.
    // Candidate costs vary, so a small draft is not a precise native cost.
    final keys=_learned.keys.where((k)=>_learned[k]?.estimate(1)!=null).toList()
      ..sort((a,b)=>(math.log(a/width).abs()).compareTo(math.log(b/width).abs()));
    if(keys.isEmpty)return seed;
    final k=keys.first,observed=_learned[k]!,rate=observed.estimate(1)!.inMicroseconds/1000;
    final priorWeight=.55-.30*math.min(1.0,observed.samples/8);
    return priorWeight*seed+(1-priorWeight)*(rate*math.pow(width/k,2)).clamp(seed*.12,seed*5);
  }
  Duration remaining(){
    var ms=0.0;
    for(final entry in _counts.entries){
      if(entry.key<_stage)continue;
      final n=entry.key==_stage?math.max(0,entry.value-_complete):entry.value;
      ms+=n*_unitMs(entry.key);
    }
    return Duration(milliseconds:ms.clamp(0.0,3600e3).round());
  }
}

// One vsync clock per visual operation, independent of native percentage
// updates. It only invalidates the perimeter's paint boundary.
class _SteadyEdge {
  final SteadyEdgeTimeline timeline=SteadyEdgeTimeline();
  late final AnimationController animation;
  late final Ticker _ticker;
  final VoidCallback? onFinished;
  Duration? _last;
  bool _notified=false;
  _SteadyEdge(TickerProvider vsync,{this.onFinished}){
    animation=AnimationController(vsync:vsync);
    _ticker=vsync.createTicker(_tick);
  }
  bool get started=>timeline.started;
  void _tick(Duration now){
    final prior=_last??Duration.zero;_last=now;
    final value=timeline.advance(_visualStep(now-prior));
    if(value!=animation.value)animation.value=value;
    if(value>=1){
      _stop();
      if(!_notified){_notified=true;onFinished?.call();}
    }else if(timeline.atPendingCap&&!timeline.finishing){
      _stop();
    }
  }
  void _stop(){_ticker.stop();_last=null;}
  void _ensureTicker(){
    if(!_ticker.isActive){_last=Duration.zero;_ticker.start();}
  }
  void revise(Duration remaining){
    timeline.revise(remaining);
    if(!timeline.atPendingCap&&!timeline.finishing)_ensureTicker();
  }
  void finish(){
    if(animation.value>=1)return;
    timeline.finish();_ensureTicker();
  }
  void reset([double value=0]){
    _stop();timeline.reset(value);
    if(animation.value!=timeline.position)animation.value=timeline.position;
    _notified=false;
  }
  void dispose(){_ticker.dispose();animation.dispose();}
}

// FrameTiming is sampled by Flutter itself, not inferred from the progress
// callback cadence. Keep only aggregate counters in memory and never trigger
// an editor rebuild from the timing callback. These diagnostics distinguish
// UI-thread starvation, slow GPU raster work, and an ETA issue on real phones.
class OperationFrameStats {
  final double refreshRate;
  bool lightweight;
  int samples=0,lateBuild=0,lateRaster=0,lateVsync=0;
  int maxBuild=0,maxRaster=0,maxVsync=0;
  OperationFrameStats(double hz,{required this.lightweight})
      : refreshRate=hz.isFinite&&hz>0?hz:60;
  void observe(ui.FrameTiming timing){
    final budget=1e6/refreshRate;
    final build=timing.buildDuration.inMicroseconds,
      raster=timing.rasterDuration.inMicroseconds,
      vsync=timing.vsyncOverhead.inMicroseconds;
    samples++;
    if(build>budget)lateBuild++;
    if(raster>budget)lateRaster++;
    if(vsync>budget)lateVsync++;
    maxBuild=math.max(maxBuild,build);
    maxRaster=math.max(maxRaster,raster);
    maxVsync=math.max(maxVsync,vsync);
  }
  String get summary {
    String ms(int us)=>(us/1000).toStringAsFixed(1);
    return '${refreshRate.toStringAsFixed(0)} Hz · ${lightweight?"lightweight":"full"} · $samples sampled frames'
        '\nUI > budget: $lateBuild · max ${ms(maxBuild)} ms'
        '\nRaster > budget: $lateRaster · max ${ms(maxRaster)} ms'
        '\nVsync delay > budget: $lateVsync · max ${ms(maxVsync)} ms';
  }
}

String _lastAutoFrames='',_lastTransferFrames='';
class _OperationFrameProbe {
  final void Function(String) report;
  OperationFrameStats? _stats;
  int _from=0;
  _OperationFrameProbe(this.report);
  void sync(bool active,double hz,{required bool lightweight}){
    if(!active){stop();return;}
    if(_stats!=null){_stats!.lightweight|=lightweight;return;}
    report('');
    _stats=OperationFrameStats(hz,lightweight:lightweight);
    // Timing callbacks are delivered in batches. Do not count earlier frames
    // from outside this operation (including entering a previous screen).
    _from=SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds;
    SchedulerBinding.instance.addTimingsCallback(_receive);
  }
  void _receive(List<ui.FrameTiming> timings){
    final stats=_stats;if(stats==null)return;
    for(final timing in timings){
      if(timing.timestampInMicroseconds(ui.FramePhase.vsyncStart)>=_from)stats.observe(timing);
    }
    if(stats.samples>0)report(stats.summary);
  }
  void stop(){
    if(_stats==null)return;
    SchedulerBinding.instance.removeTimingsCallback(_receive);
    _stats=null;
  }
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

// Ignore excess wall time after a blocked frame. Replaying the entire gap
// in one paint can skip a corner of the frame or a whole progress segment.
// Normal 30–120 Hz cadences (including occasional 50 ms frames) are exact.
Duration _visualStep(Duration delta) {
  const limit = Duration(milliseconds: 50);
  return delta > limit ? limit : delta;
}

// Connection, confirmation and indeterminate sweeps use the same stall
// policy as the progress bar and perimeter. Pausing preserves the phase.
class _SweepClock {
  final AnimationController animation;
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  _SweepClock(TickerProvider vsync)
      : animation = AnimationController(vsync: vsync) {
    _ticker = vsync.createTicker((now) {
      final step = _visualStep(now - _last);
      _last = now;
      animation.value = (animation.value +
          step.inMicroseconds / (_Motion.flow * 1000)) % 1.0;
    });
  }

  void sync(bool running) {
    if (running == _ticker.isActive) return;
    if (running) {
      _last = Duration.zero;
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  void dispose() {
    _ticker.dispose();
    animation.dispose();
  }
}

// One persistent ticker per bar. Integrate a trapezoidal velocity profile
// with short ramps and a steady middle. Retargeting keeps the instantaneous
// velocity, including when the next batch arrives during either ramp.
class _ConfirmedProgress {
  final AnimationController animation;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  int _elapsed = 0, _duration = 1;
  double _from = 0, _target = 0, _speed = 0, _entry = 0, _cruise = 0;
  double _ramp = 0;

  _ConfirmedProgress(TickerProvider vsync)
      : animation = AnimationController(vsync: vsync) {
    _ticker = vsync.createTicker(_tick);
  }

  void reset([double value = 0]) {
    _ticker.stop();
    _speed = 0;
    _target = value;
    if (animation.value != value) animation.value = value;
  }

  void follow(double target, {required bool animate, bool retime = false,
      Duration? expectedInterval}) {
    if (!animate || target <= animation.value) {
      reset(target);
      return;
    }
    if (!retime && target == _target && _ticker.isActive) return;
    _from = animation.value;
    _target = target;
    final distance = target - _from;
    final fallback = (distance * 100 * _Motion.progressPerPercent)
        .ceil().clamp(_Motion.progressMin, _Motion.progressMax).toInt();
    final measured = (expectedInterval?.inMilliseconds ?? 0)
        .clamp(0, _Motion.measuredProgressMax).toInt();
    _duration = math.max(fallback, measured) * 1000;
    _elapsed = 0;
    _entry = _speed;
    // Speeds are fractions per microsecond. Shorten the entry ramp if a
    // slower stage leaves too little distance to brake at the previous rate.
    _ramp = math.min(80000.0, _duration * .2);
    if (_entry > 0) _ramp = math.min(_ramp, distance / _entry);
    _cruise = (distance - _entry * _ramp / 2) / (_duration - _ramp);
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration now) {
    _elapsed += _visualStep(now - _last).inMicroseconds;
    _last = now;
    if (_elapsed >= _duration) {
      reset(_target);
      return;
    }
    final t = _elapsed.toDouble();
    final left = _duration - t;
    double value;
    if (t < _ramp) {
      _speed = _entry + (_cruise - _entry) * t / _ramp;
      value = _from + (_entry + _speed) * t / 2;
    } else if (left < _ramp) {
      _speed = _cruise * left / _ramp;
      value = _target - _speed * left / 2;
    } else {
      _speed = _cruise;
      value = _from + _entry * _ramp / 2 + _cruise * (t - _ramp / 2);
    }
    animation.value = value.clamp(animation.value, _target).toDouble();
  }

  void dispose() {
    _ticker.dispose();
    animation.dispose();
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
      child: _OperationPercentValue(progress: progress, maximum: maximum,
        indeterminate: indeterminate, style: style, textAlign: textAlign, textKey: textKey)));
  }
}

// The outline can animate at the display refresh rate without laying out the
// same integer glyphs on every vsync (especially during slow operations).
class _OperationPercentValue extends StatefulWidget {
  final Animation<double> progress;
  final int maximum;
  final bool indeterminate;
  final TextStyle? style;
  final TextAlign textAlign;
  final Key? textKey;
  const _OperationPercentValue({required this.progress, required this.maximum,
    required this.indeterminate, required this.style, required this.textAlign, required this.textKey});
  @override State<_OperationPercentValue> createState()=>_OperationPercentValueState();
}
class _OperationPercentValueState extends State<_OperationPercentValue>{
  late int value;
  int get current=>(widget.progress.value*100+1e-9).floor().clamp(0,widget.maximum).toInt();
  @override void initState(){
    super.initState();value=current;widget.progress.addListener(update);
  }
  void update(){
    final next=current;
    if(next!=value&&!widget.indeterminate)setState(()=>value=next);
  }
  @override void didUpdateWidget(covariant _OperationPercentValue old){
    super.didUpdateWidget(old);
    if(old.progress!=widget.progress){
      old.progress.removeListener(update);widget.progress.addListener(update);
    }
    value=current;
  }
  @override void dispose(){widget.progress.removeListener(update);super.dispose();}
  @override Widget build(BuildContext context)=>Text(widget.indeterminate?'—':'$value%',
    key:widget.textKey,style:widget.style,textAlign:widget.textAlign,maxLines:1);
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
      final width = size.width * progress.value;
      if (width > 0) {
        final radius = Radius.circular(math.min(width, size.height) / 2);
        canvas.drawRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(0, 0, width, size.height), radius), pen);
      }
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

// Cache the rounded perimeter geometry across animation frames and reports.
// A segment is extracted once and then reused for each translucent stroke.
class _OperationOutlineGeometry {
  Size? size;
  double? inset;
  late Path path;
  late ui.PathMetric metric;
  void prepare(Size nextSize,double nextInset){
    if(size==nextSize&&inset==nextInset)return;
    size=nextSize;inset=nextInset;
    final r=(Offset.zero&nextSize).deflate(nextInset);
    const radius=11.0;
    path=Path()
      ..moveTo(r.center.dx,r.top)
      ..lineTo(r.right-radius,r.top)
      ..quadraticBezierTo(r.right,r.top,r.right,r.top+radius)
      ..lineTo(r.right,r.bottom-radius)
      ..quadraticBezierTo(r.right,r.bottom,r.right-radius,r.bottom)
      ..lineTo(r.left+radius,r.bottom)
      ..quadraticBezierTo(r.left,r.bottom,r.left,r.bottom-radius)
      ..lineTo(r.left,r.top+radius)
      ..quadraticBezierTo(r.left,r.top,r.left+radius,r.top)
      ..close();
    metric=path.computeMetrics().first;
  }
  Path segment(double start,double end){
    if(start>=metric.length){start-=metric.length;end-=metric.length;}
    final segment=metric.extractPath(start,math.min(end,metric.length));
    if(end>metric.length)segment.addPath(metric.extractPath(0,end-metric.length),Offset.zero);
    return segment;
  }
}

// Light spill is presentation-only. A full-resolution Gaussian blur was the
// expensive part of each frame on high-DPI displays. Instead use a few
// translucent antialiased strokes on the same path, plus a small radial
// tip halo. No offscreen blur, saveLayer or repeated full-path extraction.
void _paintOperationOutline(Canvas canvas,Size size,{
    required _OperationOutlineGeometry geometry,
    required double progress,required double flow,
    required Color color,required Color track,
    bool complete=false,bool sweep=false,bool animate=true,
    bool staticSweep=false,bool highlight=true,bool lightweight=false,double inset=1.5}){
  if(size.shortestSide<2*inset+24)return;
  geometry.prepare(size,inset);
  final path=geometry.path,metric=geometry.metric;
  final pen=Paint()..style=PaintingStyle.stroke..strokeCap=StrokeCap.round;
  final luminous=highlight&&!highContrast;
  void stroke(Path segment,double width,Color ink){
    canvas.drawPath(segment,pen..strokeWidth=width..color=ink);
  }
  void glow(Path segment){
    // The broad strokes were costly on high-density screens. While the
    // renderer is budget-constrained, keep only the localized leading halo.
    if(!lightweight)stroke(segment,9,color.withAlpha(48));
  }
  if(complete){stroke(path,2.5,color);return;}
  double start=0,end;
  if(sweep){
    if(!animate&&!staticSweep){
      if(luminous)glow(path);
      stroke(path,2.5,color);return;
    }
    stroke(path,2,track);
    start=(animate?flow:0.0)*metric.length;
    end=start+.22*metric.length;
  }else{
    end=metric.length*progress.clamp(0.0,1.0);
  }
  if(end<=start)return;
  final segment=geometry.segment(start,end);
  if(luminous){
    glow(segment);
    final tip=metric.getTangentForOffset(end%metric.length)?.position;
    if(tip!=null){
      const radius=20.0;
      canvas.drawCircle(tip,radius,Paint()..shader=ui.Gradient.radial(tip,radius,
        const [Color(0x8835bfff),Color(0x3035bfff),Color(0x0035bfff)],const [0,.36,1]));
    }
  }
  stroke(segment,luminous?2.8:2.5,color);
  if(!luminous)return;
  const neon=Color(0xff35bfff);
  final head=math.min(32.0,end-start);
  // One small highlight gives a visible leading edge without repainting
  // multiple long translucent paths over the underlying artwork.
  stroke(geometry.segment(end-math.min(22.0,head),end),2.8,Color.lerp(color,neon,.78)!);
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
  final bool progressMotion, lightweight;
  final _OperationOutlineGeometry? _geometry;
  final Animation<double>? estimatedEdge;
  const AutoProgressVisuals(this.progress,this.flow,this.animate,this.indeterminate,
    [this._geometry,this.estimatedEdge,bool? progressMotion,this.lightweight=false])
    : progressMotion=progressMotion??animate;

  Widget bar({required String label, String? value, Key? key}) =>
      Semantics(key: key, label: label, value: value,
          child: _OperationProgressBar(progress: progress, flow: flow,
              color: _accentInk, track: _hairline,
              sweep: indeterminate, animate: indeterminate?animate:progressMotion));

  Widget percentage({TextStyle? style, Key? key}) => _OperationPercent(
      progress: progress, indeterminate: indeterminate, textKey: key,
      style: style);

  CustomPainter outline({double inset = 1.5}) => _AutoOutlinePainter(
      estimatedEdge??progress, flow, highContrast ? _accentInk : accent,
      highContrast ? _hairline : accent.withAlpha(42),
      indeterminate&&estimatedEdge==null, indeterminate&&estimatedEdge==null?animate:progressMotion, inset,
      _geometry??_OperationOutlineGeometry(),lightweight);
}

class AutoProgressMotion extends StatefulWidget {
  final bool active, conserve;
  final int run;
  final int? stage;
  // Null is initial analysis, for which no numeric total is available.
  final double? fraction;
  final Duration? expectedInterval,estimatedRemaining;
  final bool finishing;
  final VoidCallback? onFinish;
  final Widget Function(BuildContext, AutoProgressVisuals) builder;
  const AutoProgressMotion({required this.active, required this.run,
    required this.fraction, required this.conserve, required this.builder,
    this.expectedInterval,this.stage,this.estimatedRemaining,this.finishing=false,
    this.onFinish,super.key});

  @override
  State<AutoProgressMotion> createState() => _AutoProgressMotionState();
}

class _AutoProgressMotionState extends State<AutoProgressMotion>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final reveal = _ConfirmedProgress(this);
  late final sweepClock = _SweepClock(this);
  Animation<double> get flow => sweepClock.animation;
  bool foreground = true, motionEnabled = true;
  final outlineGeometry=_OperationOutlineGeometry();
  final frameProbe=_OperationFrameProbe((s)=>_lastAutoFrames=s);
  late final _SteadyEdge edge=_SteadyEdge(this,onFinished:notifyFinish);
  // Thermal/RAM/power budgets limit decorative effects, not the essential
  // progress clock. Only accessibility, lifecycle or TickerMode suppress it.
  bool get progressMotion => foreground && motionEnabled;
  bool get animate => progressMotion && !widget.conserve;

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
    if (oldWidget.run != widget.run || (oldWidget.active && !widget.active&&!widget.finishing) ||
        (oldWidget.finishing&&!widget.finishing&&!widget.active)) {
      reveal.reset();
      sweepClock.animation.value = 0;
      edge.reset();
    }
    // A new resolution has a different expected cadence. The portion of the
    // preceding confirmed update still in flight can bridge its first step.
    sync(retime:oldWidget.stage!=widget.stage,
      reviseEdge:oldWidget.estimatedRemaining!=widget.estimatedRemaining||
        oldWidget.fraction!=widget.fraction||oldWidget.stage!=widget.stage||
        oldWidget.run!=widget.run);
  }

  void notifyFinish(){
    final run=widget.run;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted&&widget.finishing&&widget.run==run)widget.onFinish?.call();
    });
  }

  void sync({bool retime=false,bool reviseEdge=true}) {
    frameProbe.sync((widget.active||widget.finishing)&&progressMotion,
      View.of(context).display.refreshRate,lightweight:widget.conserve);
    final unknown = widget.active && widget.fraction == null;
    sweepClock.sync(animate && unknown);
    final target = widget.active
        ? (widget.fraction ?? 0.0).clamp(0.0, 1.0).toDouble() : 0.0;
    reveal.follow(target, retime: retime,
        animate: progressMotion && widget.active && !unknown,
        expectedInterval:widget.expectedInterval);
    if(widget.finishing){
      if(progressMotion&&edge.started)edge.finish();
      else{edge.reset(1);notifyFinish();}
    }else if(widget.active&&widget.estimatedRemaining!=null){
      if(!progressMotion)edge.reset(target);
      else if(!edge.started||reviseEdge)edge.revise(widget.estimatedRemaining!);
    }else if(!widget.active)edge.reset();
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
    frameProbe.stop();
    reveal.dispose();
    sweepClock.dispose();
    edge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context,
      AutoProgressVisuals(reveal.animation,flow,animate,widget.fraction==null,outlineGeometry,
        (widget.active||widget.finishing)&&widget.estimatedRemaining!=null&&progressMotion?
          edge.animation:null,progressMotion,widget.conserve));
}

class _AutoOutlinePainter extends CustomPainter {
  final Animation<double> progress, flow;
  final Color color, track;
  final bool sweep, animate,lightweight;
  final double inset;
  final _OperationOutlineGeometry geometry;
  _AutoOutlinePainter(this.progress,this.flow,this.color,this.track,
      this.sweep,this.animate,this.inset,this.geometry,this.lightweight)
      : super(repaint: sweep && animate ? flow : progress);

  @override
  void paint(Canvas canvas, Size size) => _paintOperationOutline(canvas, size,
      geometry:geometry,progress: progress.value, flow: flow.value, color: color, track: track,
      sweep: sweep, animate: animate, staticSweep: true, inset: inset,lightweight:lightweight);

  @override
  bool shouldRepaint(_AutoOutlinePainter old) =>
      progress != old.progress || flow != old.flow || color != old.color ||
      track != old.track || sweep != old.sweep || animate != old.animate ||
      inset != old.inset||lightweight!=old.lightweight;
}


