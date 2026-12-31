part of 'main.dart';

/// Presentation only: the native host remains the authority for acceptance.
enum TransferPhase {
  idle,
  preparing,
  tap,
  detected,
  connecting,
  preparingTransfer,
  sending,
  confirming,
  accepted,
  failed,
  stopped,
  other,
}

TextStyle? _transferKeepLabel(BuildContext context)=>Theme.of(context).textTheme.labelMedium
    ?.copyWith(fontWeight:FontWeight.w600);

TransferPhase transferPhase({
  required bool busy,
  required bool preparing,
  required bool accepted,
  required bool attempted,
  required String text,
}) {
  if (accepted) return TransferPhase.accepted;
  if (preparing) return TransferPhase.preparing;
  if (!busy) {
    if (attempted && text == 'Transfer stopped') return TransferPhase.stopped;
    return attempted ? TransferPhase.failed : TransferPhase.idle;
  }
  return switch (text) {
    'Tap the NFC corner of your frame' ||
    'Lift the phone and tap again' =>
      TransferPhase.tap,
    'Move your phone away from the NFC corner' ||
    'Scanning for the frame' =>
      TransferPhase.detected,
    'Connecting to frame' ||
    'Checking frame services' =>
      TransferPhase.connecting,
    'Negotiating packet size' ||
    'Enabling frame replies' ||
    'Checking frame access' =>
      TransferPhase.preparingTransfer,
    'Sending photo' => TransferPhase.sending,
    'Waiting for the frame' => TransferPhase.confirming,
    _ => TransferPhase.other,
  };
}

// UploadSession reaches COMMIT only after all DATA writes and replies have
// completed. It deliberately reserves percent=100 for actual acceptance.
double transferRevealTarget(TransferPhase phase, int confirmedPercent) =>
    phase == TransferPhase.confirming || phase == TransferPhase.accepted
        ? 1.0
        : (confirmedPercent / 100).clamp(0.0, .99).toDouble();

class _SkipperDestination extends StatelessWidget {
  final VoidCallback? onPressed;
  const _SkipperDestination({required this.onPressed});

  @override
  Widget build(BuildContext context){
    final theme=Theme.of(context).textTheme;
    final radius=BorderRadius.circular(8);
    return Material(color:_lilacWash,borderRadius:radius,child:InkWell(
      key:const ValueKey('windows-send-skipper'),
      borderRadius:radius,onTap:onPressed,
      child:Semantics(button:true,enabled:onPressed!=null,child:Padding(
        padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),child:Row(children:[
          _StudioIcon(Icons.phone_android,size:22,color:onPressed==null?_secondaryText:_accentInk),
          const SizedBox(width:10),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,
            mainAxisSize:MainAxisSize.min,children:[
              Text(tr('Send to Skipper'),style:theme.titleSmall?.copyWith(fontWeight:FontWeight.w600)),
              const SizedBox(height:3),
              Text(tr('Tap with Android NFC. This PC sends the photo over Bluetooth.'),
                style:theme.bodySmall?.copyWith(color:_secondaryText,height:1.35)),
            ])),
          const SizedBox(width:8),
          _StudioIcon(Directionality.of(context)==TextDirection.rtl?Icons.chevron_left:Icons.chevron_right,size:20),
        ])))));
  }
}

class Review extends StatefulWidget {
  final Uint8List image;
  final String title;
  final bool extra, autoStart, conserveMotion,allowRating;
  final String? hardware;
  final String? completionSummary;
  final Future<void> Function()? onFavorite;
  final Future<bool> Function(BuildContext)? onSaveProfile;
  final Widget? summary;
  final VoidCallback? onLibraryChanged;
  const Review(this.image, this.title,
      {this.allowRating=false,this.summary,this.completionSummary,this.onFavorite,this.onSaveProfile,
      this.extra = true,
      this.autoStart = false,
      this.hardware,
      this.conserveMotion = false,
      this.onLibraryChanged,
      super.key});
  @override
  State<Review> createState() => _ReviewState();
}

class _ReviewState extends State<Review>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  bool locked = false,
      preparing = false,
      done = false,
      attempted = false,
      stopping = false,
      fileActionPending = false;
  bool foreground = true, conserve = false, motionEnabled = true;
  String label = '', log = '';
  String? hardware;
  int percent = -1, epoch = 0, attempt = 0;
  Timer? timer;
  final clock = Stopwatch();
  final cadenceClock=Stopwatch();
  final cadence=OperationCadence();
  TransferPhase? previousPhase;
  bool celebrating = false;
  final frameProbe=_OperationFrameProbe((s)=>_lastTransferFrames=s);
  int cadencePercent=-1;
  Duration? expectedInterval;
  int firstPercent = 0, estimatePercent = -1;
  double? secondsLeft;
  late final reveal = _ConfirmedProgress(this);
  late final sweepClock = _SweepClock(this);
  late final guideSettle=AnimationController(vsync:this,
    duration:const Duration(milliseconds:220),value:1);
  Offset? guideFrom;
  Animation<double> get flow => sweepClock.animation;
  final viewer = TransformationController();
  bool zoomed=false;
  int viewerRevision=0;
  Size? reviewSize;
  void resizeReview(Size size){
    if(size.isEmpty)return;
    final old=reviewSize;
    reviewSize=size;
    if(!zoomed||old==null||old==size)return;
    final scale=viewer.value.getMaxScaleOnAxis();
    final centre=viewer.toScene(old.center(Offset.zero));
    final shift=Offset(size.width*(.5-scale*centre.dx/old.width),
      size.height*(.5-scale*centre.dy/old.height));
    viewerRevision++;
    viewer.value=Matrix4.identity()
      ..translate(shift.dx.clamp(size.width*(1-scale),0.0),
        shift.dy.clamp(size.height*(1-scale),0.0))
      ..scale(scale);
  }
  Offset tapPoint=Offset.zero;
  void zoomChanged(){
    final next=viewer.value.getMaxScaleOnAxis()>1.001;
    if(mounted&&next!=zoomed)setState(()=>zoomed=next);
  }
  void fitReview(){
    if(locked||fileActionPending||!zoomed)return;
    viewerRevision++;
    viewer.value=Matrix4.identity();
  }
  void accessibleZoom(double factor){
    final size=reviewSize;
    if(size==null||!foreground||locked||fileActionPending)return;
    final scale=(viewer.value.getMaxScaleOnAxis()*factor).clamp(1.0,10.0).toDouble();
    final centre=size.center(Offset.zero);
    final shift=centre-viewer.toScene(centre)*scale;
    setState(()=>viewerRevision++);
    viewer.value=Matrix4.identity()
      ..translate(shift.dx.clamp(size.width*(1-scale),0.0),
        shift.dy.clamp(size.height*(1-scale),0.0))
      ..scale(scale);
  }
  void inspectReview(){
    if(locked||fileActionPending)return;
    if(zoomed){fitReview();return;}
    viewer.value=Matrix4.identity()..translate(-tapPoint.dx,-tapPoint.dy)..scale(2.0);
  }
  late final MemoryImage image = MemoryImage(widget.image);

  TransferPhase get phase => transferPhase(
      busy: locked,
      preparing: preparing,
      accepted: done,
      attempted: attempted,
      text: label);
  bool get otherDevice => hardware == 'other';
  bool get progressMotion => foreground && motionEnabled;
  bool get reduced => _visualConserve(conserve);
  bool get animate => progressMotion && !reduced;
  bool get moving =>
      phase == TransferPhase.tap ||
      phase == TransferPhase.detected ||
      phase == TransferPhase.connecting ||
      phase == TransferPhase.preparingTransfer ||
      phase == TransferPhase.confirming;
  bool get connection => _isConnectionPhase(phase);
  Offset guidePosition(TransferPhase at){
    final target=_connectionPhone(at,animate?flow.value:.5);
    return animate&&guideFrom!=null
        ?Offset.lerp(guideFrom!,target,Curves.easeOutCubic.transform(guideSettle.value))!
        :target;
  }
  void syncGuide(){
    final previous=previousPhase;
    if(!animate||!connection||previous==null||!_isConnectionPhase(previous)){
      if(guideFrom!=null){guideFrom=null;guideSettle.value=1;}
      return;
    }
    // After NFC detection, move away once from the last displayed pose.
    // Scan/connect/prepare share the same destination: do not restart or
    // move the phone back towards the frame on subsequent native phases.
    if((previous==TransferPhase.tap)!=(phase==TransferPhase.tap)){
      guideFrom=guidePosition(previous);
      guideSettle.forward(from:0);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    foreground = state == null || state == AppLifecycleState.resumed ||
        state == AppLifecycleState.detached;
    if(!_desktop)viewer.addListener(zoomChanged);
    hardware = widget.hardware;
    conserve = widget.conserveMotion;
    if (widget.autoStart && hardware != null && !otherDevice && !_desktop) {
      locked = true;
      preparing = true;
      attempted = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (hardware == null) {
        unawaited(readFrame(startWhenResolved: widget.autoStart));
      } else if (widget.autoStart && !otherDevice && !_desktop) {
        unawaited(run('send'));
      }
      // Other always waits for an explicit Share tap; no NFC auto-start.
    });
  }

  Future<void> readFrame({bool startWhenResolved = false}) async {
    try {
      final settings =
          await bridge.invokeMapMethod<String, dynamic>('settings');
      if (!mounted || settings == null) return;
      _readMotionSettings(settings);
      setState(() {
        hardware = settings['hardware'] as String?;
        conserve = settings['constrained'] == true ||
            settings['renderBudget'] == 'Power saving';
      });
      syncMotion();
      if (startWhenResolved && hardware != null && !otherDevice && !_desktop && !attempted) {
        unawaited(run('send'));
      }
    } on PlatformException {
      /* Optional presentation metadata. */
    } on MissingPluginException {
      /* Review remains usable with an older host. */
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    motionEnabled = _motionEnabled(context);
    syncMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if(!_desktop&&zoomed&&foreground&&state!=AppLifecycleState.resumed)viewerRevision++;
    setState(() => foreground = state == AppLifecycleState.resumed);
    resetCadence();
    syncMotion();
    if (foreground) unawaited(readFrame());
  }

  void syncMotion() {
    frameProbe.sync(locked&&progressMotion,View.of(context).display.refreshRate,lightweight:reduced);
    sweepClock.sync(animate && moving);
    syncGuide();
    final confirmed = attempted ? transferRevealTarget(phase, percent) : 0.0;
    // Only approach confirmed data, never extrapolate. Span slightly more than
    // the polling interval so consecutive acknowledgements form one motion.
    // A terminal failure retains the last acknowledged extent.
    final target =
        (phase == TransferPhase.failed || phase == TransferPhase.stopped)
            ? math.max(revealTarget, confirmed)
            : confirmed;
    reveal.follow(target,
        animate: progressMotion && phase != TransferPhase.failed && phase != TransferPhase.stopped,
        retime: previousPhase != phase,
        expectedInterval: phase == TransferPhase.sending ? expectedInterval : null);
    revealTarget = target;
    previousPhase = phase;
  }

  double revealTarget = 0;

  void resetCadence(){
    cadence.reset();cadenceClock.stop();cadenceClock.reset();
    cadencePercent=-1;expectedInterval=null;
  }

  void updateCadence(){
    if(phase!=TransferPhase.sending||percent<0||percent>=100){
      resetCadence();return;
    }
    if(cadencePercent<0||percent<cadencePercent){
      resetCadence();cadencePercent=percent;cadenceClock.start();return;
    }
    final delta=percent-cadencePercent;
    if(delta<=0)return;
    cadence.observe(cadenceClock.elapsed,units:delta.toDouble());
    expectedInterval=cadence.estimate(delta.toDouble());
    cadencePercent=percent;cadenceClock.reset();
  }

  void resetEstimate() {
    clock
      ..stop()
      ..reset();
    firstPercent = 0;
    estimatePercent = -1;
    secondsLeft = null;
  }

  void updateEstimate() {
    if (phase != TransferPhase.sending || percent < 0 || percent >= 100) {
      resetEstimate();
      return;
    }
    if (!clock.isRunning) {
      firstPercent = percent;
      clock
        ..reset()
        ..start();
    }
    final delta = percent - firstPercent;
    if (percent == estimatePercent ||
        delta < 4 ||
        clock.elapsedMilliseconds < 800) return;
    final predicted=cadence.samples>=2?cadence.estimate((100-percent).toDouble()):null;
    final remaining = predicted==null
        ? clock.elapsedMilliseconds * (100 - percent) / (1000 * delta)
        : predicted.inMicroseconds/1e6;
    secondsLeft =
        secondsLeft == null ? remaining : .7 * secondsLeft! + .3 * remaining;
    estimatePercent = percent;
  }

  String? get eta {
    final seconds = secondsLeft?.ceil();
    if (seconds == null) return null;
    return seconds < 60
        ? '$seconds ${tr("s left")}'
        : '${(seconds / 60).ceil()} ${tr("min left")}';
  }

  String get statusLabel => switch (phase) {
        TransferPhase.preparing => 'Preparing…',
        TransferPhase.tap =>
          label.startsWith('Lift') ? label : 'Tap your frame',
        TransferPhase.detected => 'Frame detected',
        TransferPhase.connecting => 'Connecting',
        TransferPhase.preparingTransfer => 'Preparing transfer',
        TransferPhase.confirming => 'Finishing transfer',
        TransferPhase.accepted => _desktop?'Photo saved':'Photo sent',
        _ => label,
      };

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    frameProbe.stop();
    clock.stop();
    cadenceClock.stop();
    reveal.dispose();
    sweepClock.dispose();
    guideSettle.dispose();
    viewer.removeListener(zoomChanged);
    viewer.dispose();
    super.dispose();
  }

  Future<void> run(String action) async {
    if (_desktop || action == 'send' && (otherDevice || fileActionPending)) return;
    timer?.cancel();
    final id = ++epoch;
    if (action == 'send') {
      resetEstimate();
      resetCadence();previousPhase=null;celebrating=false;
      reveal.reset();
      revealTarget = 0;
      viewer.value = Matrix4.identity();
      setState(() {
        attempt++;
        attempted = true;
        locked = true;
        preparing = true;
        done = false;
        percent = -1;
        label = 'Preparing…';
        log = '';
      });
      if ((!widget.autoStart || attempt > 1) && _motionEnabled(context)) _studioHaptic();
      syncMotion();
    } else if (action == 'stop') {
      setState(() => stopping = true);
    }
    try {
      final state = (await bridge.invokeMethod<Map>(action, widget.extra))!;
      if (!mounted || id != epoch) return;
      final wasDone = done;
      final nextBusy = state['busy'] == true,
          nextDone = state['accepted'] == true;
      final nextLabel = state['text'] as String,
          nextLog = state['log'] as String;
      final reported = state['percent'] as int;
      // Terminal errors use -1; retain the last confirmed progress instead.
      final nextPercent =
          reported >= 0 ? reported.clamp(0, 100).toInt() : percent;
      if (preparing ||
          stopping ||
          locked != nextBusy ||
          done != nextDone ||
          label != nextLabel ||
          percent != nextPercent) {
        setState(() {
          locked = nextBusy;
          preparing = false;
          stopping = false;
          done = nextDone;
          celebrating = nextDone && !wasDone && foreground && _operationArtworkEnabled(context);
          label = nextLabel;
          log = nextLog;
          percent = nextPercent;
          updateCadence();
          updateEstimate();
        });
        syncMotion();
      } else {
        // Diagnostic text is not visible during transfer, so log-only replies
        // must not rebuild the full artwork and presentation every poll.
        log=nextLog;
      }
      if (done && !wasDone) {
        widget.onLibraryChanged?.call();
        if(mounted && _motionEnabled(context)) _studioHaptic(impact:true);
      }
      if (locked) {
        // The native transport publishes the tap phase before it reads a tag.
        // Arm only after Flutter has actually drawn the instruction, never
        // during preparation or behind a different route.
        if (phase == TransferPhase.tap && state['nfcArmed'] == false) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || id != epoch || !foreground || !locked ||
                phase != TransferPhase.tap ||
                ModalRoute.of(context)?.isCurrent != true) return;
            unawaited(run('armNfc'));
          });
          WidgetsBinding.instance.ensureVisualUpdate();
        }
        timer = Timer(const Duration(milliseconds: 180), () => run('progress'));
      }
    } catch (e) {
      if (!mounted || id != epoch) return;
      setState(() {
        locked = false;
        preparing = false;
        stopping = false;
        done = false;
        resetEstimate();resetCadence();
        label = e.toString();
        log = log.isEmpty ? label : '$log\n$label';
      });
      syncMotion();
    }
  }

  Future<void> sharePhoto() async {
    if (locked || fileActionPending) return;
    setState(() => fileActionPending = true);
    try {
      if (await bridge.invokeMethod<bool>('sharePhoto', widget.extra) != true) {
        if (mounted) notice(context, tr('Could not share image. Try again.'));
      }
    } catch (_) {
      if (mounted) notice(context, tr('Could not share image. Try again.'));
    } finally {
      if (mounted) setState(() => fileActionPending = false);
    }
  }

  Widget shareAction() {
    final action = fileActionPending ? null : sharePhoto;
    final wide = MediaQuery.sizeOf(context).width >= 370 &&
        MediaQuery.textScalerOf(context).scale(14) <= 18;
    if (wide) {
      return Tooltip(message: tr('Share image'), child: TextButton.icon(
        key: const ValueKey('transfer-share'),
        style: TextButton.styleFrom(minimumSize: const Size(48,48)),
        onPressed: action, icon: const _StudioIcon(Icons.share_outlined),
        label: Text(tr('Share')),
      ));
    }
    return IconButton(key: const ValueKey('transfer-share'),
      tooltip: tr('Share image'), onPressed: action,
      icon: const _StudioIcon(Icons.share_outlined));
  }

  Future<void> save(String action,{Future<dynamic>? menuExit}) async {
    if (locked || fileActionPending) return;
    // Save and export need the same stable approved image as Share. In
    // particular the Android document picker can return much later.
    final ticket=epoch;
    bool current()=>mounted&&foreground&&!locked&&ticket==epoch&&ModalRoute.isCurrentOf(context)==true;
    setState(() => fileActionPending = true);
    try {
      // The native chooser or diagnostics sheet must not arrive on top of
      // the departing menu. An explicit Favourite save needs no new route.
      if(action!='star'){
        await menuExit;
        if(!current())return;
      }
      if(action=='log'){
        if(log.isEmpty)return;
        ModalRoute<dynamic>? route;
        await _adaptiveTool<void>(
          context:context,showDragHandle:true,
          sheetAnimationStyle:reduced?AnimationStyle.noAnimation:_sheetMotion(context),
          builder:(ctx){
            route=ModalRoute.of(ctx);
            return SafeArea(child:SingleChildScrollView(
              padding:const EdgeInsets.all(20),
              child:SelectableText(_lastTransferFrames.isEmpty?log:'$log\n\n$_lastTransferFrames')));
          });
        await route?.completed;
        return;
      }
      if (await bridge.invokeMethod(action, widget.extra) == true) {
        if (action == 'star') widget.onLibraryChanged?.call();
        final result=_desktop&&action=='export'
          ?await DesktopNotifications.exportCompleted(currentLanguage.code)
          :DesktopNotificationStatus.disabled;
        if (mounted&&DesktopNotifications.needsLocalNotice(result)) {
          notice(context,tr(action == 'star' ? 'Saved to Favourites' : 'PNG exported'));
        }
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => fileActionPending = false);
    }
  }

  Color get statusColor => phase == TransferPhase.failed
      ? Theme.of(context).colorScheme.error
      : phase == TransferPhase.accepted
          ? _transferSuccess
          : _accentInk;

  Widget status() {
    final theme = Theme.of(context).textTheme;
    final detail = _desktop&&done?'The PNG was saved to your computer.':phase == TransferPhase.tap
        ? (label.startsWith('Lift')
            ? null
            : 'Hold the back of your phone against the NFC mark until the app confirms the tap.')
        : connection
            ? 'Move your phone away from the NFC corner'
            : phase == TransferPhase.accepted
                ? (widget.title.startsWith('Calibration chart')
                    ? 'Wait for the refresh, then return to Calibration to photograph the chart.'
                    : 'Your frame is refreshing.')
                : phase == TransferPhase.failed
                    ? 'Check Bluetooth and NFC, then send again with a fresh tap.'
                    : phase == TransferPhase.stopped
                        ? 'You can send this photo again.'
                        : phase == TransferPhase.confirming
                            ? 'Waiting for frame confirmation'
                            : null;
    final visiblePercent = math.min(percent, 99);
    final hasProgress = percent >= 0 &&
        (phase == TransferPhase.sending || phase == TransferPhase.failed);
    Widget heading() => Semantics(
        header: !_desktop,liveRegion: true,
        child: Text(tr(statusLabel),
            style: theme.titleMedium?.copyWith(
                color:
                    phase == TransferPhase.failed ? statusColor : _primaryText,
                fontWeight: FontWeight.w700)));
    Widget description() => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              heading(),
              if (detail != null) ...[
                const SizedBox(height: 4),
                Text(tr(detail), style: theme.bodySmall),
              ],
            ]);
    Widget content;
    if (connection) {
      content = Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          SizedBox(
              width: 100,
              height: 60,
              child: FittedBox(
                  fit: BoxFit.contain,
                  child: RepaintBoundary(
                      child: CustomPaint(
                          size: const Size(154, 78),
                          painter: _ConnectionGuide(flow, guideSettle, guideFrom, phase, _accentInk,
                              _secondaryText, surface, animate))))),
          const SizedBox(width: 10),
          Expanded(child: description()),
        ]),
        if (phase == TransferPhase.tap) ...[
          const SizedBox(height: 8),
          Text(tr('Waiting for NFC'),
              style: theme.bodySmall?.copyWith(color: _accentInk)),
        ],
      ]);
    } else if (hasProgress) {
      content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            heading(),
            const SizedBox(height: 6),
            LayoutBuilder(builder:(context,box){
              final progressLabel = Semantics(
                  excludeSemantics: !_desktop,
                  label: tr('Transfer progress'),
                  value: '$visiblePercent%',
                  child: _OperationPercent(
                      progress: reveal.animation, maximum: 99, textAlign: TextAlign.start,
                      textKey: const ValueKey('transfer-percent'),
                      style: theme.headlineSmall?.copyWith(
                          fontSize: 30,
                          fontFeatures: const [
                            ui.FontFeature.tabularFigures()
                          ])));
              if(eta==null || phase!=TransferPhase.sending)return progressLabel;
              final remaining=Text('${tr("About")} $eta',
                  textAlign:TextAlign.end,style:theme.bodySmall);
              if(!_desktop && box.maxWidth<MediaQuery.textScalerOf(context).scale(16)*16){
                return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  progressLabel,const SizedBox(height:4),remaining,
                ]);
              }
              return Row(children:[progressLabel,const SizedBox(width:12),
                Expanded(child:remaining)]);
            }),
            const SizedBox(height: 8),
            OperationProgressBar(progress: reveal.animation, color: statusColor,
                track: _hairline),
            if (phase == TransferPhase.failed && detail != null) ...[
              const SizedBox(height: 6),
              Text(tr(detail), style: theme.bodySmall),
            ],
          ]);
    } else {
      Widget? icon;
      if (phase == TransferPhase.accepted) {
        icon = _OperationCheck(color: statusColor, animate: animate, size: 42);
      } else if (phase == TransferPhase.confirming ||
          phase == TransferPhase.preparing) {
        icon = SizedBox.square(
            dimension: 42,
            child: RepaintBoundary(
                child: CustomPaint(
                    painter: _ConfirmationPulse(flow, statusColor,
                        animate && phase == TransferPhase.confirming))));
      } else if (phase == TransferPhase.failed ||
          phase == TransferPhase.stopped) {
        icon = _StudioIcon(
            phase == TransferPhase.failed
                ? Icons.error_outline
                : Icons.stop_circle_outlined,
            color: statusColor,
            size: 36);
      }
      content = Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          if (icon != null) ...[icon, const SizedBox(width: 12)],
          Expanded(child: description()),
        ]),
        if (phase == TransferPhase.confirming) ...[
          const SizedBox(height: 10),
          Text(tr('All image data sent'),
              style: theme.bodySmall?.copyWith(color: _accentInk)),
        ],
      ]);
    }
    return KeyedSubtree(key: const ValueKey('transfer-status'), child: content);
  }

  Widget artwork()=>_desktop?reviewViewer():LayoutBuilder(builder:(_,box){
    resizeReview(box.biggest);
    return reviewViewer();
  });
  Widget reviewViewer(){
    final view=InteractiveViewer(
      key:_desktop?null:ValueKey(viewerRevision),
      transformationController: viewer,
      maxScale: 10,
      panEnabled: !locked&&(_desktop||foreground&&!fileActionPending),
      scaleEnabled: !locked&&(_desktop||foreground&&!fileActionPending),
      child: RepaintBoundary(
          child: Image(
              key: const ValueKey('transfer-artwork'),
              image: image,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              semanticLabel: tr('Rendered preview'))));
    if(_desktop)return view;
    return Semantics(key:const ValueKey('review-zoom-actions'),
      container:true,excludeSemantics:true,image:true,label:tr('Rendered preview'),
      customSemanticsActions:foreground&&!locked&&!fileActionPending?{
        semantics.CustomSemanticsAction(label:tr('Zoom in')):()=>accessibleZoom(2),
        if(zoomed)semantics.CustomSemanticsAction(label:tr('Zoom out')):()=>accessibleZoom(.5),
        if(zoomed)semantics.CustomSemanticsAction(label:tr('Reset zoom')):fitReview,
      }:null,
      child:GestureDetector(excludeFromSemantics:true,
        onDoubleTapDown:locked||fileActionPending?null:(details)=>tapPoint=details.localPosition,
        onDoubleTap:locked||fileActionPending?null:inspectReview,child:view));
  }

  bool favorited=false, profileSaved=false,rated=false;
  Future<void> rateResult()async{
    if(fileActionPending||rated||!done||!foreground||ModalRoute.isCurrentOf(context)!=true)return;
    final frame=hardware;
    setState(()=>fileActionPending=true);
    try{
      final rating=await _chooseFrameRating(context,conserveMotion:reduced);
      if(!mounted||rating==null)return;
      // A chosen rating is an explicit action even if the app goes inactive
      // during the short exit. Persist it, but don't surface stale messages.
      final name=await bridge.invokeMethod<String>('ratingTarget');
      final ok=name!=null&&await bridge.invokeMethod<bool>('frameFeedback',{'name':name,'frame':frame,'rating':rating})==true;
      if(mounted){
        rated=ok;
        if(foreground&&ModalRoute.isCurrentOf(context)==true)notice(context,tr(ok?'Saved':'Could not save preferences'));
      }
    }catch(e){if(mounted&&foreground&&ModalRoute.isCurrentOf(context)==true)notice(context,e);}
    finally{if(mounted)setState(()=>fileActionPending=false);}
  }

  Future<void> keepTransfer(bool favorite)async{
    if(fileActionPending||!done||(favorite?favorited:profileSaved))return;
    setState(()=>fileActionPending=true);
    try{
      if(favorite){
        await widget.onFavorite!();
        favorited=true;
        widget.onLibraryChanged?.call();
      }else{
        profileSaved=await widget.onSaveProfile!(context);
      }
    }catch(e){
      if(mounted)notice(context,e);
    }finally{
      if(mounted)setState(()=>fileActionPending=false);
    }
  }

  Widget completionActions(){
    Widget button(bool favorite){
      final saved=favorite?favorited:profileSaved;
      return OutlinedButton(
        style:_desktop?null:OutlinedButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:6,vertical:6),
          textStyle:_transferKeepLabel(context),
          minimumSize:const Size(0,48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
        onPressed:fileActionPending||saved?null:()=>keepTransfer(favorite),
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          _StudioIcon(favorite?(saved?Icons.favorite:Icons.favorite_border):
            (saved?Icons.check:Icons.bookmark_add_outlined),size:18,color:saved?_transferSuccess:null),
          Text(tr(favorite?(saved?'Added to Favorites':'Add to Favorites'):
            (saved?'Profile saved':'Save as Profile')),textAlign:TextAlign.center)
        ]));
    }
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      status(),
      if(widget.completionSummary!=null)
        Text(widget.completionSummary!,style:Theme.of(context).textTheme.bodySmall,textAlign:TextAlign.center),
      SizedBox(height:_desktop?_gap:6),
      IntrinsicHeight(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,
        children:[Expanded(child:button(true)),const SizedBox(width:8),Expanded(child:button(false))]))
    ]);
  }

  Widget dockContent() {
    if(done&&widget.onFavorite!=null&&widget.onSaveProfile!=null)return completionActions();
    final content = attempted
        ? status()
        : ExcludeFocus(
            excluding: fileActionPending,
            child: AbsorbPointer(
              // Like Back and Send, the editable summary must wait until
              // native save, export or share preparation has completed.
              absorbing: fileActionPending,
              child: widget.summary ??
                  Semantics(header:!_desktop,child:Text(tr('Final render ready'),
                      style: Theme.of(context).textTheme.titleMedium)),
            ));
    // Preparing and NFC instructions must be readable immediately, even
    // when the first native reply arrives before the entrance completes.
    // The dock border, guide and acceptance check carry the motion instead.
    if(attempted)return content;
    return _OperationFade(key: const ValueKey('transfer-preview'),
        animate: animate,child: !_desktop||widget.extra?content:
          Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            _SkipperDestination(onPressed:fileActionPending?null:()=>showPhoneTap(context,conserveMotion:reduced)),
            const SizedBox(height:_gap),
            content,
          ]));
  }

  Future<void> saveDesktop() async {
    if(fileActionPending||done)return;
    setState(()=>fileActionPending=true);
    try{
      if(await bridge.invokeMethod<bool>('export',widget.extra)==true&&mounted){
        setState((){done=true;attempted=true;percent=100;label='Photo saved';});
        widget.onLibraryChanged?.call();
        // The persistent completion state remains authoritative; the OS
        // may additionally notify only if the application is inactive.
        if(_desktop)unawaited(DesktopNotifications.exportCompleted(currentLanguage.code));
      }
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>fileActionPending=false);}
  }

  Widget transferAction() {
    // Keep one stable, full-width control. While sending the action is
    // secondary and outlined; Send, Retry and Done remain the primary action.
    const shape = StadiumBorder();
    const inset = EdgeInsets.symmetric(horizontal: 16, vertical: 12);
    if (_desktop) {
      return FilledButton.icon(key:const ValueKey('transfer-primary'),
        style:_desktopSaveStyle(),
        icon:_StudioIcon(done?Icons.check_rounded:Icons.save_alt_rounded,size:20),
        onPressed:fileActionPending?null:done?()=>Navigator.pop(context,true):saveDesktop,
        label:Text(tr(done?'Done':fileActionPending?'Preparing…':'Save to file')));
    }
    if (locked && !done) {
      final waiting = preparing || stopping;
      return OutlinedButton.icon(
        key: const ValueKey('transfer-stop'),
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 56),
            shape: shape,
            padding: inset,
            foregroundColor: _secondaryText,
            side: BorderSide(color: _hairline),
            textStyle: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
        onPressed: waiting ? null : () => run('stop'),
        icon:
            _StudioIcon(preparing ? Icons.hourglass_top_rounded : Icons.close_rounded),
        label: Text(
            tr(preparing
                ? 'Preparing…'
                : stopping
                    ? 'Stopping…'
                    : 'Stop transfer'),
            textAlign: TextAlign.center),
      );
    }
    if (otherDevice && !done) {
      return FilledButton.icon(
        key: const ValueKey('transfer-primary'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0,56), shape: shape, padding: inset),
        icon: _StudioIcon(fileActionPending ? Icons.hourglass_top_rounded : Icons.share_outlined),
        onPressed: fileActionPending ? null : sharePhoto,
        label: Text(tr(fileActionPending ? 'Preparing…' : 'Share image'),
          textAlign: TextAlign.center),
      );
    }
    final stopped = phase == TransferPhase.stopped;
    return FilledButton.icon(
      key: const ValueKey('transfer-primary'),
      style: FilledButton.styleFrom(
          minimumSize: const Size(0, 56), shape: shape, padding: inset),
      icon: _StudioIcon(done
          ? Icons.check_rounded
          : attempted && !stopped
              ? Icons.refresh_rounded
              : Icons.nfc_outlined),
      onPressed: fileActionPending ? null : done ? () => Navigator.pop(context, true) : () => run('send'),
      label: Text(
          done
              ? tr('Done')
              : stopped
                  ? tr('Send again')
                  : attempted
                      ? tr('Retry')
                      : _sendToFrame(hardware),
          textAlign: TextAlign.center),
    );
  }

  @override
  Widget build(BuildContext context) => _toolKeys(PopScope(
      canPop: !locked && !fileActionPending && !zoomed,
      onPopInvokedWithResult:(didPop,_){if(!didPop&&zoomed)fitReview();},
      child: Scaffold(
          backgroundColor: locked && !done && !_light && !highContrast
              ? const Color(0xff050609) : null,
          appBar: AppBar(
              automaticallyImplyLeading: !locked,
              // The Back action disappears when transfer owns the route.
              // Keep its original title inset rather than jumping the title
              // across the toolbar; no hidden action remains interactive.
              leading: locked && (ModalRoute.of(context)?.impliesAppBarDismissal ?? false)
                  ? const SizedBox.shrink() : null,
              centerTitle:_desktop?false:null,
              toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,
              title: Text(done
                  ? tr(_desktop?'Saved photo':'Sent photo')
                  : widget.title == 'Review photo'
                      ? tr(_desktop&&!widget.extra?'Review photo':_desktop?'Save photo':otherDevice ? 'Share photo' : 'Send photo')
                      : tr(widget.title)),
              actions: [
                if(done&&widget.allowRating)IconButton(tooltip:tr('Rate frame result'),onPressed:fileActionPending||rated?null:rateResult,
                  icon:_StudioIcon(rated?Icons.check:Icons.rate_review_outlined)),
                if (!locked && !otherDevice && !_desktop) shareAction(),
                if (_desktop && done && !locked && !widget.extra) IconButton(
                  tooltip:tr('Send to Skipper via phone NFC'),
                  onPressed:fileActionPending?null:()=>showPhoneTap(context,conserveMotion:reduced),
                  icon:const _StudioIcon(Icons.send_outlined)),
                if (!locked)
                  _PhotoActionMenu(enabled:!fileActionPending,conserveMotion:reduced,
                    items:[
                      if(!done||widget.onFavorite==null)('star','Save to Favourites'),
                      ('export','Export PNG'),
                      if(log.isNotEmpty)('log','Transfer diagnostics'),
                    ],
                    onSelected:(action,exit)=>unawaited(save(action,menuExit:exit))),
              ]),
          body: SafeArea(
              child: _GalleryTransferStage(
                  hardware: hardware,
                  caption: _desktop || otherDevice ? 'Final image preview' : 'Final frame preview',
                  reserveCompletion: (!otherDevice||_desktop) && widget.onFavorite!=null && widget.onSaveProfile!=null,
                  completionSummary: widget.completionSummary,
                  // Keep the artwork reserve, but fit native status and progress
                  // closely around their actual content and the action.
                  snugDock: _desktop || attempted || done || widget.summary == null,
                  artwork: artwork(),
                  spotlight: locked && !done,
                  animateSpotlight: animate,
                  frameLight: NeonFrame(
                      key: ValueKey('transfer-frame-effect-$attempt'),
                      active: locked || celebrating,
                      complete: done,
                      animate: foreground && _operationArtworkEnabled(context) &&
                          TickerMode.of(context),
                      waitingForTap: phase == TransferPhase.tap,
                      showTrail: phase == TransferPhase.sending ||
                          phase == TransferPhase.confirming,
                      lightweight: reduced,
                      onFinish: () {
                        if (mounted && celebrating) setState(() => celebrating = false);
                      }),
                  content: dockContent(),
                  action: transferAction())))),{
        const SingleActivator(LogicalKeyboardKey.keyS,control:true):(){
          if(!locked&&foreground&&ModalRoute.isCurrentOf(context)==true)saveDesktop();
        },
      });
}

String _sendToFrame(String? hardware) =>
    _desktop?tr('Save to file'):hardware == 'other' ? tr('Share image') :
    hardware != null && _frames.containsKey(hardware)
        ? '${tr("Send to")} ${hardware == "ringlet" ? "Ringlet" : "Skipper"}'
        : tr('Send to frame');

Color get _transferSuccess => highContrast
    ? _primaryText
    : _light
        ? const Color(0xff226d45)
        : const Color(0xffa8e6bd);

/// Shared, fixed artwork geometry for the editor's ready screen and every
/// native transfer phase. The details scroll independently on small displays,
/// while the full-width action remains within reach.
class _GalleryTransferStage extends StatelessWidget {
  final String? hardware;
  final Widget artwork, content, action;
  final Widget? frameLight;
  final bool spotlight, animateSpotlight;
  final bool reserveCompletion,snugDock;
  final String? completionSummary;
  final String caption;
  const _GalleryTransferStage(
      {required this.hardware,
      required this.artwork,
      required this.content,
      required this.action,
      this.frameLight,
      this.spotlight = false,
      this.animateSpotlight = true,
      this.reserveCompletion=false,
      this.snugDock=false,
      this.completionSummary,
      this.caption = 'Final frame preview'});

  static const bezel = 7.0;
  Widget hardwareBadge(BuildContext context) => Center(
            child: DecoratedBox(
                decoration: BoxDecoration(
                    color: surface,
                    borderRadius:BorderRadius.circular(_desktop?8:30),
                    border: Border.all(color: _hairline)),
                child: Padding(
                    padding:_desktop?const EdgeInsets.symmetric(horizontal:10,vertical:4):
                        const EdgeInsets.symmetric(horizontal:14,vertical:7),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      _StudioIcon(Icons.crop_portrait, size: 17, color: _accentInk),
                      const SizedBox(width: 7),
                      Flexible(
                          child: Text(
                              _desktop?'PNG · 1200 × 1600':hardware == 'other' ? tr('Other') : _frames[hardware] ?? tr('Reflection Frame'),
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center)),
                    ]))));

  Widget artworkCaption(BuildContext context) => Text(tr(caption),
      style: Theme.of(context).textTheme.bodySmall,
      textAlign: TextAlign.center);

  Widget frame(BuildContext context, {bool compact = false}) => Column(children: [
        if (!compact) ...[
          hardwareBadge(context),
          const SizedBox(height:_gap),
        ],
        Expanded(
            child: _OperationRoom(active: spotlight, animate: animateSpotlight,
              child: Container(
                key:_desktop?null:const ValueKey('review-artwork-mat'),
                color:_desktop?null:spotlight?Colors.transparent:_androidArtworkMat,
                alignment:Alignment.center,
                child: AspectRatio(
                    aspectRatio: .75,
                    child: Stack(fit: StackFit.expand,
                      clipBehavior: Clip.none, children: [
                      // Ease the bezel with the dock as the room dims,
                      // without animating the artwork or delaying transfer.
                      AnimatedContainer(
                          duration: animateSpotlight && !highContrast
                              ? const Duration(milliseconds: _Motion.phase) : Duration.zero,
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                              color: spotlight && !highContrast
                                  ? const Color(0xff171923) : surface,
                              borderRadius: BorderRadius.circular(NeonFramePainter.cornerRadius),
                              border: Border.all(color: spotlight && !highContrast
                                  ? accent.withAlpha(44) : _hairline))),
                      Padding(
                          padding: const EdgeInsets.all(bezel),
                          child: Center(
                              child: AspectRatio(
                                  aspectRatio: .75,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(NeonFramePainter.cornerRadius-bezel),
                                    child: artwork)))),
                      if (frameLight != null) frameLight!,
                    ]))))),
        if (!compact) ...[
          SizedBox(height:_desktop?6:8),
          artworkCaption(context),
        ],
      ]);

  BoxDecoration dockDecoration({bool highlight = true}) => BoxDecoration(
      color: surface,
      borderRadius:BorderRadius.circular(_desktop?10:24),
      border: Border.all(color: highlight && spotlight && !highContrast
          ? Color.lerp(_hairline, _accentInk, .24)! : _hairline));

  // Animate the existing surface, never the instructions or controls. The
  // border settles without shifting the artwork or postponing native work.
  Widget dockPanel({Key? key, required Widget child}) => AnimatedContainer(
      key: key,
      duration: animateSpotlight && !highContrast
          ? const Duration(milliseconds: _Motion.phase) : Duration.zero,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(12),
      decoration: dockDecoration(), child: child);

  Widget details(BuildContext context, bool compact) => compact
      ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          content,
          const SizedBox(height: 8),
          artworkCaption(context),
          const SizedBox(height: 8),
          hardwareBadge(context),
        ])
      : content;

  Widget dock(BuildContext context, {bool compact = false,bool snug=false,bool desktopRail=false}) {
    final scroll=SingleChildScrollView(key:_desktop?null:ValueKey(spotlight),child:SizedBox(width:double.infinity,
      child:details(context,compact)));
    final panel=dockPanel(key:const ValueKey('gallery-transfer-dock'),
      child:Column(mainAxisSize:snug?MainAxisSize.min:MainAxisSize.max,
        crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          if(snug)Flexible(child:scroll)else Expanded(child:Align(alignment:Alignment.topCenter,child:scroll)),
          const SizedBox(height:8),action,
        ]));
    // Keep the shared artwork rectangle through the transfer phases, but do
    // not stretch the status and action apart just to fill its reserve.
    // Keep the same animated surface mounted as the dock changes height.
    // Otherwise its border starts
    // directly at the new colour rather than easing with the frame.
    return Align(alignment:desktopRail?Alignment.topCenter:
      _desktop&&snug?Alignment.center:Alignment.bottomCenter,child:panel);
  }

  double completionHeight(BuildContext context,double width){
    final theme=Theme.of(context).textTheme;
    double textHeight(String text,TextStyle? style,double available){
      final painter=TextPainter(text:TextSpan(text:text,style:style),
        textScaler:MediaQuery.textScalerOf(context),textDirection:Directionality.of(context))
        ..layout(maxWidth:math.max(1,available));
      final height=painter.height;painter.dispose();return height;
    }
    // Reserve for the longest of the initial and acknowledged action labels
    // before entering the transfer, so success cannot clip or jump the frame.
    final inside=width-26; // 12dp padding and 1dp border on both sides.
    final status=math.max(42.0,
      textHeight(tr('Photo sent'),theme.titleMedium?.copyWith(fontWeight:FontWeight.w700),inside-54)+4+
      textHeight(tr('Your frame is refreshing.'),theme.bodySmall,inside-54));
    final summary=completionSummary==null?0.0:textHeight(completionSummary!,theme.bodySmall,inside);
    final labels=['Add to Favorites','Added to Favorites','Save as Profile','Profile saved'];
    final buttonText=labels.map((s)=>textHeight(tr(s),_transferKeepLabel(context),(inside-8)/2-12))
      .reduce(math.max);
    final buttons=math.max(48.0,18+12+buttonText);
    final primary=math.max(56.0,textHeight(tr('Done'),theme.labelLarge,inside-64)+24);
    return 26+status+summary+6+buttons+8+primary+2;
  }

  // In a short, narrow viewport even the action can wrap to several lines
  // at large text sizes. Give the remaining space to a single scroll view
  // so both the artwork and all details can be reached, and keep Send fixed.
  Widget compactStage(BuildContext context, double frameHeight) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(height: math.max(100.0, frameHeight),
                child: frame(context, compact: true)),
            const SizedBox(height: 8),
            dockPanel(child: details(context, true)),
          ],
        ))),
        const SizedBox(height: 8),
        Container(key: const ValueKey('gallery-transfer-dock'),
            padding: const EdgeInsets.all(12),
            decoration: dockDecoration(highlight: false), child: action),
      ]);

  @override
  Widget build(BuildContext context) => Padding(
      padding:_desktop?const EdgeInsets.fromLTRB(12,4,12,12):const EdgeInsets.fromLTRB(16,4,16,12),
      child: LayoutBuilder(builder: (_, box) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final wide = box.maxWidth >= 580 && (box.maxWidth > box.maxHeight || (_desktop && box.maxWidth >= 840));
        // Fixed across stages, adaptive to the viewport and accessibility
        // text size. In a short window the artwork's metadata must scroll
        // with the other details, rather than consume the image's space.
        final standard=(_desktop?324.0:200.0)+math.max(0.0,scale-1)*90;
        final desired=reserveCompletion&&!wide?math.max(standard,completionHeight(context,box.maxWidth)):standard;
        final height=math.min(desired,box.maxHeight*.57);
        final frameHeight = wide ? box.maxHeight : box.maxHeight - height - 12;
        final compact = frameHeight < 104 + scale * 100 ||
            (!wide&&reserveCompletion&&desired>height+.1);
        if (wide) {
          return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: frame(context, compact: compact)),
            SizedBox(width:_desktop?_WinSpace.panel:16),
            SizedBox(width: math.min(box.maxWidth * .48, 380),
                child: dock(context, compact: compact, snug: snugDock,desktopRail:_desktop)),
          ]);
        }
        if (compact) return compactStage(context, frameHeight);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: frame(context)),
              const SizedBox(height: 12),
              SizedBox(height:height,child:dock(context,snug:snugDock)),
            ]);
      }));
}

class _ConfirmationPulse extends CustomPainter {
  final Animation<double> flow;
  final Color color;
  final bool animate;
  _ConfirmationPulse(this.flow, this.color, this.animate)
      : super(repaint: animate ? flow : null);
  @override
  void paint(Canvas canvas, Size size) {
    _paintWings(canvas,size,color,animate ? .77+.23*math.cos(flow.value*2*math.pi) : 1);
    canvas.drawArc(
        (Offset.zero & size).deflate(11),
        animate ? flow.value * 2 * math.pi : -.5 * math.pi,
        1.45 * math.pi,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_ConfirmationPulse old) =>
      color != old.color || flow != old.flow || animate != old.animate;
}

bool _isConnectionPhase(TransferPhase phase)=>phase==TransferPhase.tap||
    phase==TransferPhase.detected||phase==TransferPhase.connecting||phase==TransferPhase.preparingTransfer;

Offset _connectionPhone(TransferPhase phase,double t){
  if(phase!=TransferPhase.tap)return const Offset(109,23);
  final approach=.5-.5*math.cos(2*math.pi*t);
  return Offset(109-39*approach,18-8*approach);
}

// The NFC mark is schematic (physical corner locations vary with orientation).
// No hardware-specific position is asserted for the unverified Ringlet.
class _ConnectionGuide extends CustomPainter {
  final Animation<double> flow,settle;
  final Offset? from;
  final TransferPhase phase;
  final Color accentColor, ink, background;
  final bool animate;
  _ConnectionGuide(this.flow,this.settle,this.from,this.phase,this.accentColor,this.ink,
      this.background,this.animate)
      :super(repaint:animate?Listenable.merge([flow,settle]):null);
  @override
  void paint(Canvas canvas, Size size) {
    final tap = phase == TransferPhase.tap;
    final t = animate ? flow.value : .5;
    final frame = RRect.fromRectAndRadius(
        const Rect.fromLTWH(15, 5, 52, 68), const Radius.circular(6));
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(frame, stroke);
    const contact = Offset(61, 13);
    if (tap) {
      canvas.drawCircle(contact, 4, Paint()..color = accentColor);
      for (int i = 0; i < 2; i++) {
        final wave = (t + i * .5) % 1;
        canvas.drawCircle(
            contact,
            5 + wave * 12,
            Paint()
              ..color =
                  accentColor.withOpacity(math.sin(wave * math.pi) * (1 - wave))
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5);
      }
    }
    final target=_connectionPhone(phase,t);
    final position=animate&&from!=null
        ?Offset.lerp(from!,target,Curves.easeOutCubic.transform(settle.value))!
        :target;
    final phoneX=position.dx;
    final phone = RRect.fromRectAndRadius(
        Rect.fromLTWH(phoneX, position.dy, 26, 45),
        const Radius.circular(5));
    canvas.drawRRect(phone, Paint()..color = background);
    canvas.drawRRect(phone, stroke..color = accentColor);
    canvas.drawLine(Offset(phoneX + 8, phone.bottom - 5),
        Offset(phoneX + 18, phone.bottom - 5), stroke);
    if (!tap) {
      for (int i = 0; i < 3; i++) {
        final step = (t + i / 3) % 1;
        final p =
            Offset.lerp(Offset(phoneX - 5, 43), const Offset(69, 43), step)!;
        canvas.drawCircle(p, 2.5,
            Paint()..color = accentColor.withOpacity(math.sin(step * math.pi)));
      }
    }
  }

  @override
  bool shouldRepaint(_ConnectionGuide old) =>
      phase != old.phase ||
      flow != old.flow ||
      settle != old.settle || from != old.from ||
      accentColor != old.accentColor ||
      ink != old.ink ||
      background != old.background ||
      animate != old.animate;
}


