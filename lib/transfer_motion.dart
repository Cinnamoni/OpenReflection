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
  if (!busy) return attempted ? TransferPhase.failed : TransferPhase.idle;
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
  const Review(this.image, this.title,
      {this.summary,
      this.extra = true,
      this.autoStart = false,
      this.hardware,
      this.conserveMotion = false,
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
      stopping = false;
  bool foreground = true, conserve = false, motionEnabled = true;
  String label = 'Start sending, then tap the frame.', log = '';
  String? hardware;
  int percent = -1, epoch = 0, attempt = 0;
  Timer? timer;
  final clock = Stopwatch();
  int firstPercent = 0, estimatePercent = -1;
  double? secondsLeft;
  late final AnimationController reveal = AnimationController(vsync: this);
  late final AnimationController flow = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500));
  final viewer = TransformationController();
  late final MemoryImage image = MemoryImage(widget.image);

  TransferPhase get phase => transferPhase(
      busy: locked,
      preparing: preparing,
      accepted: done,
      attempted: attempted,
      text: label);
  bool get animate => foreground && motionEnabled && !conserve;
  bool get moving =>
      phase == TransferPhase.tap ||
      phase == TransferPhase.detected ||
      phase == TransferPhase.connecting ||
      phase == TransferPhase.preparingTransfer ||
      phase == TransferPhase.sending ||
      phase == TransferPhase.confirming;
  bool get connection =>
      phase == TransferPhase.tap ||
      phase == TransferPhase.detected ||
      phase == TransferPhase.connecting ||
      phase == TransferPhase.preparingTransfer;
  Duration duration(int ms) =>
      animate ? Duration(milliseconds: ms) : Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    hardware = widget.hardware;
    conserve = widget.conserveMotion;
    if (widget.autoStart) {
      locked = true;
      preparing = true;
      attempted = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.autoStart) unawaited(run('send'));
      if (hardware == null) unawaited(readFrame());
    });
  }

  Future<void> readFrame() async {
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
    syncMotion();
    if (foreground) unawaited(readFrame());
  }

  void syncMotion() {
    if (animate && moving) {
      if (!flow.isAnimating) flow.repeat();
    } else {
      flow.stop();
    }
    final confirmed = attempted ? transferRevealTarget(phase, percent) : 0.0;
    // Only approach confirmed data, never extrapolate. Span slightly more than
    // the polling interval so consecutive acknowledgements form one motion.
    // A terminal failure retains the last acknowledged extent.
    final target = phase == TransferPhase.failed
        ? math.max(revealTarget, confirmed)
        : confirmed;
    if (!animate || target < reveal.value) {
      reveal.value = target;
    } else if (target != reveal.value &&
        (!reveal.isAnimating || target != revealTarget)) {
      reveal.animateTo(target,
          duration: duration(240),
          curve: phase == TransferPhase.sending
              ? Curves.linear
              : Curves.easeOutSine);
    }
    revealTarget = target;
  }

  double revealTarget = 0;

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
    final remaining =
        clock.elapsedMilliseconds * (100 - percent) / (1000 * delta);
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
        TransferPhase.tap => label.startsWith('Lift')
            ? label
            : 'Hold your phone against the frame',
        TransferPhase.detected => 'Frame detected',
        TransferPhase.connecting => 'Connecting',
        TransferPhase.preparingTransfer => 'Preparing transfer',
        TransferPhase.confirming => 'Confirming transfer',
        TransferPhase.accepted => 'Photo sent',
        _ => label,
      };

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    clock.stop();
    reveal.dispose();
    flow.dispose();
    viewer.dispose();
    super.dispose();
  }

  Future<void> run(String action) async {
    timer?.cancel();
    final id = ++epoch;
    if (action == 'send') {
      resetEstimate();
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
          log != nextLog ||
          percent != nextPercent) {
        setState(() {
          locked = nextBusy;
          preparing = false;
          stopping = false;
          done = nextDone;
          label = nextLabel;
          log = nextLog;
          percent = nextPercent;
          updateEstimate();
        });
        syncMotion();
      }
      if (done && !wasDone) HapticFeedback.mediumImpact();
      if (locked)
        timer = Timer(const Duration(milliseconds: 180), () => run('progress'));
    } catch (e) {
      if (!mounted || id != epoch) return;
      setState(() {
        locked = false;
        preparing = false;
        stopping = false;
        done = false;
        resetEstimate();
        label = e.toString();
        log = log.isEmpty ? label : '$log\n$label';
      });
      syncMotion();
    }
  }

  Future<void> save(String action) async {
    try {
      if (await bridge.invokeMethod(action, widget.extra) == true && mounted) {
        notice(
            context, action == 'star' ? 'Saved to Favourites' : 'PNG exported');
      }
    } catch (e) {
      if (mounted) notice(context, e);
    }
  }

  Color get statusColor => phase == TransferPhase.failed
      ? Theme.of(context).colorScheme.error
      : _accentInk;

  Widget status() {
    final hasProgress = percent >= 0 &&
        (phase == TransferPhase.sending || phase == TransferPhase.failed);
    final detail = phase == TransferPhase.tap
        ? 'Hold the back of your phone against the NFC mark until it vibrates.'
        : (phase == TransferPhase.detected ||
                phase == TransferPhase.connecting ||
                phase == TransferPhase.preparingTransfer)
            ? 'Move your phone away from the NFC corner'
            : phase == TransferPhase.accepted
                ? (widget.title.startsWith('Calibration chart')
                    ? 'Wait for the refresh, then return to Calibration to photograph the chart.'
                    : 'Your frame is refreshing.')
                : phase == TransferPhase.failed
                    ? 'Check Bluetooth and NFC, then send again with a fresh tap.'
                    : null;
    return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: surface,
            borderRadius: _panelRadius,
            border: Border.all(color: _hairline)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (connection)
            SizedBox(
                height: 78,
                child: Center(
                    child: SizedBox(
                        width: 154,
                        child: RepaintBoundary(
                            child: AnimatedSwitcher(
                                duration: duration(220),
                                child: CustomPaint(
                                    key: ValueKey(phase),
                                    size: const Size(154, 78),
                                    painter: _ConnectionGuide(
                                        flow,
                                        phase,
                                        _accentInk,
                                        _secondaryText,
                                        surface,
                                        animate))))))),
          if (hasProgress) ...[
            Row(children: [
              Semantics(
                  label: tr('Transfer progress'),
                  value: '$percent%',
                  child: ExcludeSemantics(
                      child: Text('$percent%',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontFeatures: const [
                            ui.FontFeature.tabularFigures()
                          ])))),
              if (eta != null && phase == TransferPhase.sending)
                Expanded(
                    child: Text(' · ${tr("About")} $eta',
                        style: Theme.of(context).textTheme.bodySmall)),
            ]),
            const SizedBox(height: 8),
            RepaintBoundary(
                child: SizedBox(
                    height: 5,
                    child: CustomPaint(
                        painter: _TransferBar(
                            reveal,
                            flow,
                            statusColor,
                            _hairline,
                            animate && phase == TransferPhase.sending)))),
            const SizedBox(height: 12),
          ],
          Row(children: [
            if (phase == TransferPhase.accepted)
              Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: TweenAnimationBuilder<double>(
                      duration: duration(220),
                      tween: Tween(begin: 0, end: 1),
                      builder: (_, v, __) => CustomPaint(
                          size: const Size.square(32),
                          painter: _Check(v, _accentInk)))),
            if (phase == TransferPhase.confirming)
              Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Icon(Icons.verified_outlined, color: statusColor)),
            if (phase == TransferPhase.failed)
              Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: TweenAnimationBuilder<double>(
                      duration: duration(_Motion.emphasis),
                      tween: Tween(begin: 0, end: 1),
                      builder: (_, v, child) => Transform.translate(
                          offset: Offset(
                              5 * math.sin(v * math.pi * 4) * (1 - v), 0),
                          child: child),
                      child: Icon(Icons.error_outline, color: statusColor))),
            Expanded(
                child: Semantics(
                    liveRegion: true,
                    child: AnimatedSwitcher(
                        duration: duration(_Motion.fast),
                        layoutBuilder: (active, old) => Stack(
                            alignment: Alignment.centerLeft,
                            children: [...old, if (active != null) active]),
                        child: Text(tr(statusLabel),
                            key: ValueKey(statusLabel),
                            style: TextStyle(
                                color: statusColor,
                                fontSize: 17,
                                fontWeight: FontWeight.w600))))),
          ]),
          if (detail != null)
            Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(tr(detail),
                    style: Theme.of(context).textTheme.bodySmall)),
        ]));
  }

  Widget artwork() {
    // Decode once, retain the two picture layers, and animate only their
    // clipping mask and the tiny paint overlay. No per-vsync widget/layout work.
    final photo = RepaintBoundary(
        child: Image(
            image: image,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
            semanticLabel: tr('Rendered preview')));
    final framed = Stack(fit: StackFit.expand, children: [
      if (attempted) ...[
        RepaintBoundary(
            child: ColorFiltered(
                colorFilter: const ColorFilter.matrix([
                  .50,
                  .21,
                  .07,
                  0,
                  32,
                  .15,
                  .56,
                  .07,
                  0,
                  32,
                  .15,
                  .21,
                  .42,
                  0,
                  32,
                  0,
                  0,
                  0,
                  1,
                  0,
                ]),
                child: Image(
                    image: image,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.none,
                    excludeFromSemantics: true))),
        ClipRect(
            key: const ValueKey('transferReveal'),
            clipper: _RevealClip(reveal),
            child: photo),
        Positioned.fill(
            child: IgnorePointer(
                child: RepaintBoundary(
                    child: CustomPaint(
                        painter: _FrameHighlight(
                            phase, reveal, flow, _accentInk, animate))))),
      ] else
        photo,
    ]);
    return InteractiveViewer(
        transformationController: viewer,
        maxScale: 10,
        panEnabled: !locked,
        scaleEnabled: !locked,
        child: Center(
            child: AspectRatio(
                aspectRatio: .75,
                child: AnimatedScale(
                    scale: attempted ? .94 : 1,
                    duration: duration(200),
                    curve: Curves.easeOutCubic,
                    child: AnimatedContainer(
                        duration: duration(200),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.all(attempted ? 8 : 0),
                        decoration: BoxDecoration(
                            color: attempted ? surface : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color:
                                    attempted ? _hairline : Colors.transparent),
                            boxShadow: attempted && animate
                                ? [
                                    BoxShadow(
                                        color: _accentInk.withAlpha(35),
                                        blurRadius: 12)
                                  ]
                                : []),
                        child: RepaintBoundary(child: framed))))));
  }

  Widget transferStatusPanel() {
    final panel = ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .38),
        child: SingleChildScrollView(
            child: Column(children: [
          if (!attempted && widget.summary != null) widget.summary!,
          status(),
        ])));
    // Flutter 3.24's RenderAnimatedSize cannot safely animate with a zero
    // duration during layout; bypass it entirely for reduced-motion modes.
    return animate
        ? AnimatedSize(
            duration: duration(240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.bottomCenter,
            child: panel)
        : panel;
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !locked,
      child: Scaffold(
          appBar: AppBar(
              title: Text(locked &&
                      hardware != null &&
                      _frames.containsKey(hardware)
                  ? '${tr("Sending to")} ${hardware == "ringlet" ? "Ringlet" : "Skipper"}'
                  : tr(widget.title)),
              actions: [
                if (!locked)
                  PopupMenuButton<String>(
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
                                    child: SelectableText(log))));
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
              child: Padding(
                  padding: const EdgeInsets.all(_inset),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: artwork()),
                        const SizedBox(height: 12),
                        transferStatusPanel(),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                            icon: Icon(done
                                ? Icons.check
                                : locked
                                    ? Icons.stop
                                    : attempted
                                        ? Icons.refresh
                                        : Icons.nfc_outlined),
                            onPressed: preparing || stopping
                                ? null
                                : done
                                    ? () => Navigator.pop(context, true)
                                    : () => run(locked ? 'stop' : 'send'),
                            label: Text(tr(done
                                ? 'Done'
                                : locked
                                    ? 'Stop transfer'
                                    : attempted
                                        ? 'Retry'
                                        : 'Send to frame'))),
                      ])))));
}

class _RevealClip extends CustomClipper<Rect> {
  final Animation<double> progress;
  _RevealClip(this.progress) : super(reclip: progress);
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width, size.height * progress.value);
  @override
  bool shouldReclip(_RevealClip old) => progress != old.progress;
}

class _TransferBar extends CustomPainter {
  final Animation<double> progress, flow;
  final Color color, track;
  final bool highlight;
  _TransferBar(this.progress, this.flow, this.color, this.track, this.highlight)
      : super(
            repaint: highlight ? Listenable.merge([progress, flow]) : progress);
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final full = RRect.fromRectAndRadius(bounds, const Radius.circular(3));
    canvas.drawRRect(full, Paint()..color = track);
    canvas.save();
    canvas.clipRRect(full);
    final width = size.width * progress.value;
    canvas.drawRect(
        Rect.fromLTWH(0, 0, width, size.height), Paint()..color = color);
    if (highlight && width > 1) {
      canvas.clipRect(Rect.fromLTWH(0, 0, width, size.height));
      final x = (width + 36) * flow.value - 18;
      canvas.drawRect(
          Rect.fromLTWH(x - 18, 0, 36, size.height),
          Paint()
            ..shader = ui.Gradient.linear(
                Offset(x - 18, 0), Offset(x + 18, 0), [
              Colors.transparent,
              Colors.white.withAlpha(95),
              Colors.transparent
            ], const [
              0.0,
              .5,
              1.0
            ]));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TransferBar old) =>
      progress != old.progress ||
      flow != old.flow ||
      color != old.color ||
      track != old.track ||
      highlight != old.highlight;
}

class _FrameHighlight extends CustomPainter {
  final TransferPhase phase;
  final Animation<double> reveal, flow;
  final Color color;
  final bool animate;
  _FrameHighlight(this.phase, this.reveal, this.flow, this.color, this.animate)
      : super(
            repaint: phase == TransferPhase.confirming && animate
                ? Listenable.merge([reveal, flow])
                : reveal);
  @override
  void paint(Canvas canvas, Size size) {
    if (phase == TransferPhase.sending &&
        reveal.value > 0 &&
        reveal.value < 1) {
      final y = size.height * reveal.value;
      canvas.drawLine(
          Offset(0, y),
          Offset(size.width, y),
          Paint()
            ..color = color
            ..strokeWidth = 2);
      return;
    }
    if (phase != TransferPhase.confirming && phase != TransferPhase.accepted)
      return;
    final outline = RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(1), const Radius.circular(3));
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    if (phase == TransferPhase.accepted || !animate) {
      canvas.drawRRect(outline, pen);
      return;
    }
    final path = Path()..addRRect(outline);
    final metric = path.computeMetrics().first;
    final start = flow.value * metric.length;
    const lengthFraction = .22;
    final end = start + lengthFraction * metric.length;
    canvas.drawPath(
        metric.extractPath(start, math.min(end, metric.length)), pen);
    if (end > metric.length)
      canvas.drawPath(metric.extractPath(0, end - metric.length), pen);
  }

  @override
  bool shouldRepaint(_FrameHighlight old) =>
      phase != old.phase ||
      reveal != old.reveal ||
      flow != old.flow ||
      color != old.color ||
      animate != old.animate;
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
      : super(repaint: flow);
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
