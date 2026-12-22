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
      stopping = false;
  bool foreground = true, conserve = false, motionEnabled = true;
  String label = '', log = '';
  String? hardware;
  int percent = -1, epoch = 0, attempt = 0;
  Timer? timer;
  final clock = Stopwatch();
  int firstPercent = 0, estimatePercent = -1;
  double? secondsLeft;
  late final AnimationController reveal = AnimationController(vsync: this);
  late final AnimationController flow = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));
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
    final target =
        (phase == TransferPhase.failed || phase == TransferPhase.stopped)
            ? math.max(revealTarget, confirmed)
            : confirmed;
    if (!animate || target < reveal.value) {
      reveal.value = target;
    } else if (target != reveal.value &&
        (!reveal.isAnimating || target != revealTarget)) {
      reveal.animateTo(target,
          duration: duration(200),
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
        resetEstimate();
        label = e.toString();
        log = log.isEmpty ? label : '$log\n$label';
      });
      syncMotion();
    }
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
                  child: ExcludeSemantics(
                      child: Text('$visiblePercent%',
                          style: theme.headlineSmall?.copyWith(
                              fontSize: 30,
                              fontFeatures: const [
                                ui.FontFeature.tabularFigures()
                              ])))),
              if (eta != null && phase == TransferPhase.sending) ...[
                const SizedBox(width: 12),
                Expanded(
                    child: Text('${tr("About")} $eta',
                        textAlign: TextAlign.end, style: theme.bodySmall)),
              ],
            ]),
            const SizedBox(height: 8),
            RepaintBoundary(
                child: SizedBox(
                    height: 5,
                    child: CustomPaint(
                        painter:
                            _TransferBar(reveal, statusColor, _hairline)))),
            if (phase == TransferPhase.failed && detail != null) ...[
              const SizedBox(height: 6),
              Text(tr(detail), style: theme.bodySmall),
            ],
          ]);
    } else {
      Widget? icon;
      if (phase == TransferPhase.accepted) {
        icon = TweenAnimationBuilder<double>(
            duration: duration(200),
            tween: Tween(begin: animate ? 0 : 1, end: 1),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => CustomPaint(
                size: const Size.square(42), painter: _Check(v, statusColor)));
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
    return TweenAnimationBuilder<double>(
        key: ValueKey(phase),
        duration: duration(160),
        tween: Tween(begin: animate ? 0 : 1, end: 1),
        curve: Curves.easeOutCubic,
        child: content,
        builder: (_, opacity, child) =>
            Opacity(opacity: opacity, child: child));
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
      onPressed: done ? () => Navigator.pop(context, true) : () => run('send'),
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
      canPop: !locked,
      child: Scaffold(
          appBar: AppBar(
              automaticallyImplyLeading: !locked,
              title: Text(done
                  ? tr('Sent photo')
                  : widget.title == 'Review photo'
                      ? tr('Send photo')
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
              child: _GalleryTransferStage(
                  hardware: hardware,
                  artwork: artwork(),
                  outline: TransferOutlinePainter(
                      phase, reveal, flow, statusColor, _hairline, animate),
                  content: dockContent(),
                  action: transferAction()))));
}

String _sendToFrame(String? hardware) =>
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
  final String caption;
  const _GalleryTransferStage(
      {required this.hardware,
      required this.artwork,
      required this.content,
      required this.action,
      this.outline,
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
                              _frames[hardware] ?? tr('Reflection Frame'),
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center)),
                    ])))),
        const SizedBox(height: 12),
        Expanded(
            child: Center(
                child: AspectRatio(
                    aspectRatio: .75,
                    child: Stack(fit: StackFit.expand, children: [
                      DecoratedBox(
                          decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _hairline))),
                      Padding(
                          padding: const EdgeInsets.all(7),
                          child: Center(
                              child: AspectRatio(
                                  aspectRatio: .75,
                                  child: ClipRect(child: artwork)))),
                      if (outline != null)
                        Positioned.fill(
                            child: IgnorePointer(
                                child: RepaintBoundary(
                                    child: CustomPaint(
                                        key: const ValueKey('transfer-outline'),
                                        painter: outline)))),
                    ])))),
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

class _TransferBar extends CustomPainter {
  final Animation<double> progress;
  final Color color, track;
  _TransferBar(this.progress, this.color, this.track)
      : super(repaint: progress);
  @override
  void paint(Canvas canvas, Size size) {
    final full =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(3));
    canvas.drawRRect(full, Paint()..color = track);
    canvas.save();
    canvas.clipRRect(full);
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width * progress.value, size.height),
        Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TransferBar old) =>
      progress != old.progress || color != old.color || track != old.track;
}

/// The picture is never masked or recoloured: only this thin outside edge
/// follows acknowledged bytes. The indeterminate sweep denotes COMMIT.
class TransferOutlinePainter extends CustomPainter {
  final TransferPhase phase;
  final Animation<double> progress, flow;
  final Color color, track;
  final bool animate;
  TransferOutlinePainter(this.phase, this.progress, this.flow, this.color,
      this.track, this.animate)
      : super(
            repaint: phase == TransferPhase.confirming && animate
                ? Listenable.merge([progress, flow])
                : progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (![
      TransferPhase.sending,
      TransferPhase.confirming,
      TransferPhase.accepted,
      TransferPhase.failed
    ].contains(phase)) return;
    if (size.shortestSide < 26) return;
    final r = (Offset.zero & size).deflate(1.5);
    const radius = 11.0;
    final path = Path()
      ..moveTo(r.center.dx, r.top)
      ..lineTo(r.right - radius, r.top)
      ..quadraticBezierTo(r.right, r.top, r.right, r.top + radius)
      ..lineTo(r.right, r.bottom - radius)
      ..quadraticBezierTo(r.right, r.bottom, r.right - radius, r.bottom)
      ..lineTo(r.left + radius, r.bottom)
      ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - radius)
      ..lineTo(r.left, r.top + radius)
      ..quadraticBezierTo(r.left, r.top, r.left + radius, r.top)
      ..close();
    final metric = path.computeMetrics().first;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    if (phase == TransferPhase.accepted) {
      canvas.drawPath(path, pen);
    } else if (phase == TransferPhase.confirming) {
      if (!animate) {
        canvas.drawPath(path, pen);
        return;
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = track
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
      final start = flow.value * metric.length;
      final end = start + .22 * metric.length;
      canvas.drawPath(
          metric.extractPath(start, math.min(end, metric.length)), pen);
      if (end > metric.length)
        canvas.drawPath(metric.extractPath(0, end - metric.length), pen);
    } else if (progress.value > 0) {
      canvas.drawPath(
          metric.extractPath(0, metric.length * progress.value), pen);
    }
  }

  @override
  bool shouldRepaint(TransferOutlinePainter old) =>
      phase != old.phase ||
      progress != old.progress ||
      flow != old.flow ||
      color != old.color ||
      track != old.track ||
      animate != old.animate;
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
