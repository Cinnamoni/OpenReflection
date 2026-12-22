// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

const updateBridge=MethodChannel('org.openreflection/updates');

/// An independent settings page so downloads never block image rendering.
class SoftwareUpdates extends StatefulWidget{
  const SoftwareUpdates({super.key});
  @override State<SoftwareUpdates> createState()=>_SoftwareUpdatesState();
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
  String get statusText{
    if(pending=='check')return tr('Checking for updates…');
    if(pending=='install')return tr('Verifying update…');
    switch(data['error']){
      case 'checkFailed':return tr('Could not check for updates. Try again.');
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
    final enabled=!busy&&!requesting&&!unavailable;
    final checked=(data['lastChecked'] as int?)??0;
    final when=checked>0?DateTime.fromMillisecondsSinceEpoch(checked).toLocal():null;
    final updateAvailable=data['version']!=null&&data['supported']!=false&&!unavailable;
    return Scaffold(appBar:AppBar(title:Text(tr('Software updates'))),
      bottomNavigationBar:_SettingsActions([
        if(updateAvailable)
          FilledButton.icon(onPressed:enabled?()=>action(data['phase']=='ready'?'install':'download'):null,
            icon:Icon(data['phase']=='ready'?Icons.system_update_alt:Icons.download),
            label:Text(tr(data['phase']=='ready'?'Install update':'Download update')))
        else FilledButton.icon(onPressed:busy||requesting?null:()=>action('check',true),
          icon:const Icon(Icons.refresh),label:Text(tr('Check for updates'))),
      ]),
      body:SafeArea(bottom:false,child:ListView(padding:const EdgeInsets.fromLTRB(_inset,8,_inset,24),children:[
        _SettingsGroup('Updates',[
          SwitchListTile(secondary:const Icon(Icons.update),title:Text(tr('Automatic update checks')),
            subtitle:Text(tr('Check GitHub daily when the app is opened.')),
            value:data['automatic']==true,
            onChanged:data.isEmpty||requesting||unavailable?null:(value)=>action('automatic',value)),
          ListTile(leading:const Icon(Icons.info_outline),title:Text(tr('Installed version')),
            trailing:Text(data['installed']?.toString()??'—')),
          if(when!=null)ListTile(leading:const Icon(Icons.schedule),title:Text(tr('Last successful check')),
            subtitle:Text('${MaterialLocalizations.of(context).formatMediumDate(when)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(when))}')),
          if(updateAvailable)ListTile(leading:const Icon(Icons.refresh),title:Text(tr('Check for updates')),
            enabled:!busy&&!requesting,onTap:busy||requesting?null:()=>action('check',true)),
        ]),
        if(unavailable)_SettingsGroup('Status',[
          ListTile(leading:const Icon(Icons.error_outline),title:Text(tr('Update service unavailable. Try again.'))),
        ])
        else if(data.isNotEmpty||requesting)_SettingsGroup('Status',[
          Padding(padding:const EdgeInsets.all(_inset),child:Column(
            crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(statusText,style:Theme.of(context).textTheme.titleMedium),
            if(pending=='check'||pending=='install'||data['phase']=='checking'||data['phase']=='verifying')const Padding(
              padding:EdgeInsets.only(top:12),child:LinearProgressIndicator()),
            if(data['version']!=null)...[
              const SizedBox(height:12),
              Text('OpenReflection ${data['version']} · ${megabytes(size)}'),
              if(data['phase']=='downloading')...[
                const SizedBox(height:8),LinearProgressIndicator(value:progress),
                Text('${megabytes(received)} / ${megabytes(size)}'),
              ],
              const SizedBox(height:8),
              Text(tr(data['supported']==false?'This release requires an ARM64 Android device.':
                'Android will ask you to confirm installation. Your app data is kept.')),
            ]
          ])),
        ]),
        if(!unavailable&&data['version']!=null)_SettingsGroup('Release notes',[
          Padding(padding:const EdgeInsets.all(_inset),
            child:SelectableText((data['notes'] as String?)?.isNotEmpty==true?data['notes'] as String:tr('No release notes provided'))),
        ]),
      ])));
  }
}
