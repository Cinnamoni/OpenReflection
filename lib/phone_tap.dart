// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

final _phoneTransfer=PhoneTransferController(bridge,acknowledge:Platform.isAndroid);

// Retain the public construction and polling API.
class PhoneTapRequests {
  final _poller=_phoneTransfer.poller();
  Future<void> check(bool Function() available,Future<void> Function() open,{bool inDialog=false})=>
      _poller.check(available,open,inDialog:inDialog);
}

Future<void> showPhoneTap(BuildContext context,{bool conserveMotion=false,bool autoArm=false})=>
    _phoneTransfer.present(()=>_presentPhoneTap(context,conserveMotion,autoArm));

Future<void> _presentPhoneTap(BuildContext context,bool conserveMotion,bool autoArm) async {
  final navigator=Navigator.of(context,rootNavigator:true);
  final route=_motionDialogRoute<void>(context,(_)=>_PhoneTapDialog(autoArm),
    conserveMotion:conserveMotion,barrierDismissible:false);
  try {
    await navigator.push<void>(route);
  } finally {
    // Stop native polling/transfer immediately on dismissal, not after the fade.
    await _phoneTransfer.stop();
  }
  // Keep the caller's UI handoff blocked until the dialog has actually left.
  await route.completed;
}

class _PhoneTapDialog extends StatefulWidget {
  final bool autoArm;
  const _PhoneTapDialog(this.autoArm);
  @override
  State<_PhoneTapDialog> createState()=>_PhoneTapDialogState();
}

class _PhoneTapDialogState extends State<_PhoneTapDialog> {
  final address=TextEditingController(),code=TextEditingController();
  List<String> addresses=[];
  String selected='',secret='',message='';
  bool phoneBluetooth=false;
  bool listening=false;
  bool qrManualExpanded=false,transferOptionsExpanded=false;
  bool fast=false,paired=false,busy=false,manual=false,loaded=false;
  TapPhase phase=TapPhase.setup;
  int? percent;
  Timer? poll,requestsTimer;
  final requests=PhoneTapRequests();
  int epoch=0,seconds=90;
  final waiting=Stopwatch();
  int uploaded=0,elapsed=0;
  String? get transferStats{
    if(Platform.isAndroid&&phase==TapPhase.sending&&uploaded>0&&elapsed>=1000&&percent!=null&&percent!>=5&&percent!<99){
      return trFormat('{bytes} bytes written · {rate} KiB/s · ~{seconds} s left',
        {'bytes':uploaded,'rate':(uploaded*1000/elapsed/1024).toStringAsFixed(1),
         'seconds':(elapsed*(100-percent!)/percent!/1000).ceil()});
    }
    if(!_desktop||phase!=TapPhase.sending||percent==null)return null;
    final lines=message.split('\n');
    if(lines.length!=2)return null;
    final fields=lines.last.split(' ');
    if(fields.length!=2)return null;
    final bytes=int.tryParse(fields.first),ms=int.tryParse(fields.last);
    if(bytes==null||ms==null||ms<=0||bytes<=0)return null;
    final rate=(bytes*1000/ms/1024).toStringAsFixed(1);
    final pct=percent!;
    if(pct>=5&&pct<99&&ms>=1000)return trFormat('{bytes} bytes written · {rate} KiB/s · ~{seconds} s left',
      {'bytes':bytes,'rate':rate,'seconds':(ms*(100-pct)/pct/1000).ceil()});
    return trFormat('{bytes} bytes written · {rate} KiB/s',{'bytes':bytes,'rate':rate});
  }
  bool get done=>phase==TapPhase.accepted||phase==TapPhase.handedOff;
  bool get running=>!done&&phase!=TapPhase.setup&&phase!=TapPhase.failed;
  bool get valid=>parseTapPairing(tapPairingQr(address.text.trim(),code.text.trim()))!=null;

  @override
  void initState(){
    super.initState();
    perform(load);
    if(Platform.isAndroid){
      requestsTimer=Timer.periodic(const Duration(seconds:2),(_){
        unawaited(requests.check(
          ()=>mounted&&loaded&&paired&&!busy&&!running&&!manual&&
            WidgetsBinding.instance.lifecycleState==AppLifecycleState.resumed&&
            ModalRoute.of(context)?.isCurrent==true,
          ()=>perform(start),inDialog:true));
      });
    }
  }
  Future<void> load() async {
    paired=await bridge.invokeMethod<bool>('tapPaired')==true;
    if(_desktop){
      final ips=await bridge.invokeMethod<String>('tapAddresses')??'';
      addresses=ips.split(', ').where((s)=>s.isNotEmpty).toSet().toList();
      if(!addresses.contains(selected))selected=addresses.isEmpty?'':addresses.first;
      // Share Android's persisted transfer preference with Windows Settings.
      // A missing value keeps acknowledged writes as the reliable default.
      final prefs=await bridge.invokeMethod<Object?>('settings');
      fast=prefs is Map&&prefs['fast']==true;
    }
    if(Platform.isAndroid&&paired){
      listening=await bridge.invokeMethod<bool>('tapListening')==true;
    }
    loaded=true;
    if(mounted&&widget.autoArm&&paired&&!_desktop&&ModalRoute.of(context)?.isCurrent==true){
      await start();
    }
  }
  Future<void> setFast(bool value) async {
    if(busy||running||done)return;
    setState(()=>busy=true);
    try{
      if(await bridge.invokeMethod<bool>('setting',{'key':'fast','value':value})!=true)
        throw StateError(tr('Could not save preferences'));
      if(mounted)setState(()=>fast=value);
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  void dispose(){
    epoch++;
    requestsTimer?.cancel();
    poll?.cancel();
    address.dispose();
    code.dispose();
    super.dispose();
  }
  Future<void> perform(Future<void> Function() task) async {
    if(busy)return;
    setState((){busy=true;message='';if(phase==TapPhase.failed)phase=TapPhase.setup;});
    try { await task(); }
    catch(_){
      phase=TapPhase.failed;
      message=_desktop?'Check the PC address and private Wi-Fi connection.':
        'Turn on NFC and check the pairing details.';
    } finally{if(mounted)setState(()=>busy=false);}
  }
  bool remoteCurrent()=>mounted&&(!_desktop||ModalRoute.isCurrentOf(context)==true);
  void dismiss(){
    if(_desktop){epoch++;poll?.cancel();}
    Navigator.pop(context);
  }
  Future<void> refresh(int ticket) async {
    if(_desktop&&(!remoteCurrent()||ticket!=epoch||!running))return;
    try {
      final raw=await bridge.invokeMethod<Object>('tapStatus');
      final text=raw is Map ? (raw['message'] as String?) : raw as String?;
      if(!remoteCurrent()||ticket!=epoch||!running)return;
      if(text==null)throw StateError('Missing status');
      final remaining=(90-waiting.elapsed.inSeconds).clamp(0,90).toInt();
      if(message!=text||(phase==TapPhase.waiting&&seconds!=remaining)){
        final state=raw is Map?androidTapProgress(raw):tapProgress(_desktop?text.split('\n').first:text);
        setState((){
          phase=state.phase;
          seconds=remaining;
          percent=state.percent;
          uploaded=raw is Map?(raw['uploaded'] as int? ?? 0):0;
          elapsed=raw is Map?(raw['elapsed'] as int? ?? 0):0;
          message=text;
          if(phase!=TapPhase.waiting)secret='';
        });
      }
    } catch(_){
      if(!remoteCurrent()||ticket!=epoch)return;
      setState((){
        phase=TapPhase.failed;
        secret='';
        message='Connection lost. Check both devices and try again.';
      });
      await _phoneTransfer.stop();
    }
    if(remoteCurrent()&&ticket==epoch&&running){
      poll=Timer(const Duration(milliseconds:400),()=>refresh(ticket));
    }
  }
  Future<void> scan() async {
    String? raw;
    try { raw=await bridge.invokeMethod<String>('tapScan'); }
    catch(_){message='Camera unavailable. Enter the details manually.';return;}
    if(!mounted||raw==null)return;
    final pair=parseTapPairing(raw);
    if(pair==null){
      message='Scan the QR code shown by OpenReflection on Windows.';
      return;
    }
    address.text=pair.$1;
    code.text=pair.$2;
    manual=false;
    phase=TapPhase.setup;
  }
  Future<void> start() async {
    // Close stops the native remote before its visual transition finishes.
    // A delayed pairing result must not arm a listener again from that
    // still-mounted but already dismissed Windows dialog.
    final ticket=epoch;
    bool current()=>mounted&&(!_desktop||(ticket==epoch&&remoteCurrent()));
    if(!current())return;
    if(_desktop&&!paired){
      qrManualExpanded=false;
      final pairingSecret=await bridge.invokeMethod<String>('tapPair')??'';
      if(!current())return;
      if(pairingSecret.isEmpty)throw StateError('Missing code');
      secret=pairingSecret;paired=true;
    }
    final armed=await bridge.invokeMethod<bool>(_desktop&&phoneBluetooth?'tapStartPhone':_desktop&&fast?'tapStartFast':'tapStart',_desktop?selected:{
      'ip':address.text.trim(),'code':code.text.trim()});
    if(!current())return;
    paired=true;
    if(Platform.isAndroid&&armed==true)await _phoneTransfer.armed();
    if(!mounted)return;
    if(_desktop)transferOptionsExpanded=false;
    waiting..reset()..start();
    seconds=90;
    phase=_desktop?TapPhase.waiting:TapPhase.reading;
    percent=null;
    manual=false;
    code.clear();
    address.clear();
    unawaited(refresh(++epoch));
  }
  Future<void> forget() async {
    final confirm=await showDialog<bool>(context:context,builder:(ctx){
      final content=Text(tr('You’ll need to scan the PC’s QR code again to use the remote.'));
      final actions=<Widget>[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Forget'))),
      ];
      return _desktop?DesktopFormDialog(title:tr('Forget pairing?'),content:content,actions:actions):
        AlertDialog(title:Text(tr('Forget pairing?')),content:content,actions:actions);
    });
    if(!mounted||confirm!=true)return;
    await bridge.invokeMethod<bool>('tapForget');
    if(!mounted)return;
    listening=false;
    paired=false;
    secret='';
    code.clear();
    address.clear();
    manual=false;
    phase=TapPhase.setup;
  }
  Widget panel(List<Widget> children)=>Container(
    width:double.infinity,padding:_desktop?_WinSpace.panelInsets:const EdgeInsets.all(14),
    decoration:BoxDecoration(color:_canvas,borderRadius:_desktop?_desktopPanelRadius:_cardRadius,
      border:Border.all(color:_hairline)),
    child:Column(mainAxisSize:MainAxisSize.min,children:children));

  Widget windowsConnectionSummary(bool failed){
    final theme=Theme.of(context),colors=theme.colorScheme;
    return Container(key:const ValueKey('windows-connection-panel'),
      margin:const EdgeInsets.only(bottom:_WinSpace.related),width:double.infinity,
      padding:_WinSpace.panelInsets,
      decoration:BoxDecoration(color:colors.surfaceContainerLow,
        borderRadius:_desktopPanelRadius,border:Border.all(color:colors.outlineVariant)),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(trFormat('{pairing} · {address} · {speed} Bluetooth',{
          'pairing':tr(paired?'Pairing configured':'Pairing needed'),
          'address':selected.isEmpty?tr('Offline'):selected,'speed':tr(phoneBluetooth?'Phone':fast?'Fast':'Standard')}),
          key:const ValueKey('windows-connection-summary'),textAlign:TextAlign.center,style:theme.textTheme.bodySmall),
        if(running||done)...[
          const SizedBox(height:_WinSpace.related),
          Wrap(alignment:WrapAlignment.center,spacing:_WinSpace.micro,runSpacing:_WinSpace.micro,children:[
            for(final stage in const [(TapPhase.waiting,'Tap'),(TapPhase.connecting,'Connect'),
              (TapPhase.sending,'Send to frame'),(TapPhase.accepted,'Accepted')])
              Semantics(key:ValueKey('windows-tap-stage-${stage.$1.name}'),selected:phase==stage.$1,
                child:DecoratedBox(decoration:BoxDecoration(
                  color:phase==stage.$1?colors.secondaryContainer:colors.surface,
                  border:Border.all(color:highContrast?colors.onSurface:colors.outlineVariant),
                  borderRadius:_desktopControlRadius),
                  child:Padding(padding:const EdgeInsets.symmetric(horizontal:_WinSpace.related,vertical:_WinSpace.micro),
                    child:Text(tr(stage.$2),textAlign:TextAlign.center,style:theme.textTheme.labelMedium?.copyWith(
                      color:phase==stage.$1?colors.onSecondaryContainer:highContrast?colors.onSurface:colors.onSurfaceVariant,
                      fontWeight:phase==stage.$1?FontWeight.w600:FontWeight.normal))))),
          ]),
        ],
        if(failed)Padding(padding:const EdgeInsets.only(top:_WinSpace.related),
          child:Text(tr(phoneBluetooth?'Keep the Android remote open near Skipper and stay connected to Wi-Fi.':
            'Check Wi-Fi and Bluetooth. If sending stalls, turn off Fast Bluetooth transfer in Transfer options.'),
            style:theme.textTheme.bodySmall,textAlign:TextAlign.center)),
      ]));
  }

  Widget qr()=>Container(
    key:const ValueKey('windows-tap-qr-panel'),
    width:double.infinity,padding:_WinSpace.panelInsets,
    decoration:BoxDecoration(color:_canvas,borderRadius:_desktopPanelRadius,
      border:Border.all(color:_hairline)),
    child:LayoutBuilder(builder:(ctx,box){
      final theme=Theme.of(ctx).textTheme;
      final horizontal=box.maxWidth>=350&&MediaQuery.textScalerOf(ctx).scale(16)<=20.8;
      final image=ClipRRect(borderRadius:_desktopPanelRadius,child:QrImageView(
        data:tapPairingQr(selected,secret),size:200,padding:const EdgeInsets.all(20),
        backgroundColor:Colors.white,semanticsLabel:tr('Private Wi-Fi pairing code')));
      final details=Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        Text(tr('PC address'),style:theme.titleSmall),
        const SizedBox(height:_WinSpace.micro),
        Directionality(textDirection:TextDirection.ltr,child:SelectableText(selected,
          key:const ValueKey('windows-tap-qr-address'),style:theme.bodyMedium)),
        const SizedBox(height:_WinSpace.related),
        ExpansionTile(initiallyExpanded:qrManualExpanded,
          onExpansionChanged:(value)=>qrManualExpanded=value,
          tilePadding:EdgeInsets.zero,title:Text(tr('Enter manually')),
          childrenPadding:const EdgeInsets.only(bottom:_WinSpace.related),
          expandedCrossAxisAlignment:CrossAxisAlignment.start,
          children:[Text(tr('Pairing code'),style:theme.titleSmall),
            const SizedBox(height:_WinSpace.micro),
            Directionality(textDirection:TextDirection.ltr,child:SelectableText(secret,
              key:const ValueKey('windows-tap-qr-secret'),
              style:theme.bodyMedium?.copyWith(fontFamily:'monospace')))]),
      ]);
      return horizontal?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        image,const SizedBox(width:_WinSpace.related),Expanded(child:details),
      ]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        Center(child:image),const SizedBox(height:_WinSpace.related),details,
      ]);
    }));

  Widget options()=>ExpansionTile(
    initiallyExpanded:_desktop&&transferOptionsExpanded,
    onExpansionChanged:_desktop?(value)=>transferOptionsExpanded=value:null,
    tilePadding:EdgeInsets.zero,title:Text(tr('Transfer options')),
    leading:const _StudioIcon(Icons.tune),
    children:[
      if(_desktop)...[
        if(addresses.isNotEmpty)DropdownButtonFormField<String>(
          key:const ValueKey('windows-tap-address'),value:selected,isExpanded:true,
          decoration:InputDecoration(labelText:tr('PC address')),
          items:[for(final ip in addresses)DropdownMenuItem(value:ip,child:Text(ip,textDirection:TextDirection.ltr))],
          onChanged:busy?null:(ip)=>setState(()=>selected=ip!)),
        const SizedBox(height:_WinSpace.related),
        SwitchListTile(key:const ValueKey('windows-tap-phone-bluetooth'),
          contentPadding:EdgeInsets.zero,title:Text(tr('Use phone Bluetooth')),
          subtitle:Text(tr('Send the photo over Wi-Fi. Keep the Android remote open near Skipper.')),
          value:phoneBluetooth,onChanged:busy?null:(value)=>setState(()=>phoneBluetooth=value)),
        if(!phoneBluetooth)SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(tr('Fast Bluetooth transfer')),
          subtitle:Text(tr('Turn off if sending stalls.')),value:fast,
          onChanged:busy?null:setFast),
        const SizedBox(height:_WinSpace.related),
        SizedBox(width:double.infinity,child:Wrap(key:const ValueKey('windows-tap-option-actions'),
          spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[
            if(paired&&selected.isNotEmpty)TextButton.icon(icon:const _StudioIcon(Icons.qr_code),
              onPressed:busy?null:()=>perform(()async{
                qrManualExpanded=false;
                secret=await bridge.invokeMethod<String>('tapShowCode')??'';
                if(mounted)phase=TapPhase.setup;
              }),label:Text(tr('Show QR code'))),
            TextButton(onPressed:busy?null:()=>perform(load),child:Text(tr('Refresh addresses'))),
            if(paired)TextButton(onPressed:busy?null:()=>perform(forget),child:Text(tr('Forget pairing'))),
          ])),
      ] else if(paired)...[
        TextButton(onPressed:busy?null:()=>perform(scan),child:const Text('Scan another QR code')),
        TextButton(onPressed:busy?null:()=>perform(forget),child:Text(tr('Forget pairing'))),
      ],
    ]);

  Widget fields()=>panel([
    TextField(controller:address,keyboardType:const TextInputType.numberWithOptions(decimal:true),
      textInputAction:TextInputAction.next,onChanged:changed,
      decoration:const InputDecoration(labelText:'PC address',hintText:'192.168.1.10')),
    const SizedBox(height:10),
    TextField(controller:code,autocorrect:false,enableSuggestions:false,obscureText:true,
      onChanged:changed,decoration:const InputDecoration(labelText:'Pairing code')),
    if(code.text.trim().length>=22&&!valid)
      const Text('Check the private IPv4 address and 22-character code.'),
  ]);
  void changed(String _)=>setState(()=>message='');
  @override
  Widget build(BuildContext context){
    final theme=Theme.of(context).textTheme;
    final failed=phase==TapPhase.failed;
    final offline=_desktop&&loaded&&selected.isEmpty;
    final showCode=_desktop&&secret.isNotEmpty&&!offline;
    final needsScan=!_desktop&&!paired&&!valid;
    final (icon,title,detail)=switch(phase){
      TapPhase.accepted=>(Icons.check_circle_outline,'Photo accepted',
        message.split('\n').first.replaceFirst('Frame accepted the photo. ','')),
      TapPhase.handedOff when message.contains('No copy received')=>
        (Icons.info_outline,'Check Windows','No photo was saved on this phone. Check whether Skipper accepted the transfer.'),
      TapPhase.connecting when message.startsWith('Windows is sending')=>
        (Icons.bluetooth,'Sending to Skipper','Move your phone away from the frame. Keep this screen open to save the finished photo to Recent and Sent.'),
      TapPhase.connecting when message.startsWith('Skipper accepted')=>
        (Icons.check_circle_outline,'Saving to Android','Skipper accepted the photo. Waiting for Android to confirm the copy.'),
      TapPhase.handedOff=>(Icons.check_circle_outline,'Tap sent to Windows','You can move your phone away. Follow the photo transfer on your PC.'),
      TapPhase.failed=>(Icons.error_outline,'Transfer interrupted',message=='Stopped'?'Return to the remote and try again.':message),
      TapPhase.sending when !_desktop||phoneBluetooth=>(Icons.bluetooth,'Sending photo',
        'Keep the Android remote open near Skipper and stay connected to Wi-Fi.'),
      TapPhase.sending=>(Icons.bluetooth,'Sending photo','Keep Skipper near your PC until the transfer finishes.'),
      TapPhase.connecting=>(Icons.bluetooth,'Connecting',message),
      TapPhase.reading=>(Icons.nfc,'Tap Skipper',message.startsWith('Lift')?message:
        'Hold the back of your phone against the NFC mark until the app confirms the tap.'),
      TapPhase.waiting when message.startsWith('Tap rejected')=>(Icons.info_outline,'Check pairing','Scan the PC’s code again or check the pairing details. The PC is still listening.'),
      TapPhase.waiting when !showCode=>(Icons.phone_android,'Waiting for phone tap','On Android, choose Start NFC and tap Skipper.'),
      _ when !loaded=>(Icons.wifi,'Checking pairing…',''),
      _ when offline=>(Icons.wifi_off,'Connect to Wi-Fi','Join the same trusted private network as your phone, then refresh.'),
      _ when showCode=>(Icons.qr_code,'Scan with Android',running?
        'On Android, choose the NFC icon on Home. Scan this private code, then start NFC and tap Skipper.':
        'Scan this private code in Windows NFC remote. Choose Wait for tap here before starting NFC.'),
      _ when _desktop&&!paired=>(Icons.devices,'Pair your phone','Use the same trusted Wi-Fi network. Choose the NFC icon on Android’s Home screen.'),
      _ when _desktop&&phoneBluetooth=>(Icons.phone_android,'Ready for a tap',
        'Android will send the photo using its Bluetooth settings. Keep the phone near Skipper.'),
      _ when _desktop=>(Icons.phone_android,'Ready for a tap','Keep Skipper near your PC. After the tap, follow progress here. Library Sync handles photos.'),
      _ when needsScan=>(Icons.qr_code_scanner,'Pair with Windows','Join the same trusted Wi-Fi network. On your PC, choose File → Send to Skipper via phone NFC → Pair and wait for tap.'),
      _ when valid=>(Icons.computer,'Check your PC','Use ${address.text.trim()} only if it matches the PC waiting for your tap.'),
      _=>(Icons.nfc,'Ready to tap','Choose Wait for tap on your PC, then start NFC here. Keep the remote open until the app confirms the handoff or transfer.'),
    };
    final label=done?'Done':!loaded||offline?'Refresh':_desktop?
      (!paired?'Pair and wait for tap':failed?'Try again':'Wait for tap'):
      (needsScan?'Scan QR code':'Start NFC');
    final action=!loaded||offline?load:needsScan?scan:start;
    final animate=_operationArtworkEnabled(context);
    final heading=Padding(padding:_desktop?const EdgeInsets.fromLTRB(16,16,16,8):const EdgeInsets.fromLTRB(20,16,20,10),
      child:_desktop?Align(alignment:AlignmentDirectional.centerStart,
        child:Text(tr('Send to Skipper'),style:theme.titleLarge)):
        Text(tr('Windows NFC remote'),style:theme.titleMedium));
    final contents=Padding(padding:_desktop?const EdgeInsets.fromLTRB(16,8,16,12):const EdgeInsets.fromLTRB(20,8,20,12),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
            if(!showCode)...[
              AnimatedSwitcher(duration:animate?const Duration(milliseconds:180):Duration.zero,
                child:Container(key:ValueKey(icon),width:72,height:72,
                  decoration:BoxDecoration(color:_lilacWash,borderRadius:_panelRadius),
                  child:Stack(clipBehavior:Clip.none,alignment:Alignment.center,children:[
                    _StudioIcon(icon,size:34,color:_accentInk),
                    if(running)NeonFrame(
                      complete:false,animate:animate,lightweight:true,
                      waitingForTap:phase==TapPhase.waiting||phase==TapPhase.reading,onFinish:(){}),
                  ]))),
              const SizedBox(height:16),
            ],
            Semantics(liveRegion:true,header:true,child:Text(tr(title),textAlign:TextAlign.center,
              style:theme.titleLarge?.copyWith(fontWeight:FontWeight.w600))),
            if(detail.isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:Text(tr(detail),
              textAlign:TextAlign.center,style:theme.bodyMedium?.copyWith(color:_secondaryText,height:1.4))),
            const SizedBox(height:16),
            if(_desktop&&loaded)windowsConnectionSummary(failed),
            if(!loaded&&!failed)const LinearProgressIndicator(),
            if(phase==TapPhase.waiting)Padding(padding:const EdgeInsets.only(bottom:12),
              child:Row(children:[
                Expanded(child:LinearProgressIndicator(value:seconds/90,minHeight:4,
                  semanticsLabel:tr('Time remaining'),semanticsValue:trFormat('{seconds} seconds',{'seconds':seconds}))),
                SizedBox(width:_desktop?_gap:12),
                Text('${seconds}s',style:theme.labelLarge),
              ])),
            if(showCode)qr(),
            if(phase==TapPhase.sending&&percent!=null)panel([
              Text('$percent%',style:theme.headlineMedium),
              if(transferStats case final String stats)Text(stats,style:theme.bodySmall),
              SizedBox(height:_desktop?_gap:10),
              TweenAnimationBuilder<double>(tween:Tween(end:percent!/100),
                duration:animate?const Duration(milliseconds:300):Duration.zero,
                builder:(_,value,__)=>LinearProgressIndicator(value:value,minHeight:6,
                  borderRadius:BorderRadius.circular(6),semanticsLabel:tr('Photo transfer'))),
            ]),
            if(phase==TapPhase.accepted&&message.contains('\n'))
              ExpansionTile(title:Text(tr('Transfer details')),children:[
                SelectableText(message.split('\n').skip(1).join('\n'))]),
            if(Platform.isAndroid&&paired&&!running&&loaded)
              SwitchListTile(
                contentPadding:EdgeInsets.zero,
                title:Text(tr('Listen while locked')),
                subtitle:Text(tr('Get a notification from your paired PC. Unlock to tap Skipper. Uses battery and Wi-Fi.')),
                value:listening,
                onChanged:busy?null:(value)async{
                  setState(()=>busy=true);
                  try{
                    final active=await bridge.invokeMethod<bool>('tapListen',value)==true;
                    if(!mounted)return;
                    setState(()=>listening=active);
                    if(value&&!active)notice(context,tr('Allow notifications to receive NFC requests.'));
                  }on PlatformException{
                    if(mounted)notice(context,tr('Could not change NFC notifications.'));
                  }finally{if(mounted)setState(()=>busy=false);}
                }),
            if(!running&&!done&&loaded)...[
              if(!failed&&message.isNotEmpty)Text(tr(message),style:TextStyle(color:Theme.of(context).colorScheme.error)),
              if(!_desktop&&!paired)...[
                if(manual)fields(),
                TextButton(onPressed:busy?null:()=>setState((){
                  manual=!manual;
                  if(!manual){address.clear();code.clear();}
                }),child:Text(manual?'Use camera':'Enter manually')),
              ],
              if(_desktop||paired)options(),
            ],
      ]));
    final primary=FilledButton(
      onPressed:busy?null:done?dismiss:()=>perform(action),
      child:Text(tr(label)));
    final close=TextButton(onPressed:dismiss,child:Text(tr(running?'Stop and close':'Close')));
    final again=TextButton(onPressed:busy?null:()=>perform(start),child:Text(tr('Send again')));
    final actions=_desktop?Padding(padding:_WinSpace.panelInsets,child:LayoutBuilder(builder:(ctx,box){
      final stacked=box.maxWidth<340||MediaQuery.textScalerOf(ctx).scale(16)>20.8;
      final buttons=<Widget>[
        if(!done)close,
        if(phase==TapPhase.accepted)again,
        if(!running)primary,
      ];
      return stacked?Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,
        children:[for(int i=0;i<buttons.length;i++)...[
          if(i>0)const SizedBox(height:_WinSpace.related),buttons[i]]]):
        SizedBox(width:double.infinity,child:Wrap(key:const ValueKey('windows-tap-actions'),
          alignment:WrapAlignment.end,spacing:_WinSpace.related,runSpacing:_WinSpace.related,
          crossAxisAlignment:WrapCrossAlignment.center,children:buttons));
    })):Padding(padding:const EdgeInsets.all(14),child:Column(mainAxisSize:MainAxisSize.min,children:[
          if(!running)SizedBox(width:double.infinity,child:primary),
          if(!done)SizedBox(width:double.infinity,child:close),
    ]));
    final divider=Divider(height:1,color:_hairline);
    return Dialog(
      insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:24),
      backgroundColor:surface,shape:RoundedRectangleBorder(borderRadius:_desktop?_desktopPanelRadius:_panelRadius),
      child:SizedBox(width:424,child:LayoutBuilder(builder:(ctx,box){
        final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
        // At short or magnified sizes the header and fixed actions can
        // consume the whole dialog. Keep every control in one scrollable
        // column instead of clipping pair, retry, or close.
        final compact=box.maxHeight<340||box.maxHeight<220*scale;
        if(compact)return SingleChildScrollView(child:Column(
          mainAxisSize:MainAxisSize.min,children:[heading,contents,divider,actions]));
        return Column(mainAxisSize:MainAxisSize.min,children:[
          heading,Flexible(child:SingleChildScrollView(child:contents)),divider,actions,
        ]);
      })));
  }
}
