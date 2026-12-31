part of 'main.dart';

// Timings are shared by the editor and transfer UI, never by native work.
abstract final class _Motion {
  // A quick initial response with a gentle stop inside layout bounds.
  static const settle = Cubic(.2,.84,.25,1);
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

// FrameTiming is sampled by Flutter itself, not inferred from the progress
// callback cadence. Keep only aggregate counters in memory and never trigger
// an editor rebuild from the timing callback. These diagnostics distinguish
// UI-thread starvation, slow GPU raster work, and an ETA issue on real phones.
class OperationFrameStats {
  final double refreshRate;
  bool lightweight;
  int samples=0,lateBuild=0,lateRaster=0,lateVsync=0;
  int maxBuild=0,maxRaster=0,maxVsync=0;
  int overBudget=0,longestStreak=0,_streak=0;
  OperationFrameStats(double hz,{required this.lightweight})
      : refreshRate=hz.isFinite&&hz>0?hz:60;
  void observe(ui.FrameTiming timing)=>observeMicros(timing.buildDuration.inMicroseconds,
    timing.rasterDuration.inMicroseconds,timing.vsyncOverhead.inMicroseconds);
  void observeMicros(int build,int raster,int vsync){
    final budget=1e6/refreshRate;
    if(build>budget||raster>budget||vsync>budget){
      overBudget++;
      longestStreak=math.max(longestStreak,++_streak);
    }else{_streak=0;}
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
        '\nOver budget: $overBudget · longest streak $longestStreak'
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

final _animationPolicy=AnimationPolicy();
final _motionLevel=ValueNotifier<AnimationLevel>(AnimationLevel.full);

class _MotionScope extends InheritedNotifier<ValueNotifier<AnimationLevel>> {
  _MotionScope({required super.child}):super(notifier:_motionLevel);
}

AnimationLevel _effectiveMotion(BuildContext context) {
  context.dependOnInheritedWidgetOfExactType<_MotionScope>();
  return _motionLevel.value;
}

bool _windowsMotionDisabled=false;
int _windowsMotionRequest=0;
void _publishMotionLevel(){
  _motionLevel.value=_desktop&&_windowsMotionDisabled?AnimationLevel.off:_animationPolicy.level;
}
Future<void> _refreshWindowsMotion()async{
  if(!_desktop)return;
  final request=++_windowsMotionRequest,owner=_accentOwner;
  bool? enabled;
  try{enabled=await WindowsFileActions.picker.invokeMethod<bool>('systemAnimationsEnabled');}
  catch(_){/* Flutter MediaQuery still supplies reduced motion on older runners. */}
  if(request!=_windowsMotionRequest||!identical(owner,_accentOwner)||!_desktop)return;
  _windowsMotionDisabled=enabled==false;
  _publishMotionLevel();
}
void _readMotionSettings(Map? settings){
  _animationPolicy.configure(settings?['animationMode'],settings?['motionConstrained']==true);
  _publishMotionLevel();
}
void _updateMotionPressure(bool constrained){
  _animationPolicy.deviceConstrained=constrained;
  _publishMotionLevel();
}
// A missing preference means an older bridge: keep its individual economy
// guards instead of unexpectedly enabling effects for existing installations.
bool _visualConserve(bool legacyEconomy)=>(_desktop&&_windowsMotionDisabled)||(_animationPolicy.mode==null
    ?legacyEconomy:_motionLevel.value!=AnimationLevel.full);

bool _visualMotionConserve(BuildContext context,bool legacyEconomy)=>
    _effectiveMotion(context)!=AnimationLevel.full ||
      (_animationPolicy.mode==null&&legacyEconomy);

bool _decorativeMotionEnabled(BuildContext context)=>
    _motionEnabled(context)&&_effectiveMotion(context)==AnimationLevel.full;

// Accessibility navigation is separate from the system reduced-motion
// request. Explicit Full permits visual transitions while leaving the
// platform's focus, navigation, semantics and timeout behavior intact.
bool _navigationLimitsMotion(bool accessible)=>accessible&&_animationPolicy.mode!='Full';

bool _motionEnabled(BuildContext context) =>
    _effectiveMotion(context)!=AnimationLevel.off &&
    !MediaQuery.disableAnimationsOf(context) &&
    !_navigationLimitsMotion(MediaQuery.accessibleNavigationOf(context)) &&
    TickerMode.of(context);

Duration _motion(BuildContext context, int ms) =>
    _decorativeMotionEnabled(context) ? Duration(milliseconds: ms) : Duration.zero;

AnimationStyle _sheetMotion(BuildContext context) => AnimationStyle(
      duration: _motion(context, _Motion.normal),
      reverseDuration: _motion(context, _Motion.fast),
    );

// The real outgoing page remains mounted until the full surface handoff.
// On return the refreshed Home appears underneath the still-live editor;
// the editor is retired (and its native texture released) only after exit.
class _StudioHomeHandoff extends StatefulWidget {
  final bool showHome,homeArrival,homeReturning,conserveMotion,homeLocked;
  final String project;
  final Widget home,destination;
  final VoidCallback onReturned;
  const _StudioHomeHandoff({required this.showHome,required this.homeArrival,required this.homeReturning,
    required this.onReturned,required this.conserveMotion,required this.homeLocked,required this.project,
    required this.home,required this.destination});
  @override State<_StudioHomeHandoff> createState()=>_StudioHomeHandoffState();
}
class _StudioHomeHandoffState extends State<_StudioHomeHandoff>{
  bool entering=false,covering=false;
  @override void didUpdateWidget(covariant _StudioHomeHandoff old){
    super.didUpdateWidget(old);
    if(widget.showHome||old.project!=widget.project&&!old.showHome){
      entering=false;covering=false;
    }
    if(old.showHome&&!widget.showHome&&widget.homeArrival){
      entering=true;covering=true;
    }
  }
  void arrived(){
    if(mounted&&covering)setState(()=>covering=false);
  }
  @override Widget build(BuildContext context)=>Stack(fit:StackFit.expand,clipBehavior:Clip.hardEdge,children:[
    if(widget.showHome||covering||widget.homeReturning)
      Positioned.fill(key:const ValueKey('studio-home-surface'),child:
        ExcludeFocus(excluding:covering||widget.homeLocked,child:ExcludeSemantics(excluding:covering||widget.homeLocked,
          child:IgnorePointer(ignoring:covering||widget.homeLocked,child:widget.home)))),
    if(!widget.showHome)Positioned.fill(key:const ValueKey('studio-destination-surface'),
      child:ExcludeFocus(excluding:covering||widget.homeReturning,child:ExcludeSemantics(excluding:widget.homeReturning,
        child:IgnorePointer(ignoring:covering||widget.homeReturning,child:
          _HomePageEntrance(key:ValueKey(widget.project),arriving:entering,returning:widget.homeReturning,
            conserveMotion:widget.conserveMotion,onFinished:widget.homeReturning?widget.onReturned:arrived,
            child:widget.destination))))),
  ]);
}

// Keep only timing and policy information from the last opening. Never
// retain an image, filename, project ID or widget in the diagnostic.
String _lastHomeOpening='',_lastHomeReturn='';
class _HomePageEntrance extends StatefulWidget {
  final Widget child;
  final bool conserveMotion,arriving,returning;
  final VoidCallback onFinished;
  const _HomePageEntrance({super.key,required this.child,required this.conserveMotion,required this.onFinished,
    required this.arriving,required this.returning});
  @override State<_HomePageEntrance> createState()=>_HomePageEntranceState();
}
class _HomePageEntranceState extends State<_HomePageEntrance>
    with SingleTickerProviderStateMixin {
  late final Ticker ticker;
  late final progress=ValueNotifier<double>(widget.arriving||widget.returning?0:1);
  @override void initState(){super.initState();ticker=createTicker(tick);}
  Duration last=Duration.zero,elapsed=Duration.zero;
  int ticks=0,largestGap=0;
  bool started=false;
  String flags='';
  void report(String state){
    final report='${widget.returning?'Home return':'Home page'} · $state\n$flags\n$ticks ticks · max gap $largestGap ms';
    if(widget.returning)_lastHomeReturn=report;else _lastHomeOpening=report;
  }
  void finish(String state){
    ticker.stop();progress.value=1;report(state);
    // A skipped transition can complete during its first build.
    final wasReturning=widget.returning;
    WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&widget.returning==wasReturning)widget.onFinished();});
  }
  void tick(Duration now){
    final gap=now-last;
    last=now;
    largestGap=math.max(largestGap,gap.inMilliseconds);
    ticks++;
    // A stalled GPU frame must not consume an entire navigation.
    elapsed+=_visualStep(gap);
    final duration=widget.returning?240000:320000;
    progress.value=(elapsed.inMicroseconds/duration).clamp(0.0,1.0).toDouble();
    if(progress.value>=1)finish('completed');
  }
  void sync(){
    if(!widget.arriving&&!widget.returning)return;
    if(started&&progress.value==1)return;
    final mode=_animationPolicy.mode;
    final level=_effectiveMotion(context);
    final reduced=MediaQuery.disableAnimationsOf(context);
    final navigation=MediaQuery.accessibleNavigationOf(context);
    final enabled=TickerMode.of(context);
    flags='mode=${mode??"legacy"} level=${level.name} reduce=$reduced navigation=$navigation ticker=$enabled';
    final reason=reduced?'reduced motion':!enabled?'ticker disabled':
      _navigationLimitsMotion(navigation)?'accessible navigation':
      _visualConserve(widget.conserveMotion)?'motion policy':null;
    if(reason!=null){started=true;finish('skipped · $reason');}
    else if(!started){started=true;report('started');ticker.start();}
  }
  @override void didChangeDependencies(){super.didChangeDependencies();sync();}
  @override void didUpdateWidget(covariant _HomePageEntrance old){
    super.didUpdateWidget(old);
    if(!old.returning&&widget.returning){
      ticker.stop();started=false;last=elapsed=Duration.zero;ticks=largestGap=0;progress.value=0;
    }
    sync();
  }
  @override void dispose(){
    if(started&&progress.value<1)report('interrupted');
    ticker.dispose();progress.dispose();super.dispose();
  }
  @override Widget build(BuildContext context){
    final sign=Directionality.of(context)==TextDirection.rtl?-1.0:1.0;
    return AnimatedBuilder(animation:progress,child:widget.child,builder:(_,child){
      final value=Curves.easeOutCubic.transform(progress.value);
      return FractionalTranslation(key:const ValueKey('home-page-opening-translation'),
        translation:Offset(sign*(widget.returning?value:1-value),0),child:child);
    });
  }
}

// A new Ready visit acknowledges completion without moving the approved
// artwork or the primary action. Keep the clock above responsive layout so
// rotation, Settings and native updates do not replay this small reveal.
class _ReadyControlsArrival extends StatefulWidget{
  final bool animate;
  final Widget Function(Animation<double>) builder;
  const _ReadyControlsArrival({super.key,required this.animate,required this.builder});
  @override State<_ReadyControlsArrival> createState()=>_ReadyControlsArrivalState();
}
class _ReadyControlsArrivalState extends State<_ReadyControlsArrival> with SingleTickerProviderStateMixin{
  late final controller=AnimationController(vsync:this,duration:const Duration(milliseconds:_Motion.fast));
  bool started=false;
  void sync(){
    if(!widget.animate||!_decorativeMotionEnabled(context)){
      started=true;controller.stop();controller.value=1;
    }else if(!started){started=true;controller.forward();}
  }
  @override void didChangeDependencies(){super.didChangeDependencies();sync();}
  @override void didUpdateWidget(covariant _ReadyControlsArrival old){super.didUpdateWidget(old);sync();}
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>widget.builder(controller);
}

// Keep each photo menu route across screen rebuilds so a successor
// sheet or native picker starts only after its departure from the overlay.
class _PhotoActionMenu extends StatefulWidget{
  final bool enabled,conserveMotion;
  final Widget? icon;
  final String? tooltip;
  final List<(String,String)> items;
  final Map<String,bool> checked;
  final List<PopupMenuEntry<String>> Function(BuildContext)? leadingEntries;
  final Set<String> dividerBefore;
  final void Function(String,Future<dynamic>?) onSelected;
  const _PhotoActionMenu({super.key,required this.enabled,required this.conserveMotion,required this.items,required this.onSelected,
    this.icon,this.tooltip,this.checked=const {},this.leadingEntries,this.dividerBefore=const {}});
  @override State<_PhotoActionMenu> createState()=>_PhotoActionMenuState();
}
class _PhotoActionMenuState extends State<_PhotoActionMenu>{
  ModalRoute<dynamic>? popupRoute;
  PopupMenuItem<String> item(String value,String label){
    final child=Builder(builder:(ctx){popupRoute=ModalRoute.of(ctx);return Text(tr(label));});
    return widget.checked.containsKey(value)?
      CheckedPopupMenuItem(value:value,checked:widget.checked[value]!,child:child):
      PopupMenuItem(value:value,child:child);
  }
  @override Widget build(BuildContext context)=>PopupMenuButton<String>(
    enabled:widget.enabled,icon:widget.icon,tooltip:widget.tooltip,
    popUpAnimationStyle:widget.conserveMotion||!_decorativeMotionEnabled(context)?
      AnimationStyle.noAnimation:AnimationStyle(duration:const Duration(milliseconds:_Motion.fast)),
    onSelected:(action){
      final exit=popupRoute?.completed;popupRoute=null;
      widget.onSelected(action,exit);
    },
    onCanceled:()=>popupRoute=null,
    itemBuilder:(ctx){popupRoute=null;return [
      ...?widget.leadingEntries?.call(ctx),
      for(final (value,label) in widget.items)...[
        if(widget.dividerBefore.contains(value))const PopupMenuDivider(),
        item(value,label),
      ],
    ];});
}

// Ignore excess wall time after a blocked frame. Replaying the entire gap
// in one paint can skip a corner of the frame or a whole progress segment.
// Normal 30–120 Hz cadences (including occasional 50 ms frames) are exact.
Duration _visualStep(Duration delta) {
  const limit = Duration(milliseconds: 50);
  return delta > limit ? limit : delta;
}

// Connection, confirmation and indeterminate sweeps use the same stall
// policy as the progress bar. Pausing preserves the phase.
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

// One persistent ticker per bar. Transfer preserves its trapezoidal velocity
// profile; Auto uses a longer cubic ease-out at the end of each confirmed
// segment. Both retain instantaneous velocity when retargeted. Neither
// predicts unreported progress.
class _ConfirmedProgress {
  final AnimationController animation;
  final bool easeOut;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  int _elapsed = 0, _duration = 1;
  double _from = 0, _target = 0, _speed = 0, _entry = 0, _cruise = 0;
  double _ramp = 0, _brake = 0;

  _ConfirmedProgress(TickerProvider vsync, {this.easeOut = false})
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
    _brake = easeOut ? _duration * .45 : _ramp;
    // Integrate the entry ramp, cruise and braking tail to reach exactly
    // the confirmed target at the original deadline. A cubic remaining
    // distance has a quadratic velocity and smooth deceleration to rest.
    _cruise = (distance - _entry * _ramp / 2) /
        (easeOut ? _duration - _ramp / 2 - _brake * 2 / 3 : _duration - _ramp);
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
    } else if (left < _brake) {
      final remaining = left / _brake;
      _speed = easeOut ? _cruise * remaining * remaining : _cruise * left / _ramp;
      value = _target - _speed * left / (easeOut ? 3 : 2);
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

// This label listens to the same animation as the bar. Only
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
class OperationProgressBar extends StatelessWidget {
  final Animation<double> progress;
  final Animation<double>? flow, outgoingSweep;
  final Color color, track;
  final bool sweep, animate;
  const OperationProgressBar({required this.progress, required this.color,
    required this.track, this.flow, this.sweep = false, this.animate = true,
    this.outgoingSweep});
  @override
  Widget build(BuildContext context) => RepaintBoundary(
      child: SizedBox(height: 5, width: double.infinity,
          child: CustomPaint(painter: _OperationBarPainter(
              progress, flow, outgoingSweep, color, track, sweep, animate, highContrast))));
}

class _OperationBarPainter extends CustomPainter {
  final Animation<double> progress;
  final Animation<double>? flow, outgoingSweep;
  final Color color, track;
  final bool sweep, animate, contrast;
  late final Paint _trackPaint=Paint()..color=track;
  late final Paint _fillPaint=Paint()..color=color;
  final Paint _sweepPaint=Paint();
  _OperationBarPainter(this.progress, this.flow, this.outgoingSweep, this.color, this.track,
      this.sweep, this.animate, this.contrast)
      : super(repaint: sweep && animate ? flow :
          outgoingSweep==null?progress:Listenable.merge([progress,outgoingSweep]));

  @override
  void paint(Canvas canvas, Size size) {
    final full = RRect.fromRectAndRadius(Offset.zero & size,
        const Radius.circular(3));
    canvas.drawRRect(full, _trackPaint);
    canvas.save();
    canvas.clipRRect(full);
    void paintSweep(double phase,double opacity,bool feather){
      final start=phase*size.width,length=.22*size.width;
      if(length<=0||opacity<=0)return;
      final ink=color.withAlpha((color.alpha*opacity).round());
      final pen=_sweepPaint..shader=null..color=ink;
      final radius=Radius.circular(math.min(length,size.height)/2);
      // Paint the entire capsule on both sides of the wrap: clipping at
      // the track edge must not restart the gradient or round a seam.
      void capsule(double left){
        final rect=Rect.fromLTWH(left,0,length,size.height);
        if(feather){
          pen.shader=ui.Gradient.linear(rect.centerLeft,rect.centerRight,
            [ink.withAlpha((ink.alpha*.72).round()),ink,ink],[0.0,.42,1.0]);
        }
        canvas.drawRRect(RRect.fromRectAndRadius(rect,radius),pen);
      }
      capsule(start);
      if(start+length>size.width)capsule(start-size.width);
    }
    if(sweep){
      paintSweep(animate?(flow?.value??0):0,1,animate&&!contrast);
    }else{
      // Briefly fade the frozen unknown-total cue under the confirmed fill.
      // It never changes the reported fraction, the fill extent or timing.
      if(animate&&!contrast&&outgoingSweep!=null){
        paintSweep(flow?.value??0,Curves.easeIn.transform(outgoingSweep!.value),true);
      }
      final width=size.width*progress.value;
      if(width>0){
        final radius=Radius.circular(math.min(width,size.height)/2);
        canvas.drawRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(0,0,width,size.height),radius),_fillPaint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OperationBarPainter old) =>
      progress != old.progress || flow != old.flow || outgoingSweep != old.outgoingSweep || color != old.color ||
      track != old.track || sweep != old.sweep || animate != old.animate || contrast != old.contrast;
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

// An entrance belongs to the lifetime of the visible surface, not to
// whether motion is temporarily enabled. Keep the child mounted and finish
// the entrance if motion is suppressed; do not replay it when resumed.
class _OperationEntrance extends StatefulWidget {
  final bool animate;
  final Widget child;
  final Widget Function(double,Widget?) builder;
  const _OperationEntrance({required this.animate,required this.child,
    required this.builder,super.key});
  @override State<_OperationEntrance> createState()=>_OperationEntranceState();
}

class _OperationEntranceState extends State<_OperationEntrance>
    with SingleTickerProviderStateMixin {
  late final progress=AnimationController(vsync:this,
    duration:const Duration(milliseconds:_Motion.phase),value:widget.animate?0:1);
  @override void initState(){
    super.initState();
    if(widget.animate)progress.forward();
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    // Finish immediately on a motion preference or visibility change.
    // Restoring motion must never restart a completed transition.
    if(!_desktop&&!_decorativeMotionEnabled(context)&&progress.value!=1){
      progress.value=1;
    }
  }
  @override void didUpdateWidget(_OperationEntrance oldWidget){
    super.didUpdateWidget(oldWidget);
    if(!widget.animate&&progress.value!=1)progress.value=1;
  }
  @override void dispose(){progress.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:progress,
    child:widget.child,builder:(_,child)=>
      widget.builder(Curves.easeOutCubic.transform(progress.value),child));
}

// A single keyed fade never crossfades overlapping labels or shifts the image.
class _OperationFade extends StatelessWidget {
  final bool animate;
  final Widget child;
  const _OperationFade({required this.animate, required this.child, super.key});
  @override Widget build(BuildContext context)=>_OperationEntrance(
    animate:animate,child:child,builder:(opacity,child)=>Opacity(opacity:opacity,child:child));
}

class _OperationCheck extends StatefulWidget {
  final Color color;
  final bool animate;
  final double size;
  const _OperationCheck({required this.color, required this.animate,
    required this.size, super.key});
  @override
  State<_OperationCheck> createState()=>_OperationCheckState();
}

class _OperationCheckState extends State<_OperationCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController progress=AnimationController(vsync:this,
    duration:const Duration(milliseconds:_Motion.progress),
    value:widget.animate?0:1);
  @override void initState(){
    super.initState();
    if(widget.animate)progress.forward();
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    // Finish immediately on a motion preference or visibility change.
    // Restoring motion must never restart a completed transition.
    if(!_desktop&&!_decorativeMotionEnabled(context)&&progress.value!=1){
      progress.value=1;
    }
  }
  @override void didUpdateWidget(_OperationCheck oldWidget){
    super.didUpdateWidget(oldWidget);
    // A completed operation is not a new acceptance on resume or on
    // re-enabling motion. Finish any suppressed stroke and never redraw
    // it from zero during this check's lifetime.
    if(!widget.animate&&progress.value!=1)progress.value=1;
  }
  @override void dispose(){progress.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(
    animation:progress,builder:(_,__)=>CustomPaint(
      size:Size.square(widget.size),
      painter:_Check(Curves.easeOutCubic.transform(progress.value),widget.color)));
}

class _Check extends CustomPainter {
  final double fraction;
  final Color color;
  const _Check(this.fraction, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    _paintWings(canvas,size,color, .45+.55*fraction);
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
  final Animation<double>? outgoingSweep;
  const AutoProgressVisuals(this.progress,this.flow,this.animate,this.indeterminate,
      this.progressMotion,this.lightweight,[this.outgoingSweep]);

  Widget bar({required String label, String? value, Key? key}) =>
      Semantics(key: key, label: label, value: value,
          child: OperationProgressBar(progress: progress, flow: flow,
              color: _accentInk, track: _hairline,
              sweep: indeterminate, animate: indeterminate?animate:progressMotion,
              outgoingSweep:outgoingSweep));

  Widget percentage({TextStyle? style, Key? key}) => _OperationPercent(
      progress: progress, indeterminate: indeterminate, textKey: key,
      style: style);

}

class AutoProgressMotion extends StatefulWidget {
  final bool active, conserve;
  final int run;
  final int? stage;
  // Null is initial analysis, for which no numeric total is available.
  final double? fraction;
  final Duration? expectedInterval;
  final Widget Function(BuildContext, AutoProgressVisuals) builder;
  const AutoProgressMotion({required this.active, required this.run,
    required this.fraction, required this.conserve, required this.builder,
    this.expectedInterval,this.stage,super.key});

  @override
  State<AutoProgressMotion> createState() => _AutoProgressMotionState();
}

class _AutoProgressMotionState extends State<AutoProgressMotion>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final reveal = _ConfirmedProgress(this, easeOut: true);
  late final sweepClock = _SweepClock(this);
  late final outgoingSweep=AnimationController(vsync:this,duration:const Duration(milliseconds:120));
  Animation<double> get flow => sweepClock.animation;
  bool foreground = true, motionEnabled = true;
  final frameProbe=_OperationFrameProbe((s)=>_lastAutoFrames=s);
  // Thermal/RAM/power budgets limit decorative effects, not the essential
  // progress clock. Only accessibility, lifecycle or TickerMode suppress it.
  bool get progressMotion => foreground && motionEnabled;
  bool get animate => progressMotion && !_visualConserve(widget.conserve);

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
      reveal.reset();
      sweepClock.animation.value = 0;
      outgoingSweep.reset();
    }else if(oldWidget.active&&widget.active&&oldWidget.fraction==null&&
      widget.fraction!=null&&animate&&!oldWidget.conserve&&!highContrast){
      // The last indeterminate position is frozen by sync below. Start
      // the real progress clock immediately, with a 120ms retiring cue.
      outgoingSweep.reverse(from:1);
    }
    sync(retime:oldWidget.stage!=widget.stage);
  }

  void sync({bool retime=false}) {
    frameProbe.sync(widget.active&&progressMotion,
      View.of(context).display.refreshRate,lightweight:_visualConserve(widget.conserve));
    final unknown = widget.active && widget.fraction == null;
    if(!widget.active||unknown||!animate||highContrast)outgoingSweep.reset();
    sweepClock.sync(animate && unknown);
    final target = widget.active
        ? (widget.fraction ?? 0.0).clamp(0.0, 1.0).toDouble() : 0.0;
    reveal.follow(target, retime: retime,
        animate: progressMotion && widget.active && !unknown,
        expectedInterval:widget.expectedInterval);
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
    outgoingSweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context,
      AutoProgressVisuals(reveal.animation,flow,animate,widget.fraction==null,
          progressMotion,_visualConserve(widget.conserve),outgoingSweep));
}


// Two mirrored pairs of translucent facets frame the status glyph.
void _paintWings(Canvas canvas,Size size,Color color,double spread){
  canvas.save();
  canvas.translate(size.width/2,size.height/2);
  canvas.scale(size.width*spread,size.height);
  final upper=Path()..moveTo(0,.04)..lineTo(.13,-.28)..lineTo(.48,-.46)
    ..lineTo(.42,-.08)..lineTo(.22,.08)..close();
  final lower=Path()..moveTo(0,.04)..lineTo(.32,.02)..lineTo(.42,.29)
    ..lineTo(.18,.46)..close();
  final ink=Paint();
  for(var side=0;side<2;side++){
    canvas.drawPath(upper,ink..color=color.withAlpha(52));
    canvas.drawPath(lower,ink..color=color.withAlpha(35));
    canvas.scale(-1,1);
  }
  canvas.restore();
}

// Use the route's own clock, including interactive dismissal.
Widget _depthEntrance(Animation<double>? clock,Widget content,{bool sheet=false}){
  if(clock==null)return content;
  return AnimatedBuilder(animation:clock,child:content,builder:(context,child){
    final t=!_decorativeMotionEnabled(context)||highContrast?0.0:1-_Motion.settle.transform(clock.value);
    final scale=1-t*(sheet ? .018 : .04);
    return Transform(alignment:sheet?Alignment.bottomCenter:Alignment.center,
      transform:Matrix4.identity()..setEntry(3,2,-.00065)
        ..rotateX(t*(sheet ? -.075 : .042))
        ..setEntry(0,0,scale)..setEntry(1,1,scale*math.cos(t*(sheet ? -.075 : .042))),
      child:child);
  });
}

// Listen without claiming taps, horizontal scrolling or long presses.
class _TouchPrint extends StatefulWidget{
  final Widget child;
  const _TouchPrint(this.child);
  @override State<_TouchPrint> createState()=>_TouchPrintState();
}
class _TouchPrintState extends State<_TouchPrint>{
  Offset tilt=Offset.zero;
  int? pointer;
  void release(int id){
    if(pointer==id)setState((){pointer=null;tilt=Offset.zero;});
  }
  @override Widget build(BuildContext context)=>Listener(
    onPointerDown:(e){
      final size=context.size;
      if(pointer!=null||size==null||size.isEmpty)return;
      pointer=e.pointer;
      setState(()=>tilt=Offset(e.localPosition.dx/size.width-.5,e.localPosition.dy/size.height-.5));
    },
    onPointerMove:(e){if(e.delta.distance>3)release(e.pointer);},
    onPointerCancel:(e)=>release(e.pointer),onPointerUp:(e)=>release(e.pointer),
    child:TweenAnimationBuilder<Offset>(tween:Tween<Offset>(end:tilt),
      duration:_motion(context,pointer==null?260:95),curve:pointer==null?Curves.easeOutBack:Curves.easeOut,
      child:widget.child,builder:(_,v,child)=>Transform(alignment:Alignment.center,
        transform:Matrix4.identity()..setEntry(3,2,-.0015)..rotateX(-v.dy*.22)..rotateY(v.dx*.22),
        child:child)));
}
