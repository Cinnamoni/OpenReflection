// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

const updateBridge=MethodChannel('org.openreflection/updates');

/// An independent settings page so downloads never block image rendering.
class SoftwareUpdates extends StatefulWidget{
  const SoftwareUpdates({super.key});
  @override State<SoftwareUpdates> createState()=>_desktop?_WindowsSoftwareUpdatesState():_SoftwareUpdatesState();
}
class _SoftwareUpdatesState extends State<SoftwareUpdates>{
  Map data={};
  Timer? poll;
  bool requesting=false,unavailable=false;
  String? pending;
  int requestId=0;
  bool get busy=>['checking','downloading','verifying'].contains(data['phase']);
  @override void initState(){super.initState();refresh();}
  @override void dispose(){poll?.cancel();super.dispose();}
  Future<void> refresh([String method='status',Object? arg])async{
    final id=++requestId;
    try{
      final next=await updateBridge.invokeMethod<Map>(method,arg);
      if(!mounted||id!=requestId)return;
      if(next==null)throw StateError('Update status unavailable');
      setState((){data=next;unavailable=false;});
      poll?.cancel();
      if(busy)poll=Timer(const Duration(milliseconds:350),()=>refresh());
    }catch(_){
      if(mounted&&id==requestId)setState(()=>unavailable=true);
    }
  }
  Future<void> action(String method,[Object? arg])async{
    if(requesting)return;
    setState((){requesting=true;pending=method;});
    try{
      // Flush polling before starting a command. The native worker owns the
      // download even when this screen is closed.
      poll?.cancel();
      await refresh(method,arg);
    }finally{if(mounted)setState((){requesting=false;pending=null;});}
  }
  bool get checkFailed=>['checkFailed','releaseUnavailable','authenticationFailed','credentialsFailed'].contains(data['error']);
  Future<void> editCredentials()async{
    final value=await showDialog<String>(context:context,builder:(_)=>const _UpdateCredentialDialog());
    if(!mounted||value==null||value.isEmpty)return;
    await action('credentials',value);
    if(mounted&&data['authenticated']==true&&!checkFailed)await action('check',true);
  }
  String get statusText{
    if(pending=='check')return tr('Checking for updates…');
    if(pending=='install')return tr('Verifying update…');
    switch(data['error']){
      case 'checkFailed':return tr('Could not check for updates. Try again.');
      case 'releaseUnavailable':return tr('GitHub releases are inaccessible. The repository may be private. Add read-only GitHub access or check in your browser.');
      case 'authenticationFailed':return tr('GitHub access was rejected. Check or replace your read-only access token.');
      case 'credentialsFailed':return tr('Could not save or read GitHub access. Enter a valid fine-grained token or remove access.');
      case 'downloadFailed':return tr('Download failed. Try again.');
      case 'verificationFailed':return tr('Update verification failed. Installation blocked.');
      case 'permissionRequired':return tr('Allow installs from OpenReflection in Android settings, then return and tap Install update.');
      case 'installFailed':return tr('Could not open the Android installer.');
    }
    switch(data['phase']){
      case 'checking':return tr('Checking for updates…');
      case 'downloading':return tr('Downloading update…');
      case 'verifying':return tr('Verifying update…');
      case 'ready':return tr('Update verified and ready to install.');
    }
    if(data['version']!=null)return tr('Update available');
    if((data['lastChecked']??0)>0)return tr('You are up to date');
    return tr('No update check yet');
  }
  String megabytes(num n)=>'${(n/1048576).toStringAsFixed(1)} MB';
  @override Widget build(BuildContext context){
    final size=(data['size'] as num?)??0,received=(data['downloaded'] as num?)??0;
    final progress=size>0?(received/size).clamp(0.0,1.0).toDouble():null;
    final canCheck=!busy&&!requesting;
    final checked=(data['lastChecked'] as int?)??0;
    final when=checked>0?DateTime.fromMillisecondsSinceEpoch(checked).toLocal():null;
    final updateAvailable=data['version']!=null&&data['supported']!=false&&!unavailable&&!checkFailed;
    final ready=data['phase']=='ready';
    final VoidCallback? check=canCheck?()=>action('check',true):null;
    final checkLabel=Text(tr('Check for updates'),textAlign:TextAlign.center);
    const buttonSpacing=EdgeInsets.symmetric(horizontal:_inset,vertical:12);
    return Scaffold(appBar:AppBar(title:Text(tr('Software updates'))),
      bottomNavigationBar:_SettingsActions([
        if(updateAvailable)...[
          OutlinedButton.icon(key:const ValueKey('updates-check'),
            style:OutlinedButton.styleFrom(minimumSize:const Size(0,52),padding:buttonSpacing,
              shape:const RoundedRectangleBorder(borderRadius:_panelRadius)),
            onPressed:check,
            icon:const _StudioIcon(Icons.refresh),label:checkLabel),
          const SizedBox(height:_gap),
        ],
        FilledButton.icon(key:const ValueKey('updates-primary'),
          style:FilledButton.styleFrom(minimumSize:const Size(0,52),padding:buttonSpacing),
          onPressed:updateAvailable?(canCheck?()=>action(ready?'install':'download'):null):check,
          icon:_StudioIcon(!updateAvailable?Icons.refresh:ready?Icons.system_update_alt:Icons.download),
          label:updateAvailable?_UpdatePrimaryLabel(ready:ready):checkLabel),
      ]),
      body:SafeArea(bottom:false,child:ListView(padding:const EdgeInsets.fromLTRB(_inset,8,_inset,24),children:[
        if(unavailable||data.isNotEmpty||requesting)
          _UpdateStatusSize(key:const ValueKey('updates-status-size'),
            child:unavailable?_SettingsGroup('Status',[
              ListTile(leading:const _StudioIcon(Icons.error_outline),title:Text(tr('Update service unavailable. Try again.'))),
            ]):_SettingsGroup('Status',[
          Padding(padding:const EdgeInsets.all(_inset),child:Column(
            crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(statusText,style:Theme.of(context).textTheme.titleMedium),
            if(pending=='check'||pending=='install'||data['phase']=='checking'||data['phase']=='verifying')const Padding(
              padding:EdgeInsets.only(top:12),child:LinearProgressIndicator()),
            if(data['version']!=null&&!checkFailed)...[
              const SizedBox(height:12),
              Text('OpenReflection ${data['version']} · ${megabytes(size)}'),
              if(data['phase']=='downloading')...[
                const SizedBox(height:_gap),_UpdateDownloadProgress(value:progress),
                const SizedBox(height:_gap),
                Text('${megabytes(received)} / ${megabytes(size)}'),
              ],
              const SizedBox(height:8),
              Text(tr(data['supported']==false?'This release requires an ARM64 Android device.':
                'Android will ask you to confirm installation. Your app data is kept.')),
            ]
          ])),
        ])),
        _SettingsGroup('Updates',[
          SwitchListTile(secondary:const _StudioIcon(Icons.update),title:Text(tr('Automatic update checks')),
            subtitle:Text(tr('Check GitHub daily when the app is opened.')),
            value:data['automatic']==true,
            onChanged:data.isEmpty||requesting||unavailable?null:(value)=>action('automatic',value)),
          ListTile(leading:const _StudioIcon(Icons.info_outline),title:Text(tr('Installed version')),
            subtitle:Text(data['installed']?.toString()??'—')),
          if(when!=null)ListTile(leading:const _StudioIcon(Icons.schedule),title:Text(tr('Last successful check')),
            subtitle:Text('${MaterialLocalizations.of(context).formatMediumDate(when)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(when))}')),
        ]),
        if(!unavailable&&!checkFailed&&data['version']!=null)_SettingsGroup('Release notes',[
          Padding(padding:const EdgeInsets.all(_inset),
            child:SizedBox(width:double.infinity,child:SelectableText(
              (data['notes'] as String?)?.isNotEmpty==true?data['notes'] as String:tr('No release notes provided')))),
        ]),
        _SettingsGroup('Read-only GitHub access',[
          ListTile(leading:const _StudioIcon(Icons.lock_outline),title:Text(tr(data['authenticated']==true?'Private release access token saved':'Set up private release access')),
            subtitle:Text(tr('Optional for private GitHub releases. No token is sent with image transfers.')),
            trailing:const _StudioIcon(Icons.chevron_right),onTap:canCheck&&!unavailable?editCredentials:null),
          if(data['authenticated']==true)ListTile(leading:const _StudioIcon(Icons.link_off),title:Text(tr('Remove GitHub access')),
            onTap:canCheck&&!unavailable?()=>action('credentials'):null),
        ]),
      ])));
  }
}



// Replace the real status immediately; ease only the changing card height.
// Omit AnimatedSize entirely for reduced motion (its zero-duration controller
// can otherwise request layout while the render object is laying itself out).
class _UpdateStatusSize extends StatelessWidget{
  final Widget child;
  const _UpdateStatusSize({super.key,required this.child});
  @override Widget build(BuildContext context)=>!_decorativeMotionEnabled(context)?child:
    AnimatedSize(duration:const Duration(milliseconds:_Motion.fast),
      curve:_Motion.settle,alignment:Alignment.topCenter,child:child);
}

// The primary action stays anchored even when a translated label wraps onto
// more lines than the next phase's label. Only the current label is exposed.
class _UpdatePrimaryLabel extends StatelessWidget{
  final bool ready;
  const _UpdatePrimaryLabel({required this.ready});
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(ctx,box){
    final style=DefaultTextStyle.of(ctx).style;
    final download=tr('Download update'),install=tr('Install update');
    final height=math.max(_linesHeight(ctx,download,style,box.maxWidth),
      _linesHeight(ctx,install,style,box.maxWidth)).ceilToDouble();
    return ConstrainedBox(constraints:BoxConstraints(minHeight:height),
      child:Align(alignment:Alignment.center,widthFactor:1,heightFactor:1,
        child:Text(ready?install:download,textAlign:TextAlign.center)));
  });
}

/// Ease only between confirmed download reports. The byte count and the
/// accessible percentage still reflect the latest native status immediately.
/// A restarted download or reduced-motion setting snaps to the real value.
class _UpdateDownloadProgress extends StatefulWidget{
  final double? value;
  const _UpdateDownloadProgress({required this.value});
  @override State<_UpdateDownloadProgress> createState()=>_UpdateDownloadProgressState();
}
class _UpdateDownloadProgressState extends State<_UpdateDownloadProgress>
    with SingleTickerProviderStateMixin{
  late final AnimationController animation=AnimationController(vsync:this,value:widget.value??0);
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(!_motionEnabled(context)){
      animation.stop();
      animation.value=widget.value??0;
    }
  }
  @override void didUpdateWidget(covariant _UpdateDownloadProgress old){
    super.didUpdateWidget(old);
    final next=widget.value;
    if(next==old.value)return;
    if(next==null||old.value==null||next<old.value!||!_motionEnabled(context)){
      animation.stop();
      animation.value=next??0;
    }else{
      animation.animateTo(next,duration:_motion(context,_Motion.normal),curve:_Motion.settle);
    }
  }
  @override void dispose(){animation.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final value=widget.value;
    if(value==null)return const LinearProgressIndicator();
    final percent=MaterialLocalizations.of(context).formatDecimal((value*100).round());
    return AnimatedBuilder(animation:animation,builder:(_,__)=>LinearProgressIndicator(
      value:animation.value,semanticsValue:'$percent%'));
  }
}

class _UpdateCredentialDialog extends StatefulWidget{
  const _UpdateCredentialDialog();
  @override State<_UpdateCredentialDialog> createState()=>_UpdateCredentialDialogState();
}
class _UpdateCredentialDialogState extends State<_UpdateCredentialDialog>{
  final controller=TextEditingController();
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AlertDialog(
    title:Text(tr('Read-only GitHub access')),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(tr('For a private repository, create a fine-grained GitHub token restricted to Cinnamoni/OpenReflection with Contents: Read-only. The token is encrypted on this phone.')),
      const SizedBox(height:12),
      TextField(key:const ValueKey('updates-credential-input'),controller:controller,
        obscureText:true,autocorrect:false,enableSuggestions:false,enableIMEPersonalizedLearning:false,
        decoration:InputDecoration(labelText:tr('GitHub access token'))),
    ])),
    actions:[
      TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr('Cancel'))),
      FilledButton(onPressed:()=>Navigator.pop(context,controller.text.trim()),child:Text(tr('Save'))),
    ]);
}
