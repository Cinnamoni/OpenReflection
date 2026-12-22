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

class Review extends StatefulWidget {
  final Uint8List image;
  final String title;
  final bool extra, autoStart, conserveMotion;
  final String? hardware;
  final Widget? summary;
  final VoidCallback? onLibraryChanged;
  const Review(this.image, this.title,
      {this.summary,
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
      sharing = false;
  bool foreground = true, conserve = false, motionEnabled = true;
  String label = '', log = '';
  String? hardware;
  int percent = -1, epoch = 0, attempt = 0;
  Timer? timer;
  final clock = Stopwatch();
  final cadenceClock=Stopwatch();
  final cadence=OperationCadence();
  late final _SteadyEdge edge=_SteadyEdge(this);
  int edgeReported=-1;
  TransferPhase? edgePhase;
  final outlineGeometry=_OperationOutlineGeometry();
  final frameProbe=_OperationFrameProbe((s)=>_lastTransferFrames=s);
  int cadencePercent=-1;
  Duration? expectedInterval;
  int firstPercent = 0, estimatePercent = -1;
  double? secondsLeft;
  late final AnimationController reveal = AnimationController(vsync: this);
  late final AnimationController flow = AnimationController(
      vsync: this, duration: const Duration(milliseconds: _Motion.flow));
  final viewer = TransformationController();
  late final MemoryImage image = MemoryImage(widget.image);

  TransferPhase get phase => transferPhase(
      busy: locked,
      preparing: preparing,
      accepted: done,
      attempted: attempted,
      text: label);
  bool get otherDevice => hardware == 'other';
  bool get progressMotion => foreground && motionEnabled;
  bool get animate => progressMotion && !conserve;
  bool get moving =>
      phase == TransferPhase.tap ||
      phase == TransferPhase.detected ||
      phase == TransferPhase.connecting ||
      phase == TransferPhase.preparingTransfer ||
      phase == TransferPhase.confirming;
  bool get connection =>
      phase == TransferPhase.tap ||
      phase == TransferPhase.detected ||
      phase == TransferPhase.connecting ||
      phase == TransferPhase.preparingTransfer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    foreground = state == null || state == AppLifecycleState.resumed ||
        state == AppLifecycleState.detached;
    hardware = widget.hardware;
    conserve = widget.conserveMotion;
    if (widget.autoStart && hardware != null && !otherDevice) {
      locked = true;
      preparing = true;
      attempted = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (hardware == null) {
        unawaited(readFrame(startWhenResolved: widget.autoStart));
      } else if (widget.autoStart && !otherDevice) {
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
      setState(() {
        hardware = settings['hardware'] as String?;
        conserve = settings['constrained'] == true ||
            settings['renderBudget'] == 'Power saving';
      });
      syncMotion();
      if (startWhenResolved && hardware != null && !otherDevice && !attempted) {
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
    setState(() => foreground = state == AppLifecycleState.resumed);
    resetCadence();
    syncMotion();
    if (foreground) unawaited(readFrame());
  }

  void syncMotion() {
    frameProbe.sync(locked&&progressMotion,View.of(context).display.refreshRate,lightweight:conserve);
    if (animate && moving) {
      if (!flow.isAnimating) flow.repeat();
    } else {
      flow.stop();
    }
    final confirmed = attempted ? transferRevealTarget(phase, percent) : 0.0;
    // Only approach confirmed data, never extrapolate. Span slightly more than
    // the polling interval so consecutive acknowledgements form one motion.
    // A terminal failure retains the last acknowledged extent.
    final target =
        (phase == TransferPhase.failed || phase == TransferPhase.stopped)
            ? math.max(revealTarget, confirmed)
            : confirmed;
    _retargetProgress(reveal, target, revealTarget,
        animate: progressMotion && phase != TransferPhase.failed && phase != TransferPhase.stopped,
        expectedInterval:phase==TransferPhase.sending?expectedInterval:null,
        curve: phase == TransferPhase.sending
            ? Curves.linear
            : Curves.easeOutSine);
    revealTarget = target;
    // A single estimated perimeter clock spans all confirmed-data batches.
    // The textual percentage, diagnostics and acceptance remain authoritative.
    final currentPhase=phase;
    if(!progressMotion){
      edge.reset(target);
    }else if(currentPhase==TransferPhase.sending){
      if(!edge.started||edgeReported!=percent||edgePhase!=currentPhase){
        final measured=percent>=0&&cadence.samples>=1
          ?cadence.estimate((100-percent).toDouble()):null;
        edge.revise((measured??const Duration(seconds:28))+const Duration(seconds:2));
      }
    }else if(currentPhase==TransferPhase.confirming){
      if(!edge.started||edgePhase!=currentPhase)edge.revise(const Duration(seconds:2));
    }else if(currentPhase==TransferPhase.accepted){
      if(edge.started)edge.finish();else edge.reset(1);
    }else{
      edge.reset(target);
    }
    edgeReported=percent;edgePhase=currentPhase;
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
        TransferPhase.accepted => 'Photo sent',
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
    flow.dispose();
    edge.dispose();
    viewer.dispose();
    super.dispose();
  }

  Future<void> run(String action) async {
    if (action == 'send' && (otherDevice || sharing)) return;
    timer?.cancel();
    final id = ++epoch;
    if (action == 'send') {
      resetEstimate();
      resetCadence();edge.reset();edgeReported=-1;edgePhase=null;
      reveal.value = 0;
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
      if (!widget.autoStart || attempt > 1) HapticFeedback.selectionClick();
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
        HapticFeedback.mediumImpact();
      }
      if (locked)
        timer = Timer(const Duration(milliseconds: 180), () => run('progress'));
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
    if (locked || sharing) return;
    setState(() => sharing = true);
    try {
      if (await bridge.invokeMethod<bool>('sharePhoto', widget.extra) != true) {
        if (mounted) notice(context, tr('Could not share image. Try again.'));
      }
    } catch (_) {
      if (mounted) notice(context, tr('Could not share image. Try again.'));
    } finally {
      if (mounted) setState(() => sharing = false);
    }
  }

  Widget shareAction() {
    final action = sharing ? null : sharePhoto;
    final wide = MediaQuery.sizeOf(context).width >= 370 &&
        MediaQuery.textScalerOf(context).scale(14) <= 18;
    if (wide) {
      return Tooltip(message: tr('Share image'), child: TextButton.icon(
        key: const ValueKey('transfer-share'),
        style: TextButton.styleFrom(minimumSize: const Size(48,48)),
        onPressed: action, icon: const Icon(Icons.share_outlined),
        label: Text(tr('Share')),
      ));
    }
    return IconButton(key: const ValueKey('transfer-share'),
      tooltip: tr('Share image'), onPressed: action,
      icon: const Icon(Icons.share_outlined));
  }

  Future<void> save(String action) async {
    try {
      if (await bridge.invokeMethod(action, widget.extra) == true) {
        if (action == 'star') widget.onLibraryChanged?.call();
        if (mounted) {
          notice(context, action == 'star' ? 'Saved to Favourites' : 'PNG exported');
        }
      }
    } catch (e) {
      if (mounted) notice(context, e);
    }
  }

  Color get statusColor => phase == TransferPhase.failed
      ? Theme.of(context).colorScheme.error
      : phase == TransferPhase.accepted
          ? _transferSuccess
          : _accentInk;

  Widget status() {
    final theme = Theme.of(context).textTheme;
    final detail = phase == TransferPhase.tap
        ? (label.startsWith('Lift')
            ? null
            : 'Hold the back of your phone against the NFC mark until it vibrates.')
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
        liveRegion: true,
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
                          painter: _ConnectionGuide(flow, phase, _accentInk,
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
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Semantics(
                  label: tr('Transfer progress'),
                  value: '$visiblePercent%',
                  child: _OperationPercent(
                      progress: reveal, maximum: 99, textAlign: TextAlign.start,
                      textKey: const ValueKey('transfer-percent'),
                      style: theme.headlineSmall?.copyWith(
                          fontSize: 30,
                          fontFeatures: const [
                            ui.FontFeature.tabularFigures()
                          ]))),
              if (eta != null && phase == TransferPhase.sending) ...[
                const SizedBox(width: 12),
                Expanded(
                    child: Text('${tr("About")} $eta',
                        textAlign: TextAlign.end, style: theme.bodySmall)),
              ],
            ]),
            const SizedBox(height: 8),
            _OperationProgressBar(progress: reveal, color: statusColor,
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
        icon = Icon(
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

  Widget artwork() => InteractiveViewer(
      transformationController: viewer,
      maxScale: 10,
      panEnabled: !locked,
      scaleEnabled: !locked,
      child: RepaintBoundary(
          child: Image(
              key: const ValueKey('transfer-artwork'),
              image: image,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              semanticLabel: tr('Rendered preview'))));

  Widget dockContent() {
    final content = attempted
        ? status()
        : widget.summary ??
            Text(tr('Final render ready'),
                style: Theme.of(context).textTheme.titleMedium);
    // Only fade in the new compact status; never crossfade overlapping text,
    // move the artwork, or animate the layout itself.
    return _OperationFade(key: ValueKey(phase), animate: animate,
        child: content);
  }

  Widget transferAction() {
    // Keep one stable, full-width control. While sending the action is
    // secondary and outlined; Send, Retry and Done remain the primary action.
    const shape = StadiumBorder();
    const inset = EdgeInsets.symmetric(horizontal: 16, vertical: 12);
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
            Icon(preparing ? Icons.hourglass_top_rounded : Icons.close_rounded),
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
        icon: Icon(sharing ? Icons.hourglass_top_rounded : Icons.share_outlined),
        onPressed: sharing ? null : sharePhoto,
        label: Text(tr(sharing ? 'Preparing…' : 'Share image'),
          textAlign: TextAlign.center),
      );
    }
    final stopped = phase == TransferPhase.stopped;
    return FilledButton.icon(
      key: const ValueKey('transfer-primary'),
      style: FilledButton.styleFrom(
          minimumSize: const Size(0, 56), shape: shape, padding: inset),
      icon: Icon(done
          ? Icons.check_rounded
          : attempted && !stopped
              ? Icons.refresh_rounded
              : Icons.nfc_outlined),
      onPressed: sharing ? null : done ? () => Navigator.pop(context, true) : () => run('send'),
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
  Widget build(BuildContext context) => PopScope(
      canPop: !locked && !sharing,
      child: Scaffold(
          backgroundColor: locked && !done && !_light && !highContrast
              ? const Color(0xff050609) : null,
          appBar: AppBar(
              automaticallyImplyLeading: !locked,
              title: Text(done
                  ? tr('Sent photo')
                  : widget.title == 'Review photo'
                      ? tr(otherDevice ? 'Share photo' : 'Send photo')
                      : tr(widget.title)),
              actions: [
                if (!locked && !otherDevice) shareAction(),
                if (!locked)
                  PopupMenuButton<String>(
                      enabled: !sharing,
                      onSelected: (s) {
                        if (s != 'log') {
                          save(s);
                          return;
                        }
                        showModalBottomSheet(
                            context: context,
                            showDragHandle: true,
                            sheetAnimationStyle: _sheetMotion(context),
                            builder: (_) => SafeArea(
                                child: SingleChildScrollView(
                                    padding: const EdgeInsets.all(20),
                                    child: SelectableText(_lastTransferFrames.isEmpty?log:'$log\n\n$_lastTransferFrames'))));
                      },
                      itemBuilder: (_) => [
                            PopupMenuItem(
                                value: 'star',
                                child: Text(tr('Save to Favourites'))),
                            PopupMenuItem(
                                value: 'export', child: Text(tr('Export PNG'))),
                            if (log.isNotEmpty)
                              PopupMenuItem(
                                  value: 'log',
                                  child: Text(tr('Transfer diagnostics'))),
                          ]),
              ]),
          body: SafeArea(
              child: _GalleryTransferStage(
                  hardware: hardware,
                  caption: otherDevice ? 'Final image preview' : 'Final frame preview',
                  artwork: artwork(),
                  spotlight: locked && !done,
                  animateSpotlight: animate,
                  outline: TransferOutlinePainter(
                      phase, reveal, flow,
                      locked && !highContrast ? accent : statusColor,
                      locked && !highContrast ? accent.withAlpha(42) : _hairline,
                      progressMotion,inset:21.5,geometry:outlineGeometry,lightweight:conserve,
                      estimatedProgress:progressMotion&&edge.started&&
                        (phase==TransferPhase.sending||phase==TransferPhase.confirming||
                          phase==TransferPhase.accepted)?edge.animation:null),
                  content: dockContent(),
                  action: transferAction()))));
}

String _sendToFrame(String? hardware) =>
    hardware == 'other' ? tr('Share image') :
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
  final CustomPainter? outline;
  final bool spotlight, animateSpotlight;
  final String caption;
  const _GalleryTransferStage(
      {required this.hardware,
      required this.artwork,
      required this.content,
      required this.action,
      this.outline,
      this.spotlight = false,
      this.animateSpotlight = true,
      this.caption = 'Final frame preview'});

  Widget frame(BuildContext context) => Column(children: [
        Center(
            child: DecoratedBox(
                decoration: BoxDecoration(
                    color: surface,
                    borderRadius: const BorderRadius.all(Radius.circular(30)),
                    border: Border.all(color: _hairline)),
                child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.crop_portrait, size: 17, color: _accentInk),
                      const SizedBox(width: 7),
                      Flexible(
                          child: Text(
                              hardware == 'other' ? tr('Other') : _frames[hardware] ?? tr('Reflection Frame'),
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center)),
                    ])))),
        const SizedBox(height: 12),
        Expanded(
            child: _OperationRoom(active: spotlight, animate: animateSpotlight,
              child: Center(
                child: AspectRatio(
                    aspectRatio: .75,
                    child: Stack(fit: StackFit.expand,
                      clipBehavior: Clip.none, children: [
                      DecoratedBox(
                          decoration: BoxDecoration(
                              color: spotlight && !highContrast
                                  ? const Color(0xff171923) : surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: spotlight && !highContrast
                                  ? accent.withAlpha(44) : _hairline))),
                      Padding(
                          padding: const EdgeInsets.all(7),
                          child: Center(
                              child: AspectRatio(
                                  aspectRatio: .75,
                                  child: ClipRect(child: artwork)))),
                      if (outline != null)
                        Positioned.fill(left: -20, right: -20, top: -20, bottom: -20,
                            child: IgnorePointer(
                                child: RepaintBoundary(
                                    child: CustomPaint(
                                        key: const ValueKey('transfer-outline'),
                                        willChange:true,painter: outline)))),
                    ]))))),
        const SizedBox(height: 8),
        Text(tr(caption),
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center),
      ]);

  Widget dock(BuildContext context) => Container(
      key: const ValueKey('gallery-transfer-dock'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.all(Radius.circular(24)),
          border: Border.all(color: _hairline)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            child: Align(
                alignment: Alignment.topCenter,
                child: SingleChildScrollView(
                    child: SizedBox(width: double.infinity, child: content)))),
        const SizedBox(height: 8),
        action,
      ]));

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: LayoutBuilder(builder: (_, box) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final wide = box.maxWidth >= 580 && box.maxWidth > box.maxHeight;
        if (wide) {
          return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: frame(context)),
            const SizedBox(width: 16),
            SizedBox(
                width: math.min(box.maxWidth * .48, 380), child: dock(context)),
          ]);
        }
        // Fixed across stages, adaptive to the viewport and accessibility
        // text size. On small screens the status scrolls, not the action.
        final height = math.min(
            200.0 + math.max(0.0, scale - 1) * 90, box.maxHeight * .57);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: frame(context)),
              const SizedBox(height: 12),
              SizedBox(height: height, child: dock(context)),
            ]);
      }));
}

/// The luminous outside edge follows acknowledged bytes, and the small
/// light spill is only visual. The indeterminate sweep denotes COMMIT.
class TransferOutlinePainter extends CustomPainter {
  final TransferPhase phase;
  final Animation<double> progress, flow;
  final Color color, track;
  final bool animate,lightweight;
  final double inset;
  final _OperationOutlineGeometry geometry;
  final Animation<double>? estimatedProgress;
  TransferOutlinePainter(this.phase,this.progress,this.flow,this.color,
      this.track,this.animate,{this.inset=1.5,_OperationOutlineGeometry? geometry,
        this.estimatedProgress,this.lightweight=false})
      : geometry=geometry??_OperationOutlineGeometry(),
        super(
            repaint: estimatedProgress??(phase == TransferPhase.confirming && animate
                ? Listenable.merge([progress, flow])
                : progress));

  @override
  void paint(Canvas canvas, Size size) {
    if (![
      TransferPhase.sending,
      TransferPhase.confirming,
      TransferPhase.accepted,
      TransferPhase.failed
    ].contains(phase)) return;
    _paintOperationOutline(canvas,size,geometry:geometry,
        progress:estimatedProgress?.value??progress.value,
        flow: flow.value, color: color, track: track,
        complete: phase == TransferPhase.accepted&&
          (estimatedProgress==null||estimatedProgress!.value>=1),
        sweep: phase == TransferPhase.confirming&&estimatedProgress==null,
        animate: animate, inset: inset, lightweight:lightweight,
        highlight: phase == TransferPhase.sending ||
            phase == TransferPhase.confirming);
  }

  @override
  bool shouldRepaint(TransferOutlinePainter old) =>
      phase != old.phase ||
      estimatedProgress!=old.estimatedProgress||
      progress != old.progress ||
      flow != old.flow ||
      color != old.color ||
      track != old.track ||
      animate != old.animate || inset != old.inset||lightweight!=old.lightweight;
}

class _ConfirmationPulse extends CustomPainter {
  final Animation<double> flow;
  final Color color;
  final bool animate;
  _ConfirmationPulse(this.flow, this.color, this.animate)
      : super(repaint: animate ? flow : null);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(size.center(Offset.zero), size.width / 2,
        Paint()..color = color.withAlpha(35));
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

// The NFC mark is schematic (physical corner locations vary with orientation).
// No hardware-specific position is asserted for the unverified Ringlet.
class _ConnectionGuide extends CustomPainter {
  final Animation<double> flow;
  final TransferPhase phase;
  final Color accentColor, ink, background;
  final bool animate;
  _ConnectionGuide(this.flow, this.phase, this.accentColor, this.ink,
      this.background, this.animate)
      : super(repaint: animate ? flow : null);
  @override
  void paint(Canvas canvas, Size size) {
    final tap = phase == TransferPhase.tap;
    final t = animate ? flow.value : .5;
    final approach = .5 - .5 * math.cos(2 * math.pi * t);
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
    final phoneX = tap
        ? 109 - 39 * approach
        : animate && phase == TransferPhase.detected
            ? 82 + 27 * approach
            : 109.0;
    final phone = RRect.fromRectAndRadius(
        Rect.fromLTWH(phoneX, tap ? 18 - 8 * approach : 23, 26, 45),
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
      accentColor != old.accentColor ||
      ink != old.ink ||
      background != old.background ||
      animate != old.animate;
}


