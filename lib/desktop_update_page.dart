// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Separate Windows presentation: no Android bridge, APK, token or download.
class _WindowsSoftwareUpdatesState extends State<SoftwareUpdates>{
  final service=WindowsUpdateService.forPage();
  WindowsUpdateResult? result;
  bool checking=false,opening=false,openFailed=false;
  int generation=0;
  @override void dispose(){generation++;super.dispose();}
  Future<void> check()async{
    final ticket=++generation;
    setState((){checking=true;result=null;openFailed=false;});
    final reply=await service.check();
    if(!mounted||ticket!=generation)return;
    setState((){result=reply;checking=false;});
  }
  Future<void> open()async{
    if(opening)return;
    setState((){opening=true;openFailed=false;});
    final ok=await WindowsUpdateService.openRelease(result?.release);
    if(mounted)setState((){opening=false;openFailed=!ok;});
  }
  String get status{
    if(checking)return tr('Checking for updates…');
    switch(result?.status){
      case WindowsUpdateStatus.available:return tr('Update available');
      case WindowsUpdateStatus.current:return tr('No newer stable Windows release found');
      case WindowsUpdateStatus.unavailable:return tr('No accessible stable Windows release. Sign in to GitHub in your browser if needed.');
      case WindowsUpdateStatus.failed:return tr('Could not check for updates. Try again.');
      case WindowsUpdateStatus.invalid:return tr('Invalid Windows release information. Check in your browser.');
      case WindowsUpdateStatus.unknownVersion:return tr('Cannot compare the current version. Check the release in your browser.');
      case null:return tr('No update check yet');
    }
  }
  @override Widget build(BuildContext context){
    final release=result?.release;
    final version=WindowsReleaseVersion.parse(service.installed);
    return Scaffold(
      appBar:AppBar(title:Text(tr('Software updates'))),
      body:SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(_inset,8,_inset,24),children:[
        _SettingsGroup('Status',[
          ListTile(leading:const _StudioIcon(Icons.info_outline),
            title:Text(tr('Installed version')),subtitle:Text(version?.toString()??tr('Version unavailable'))),
          Padding(padding:const EdgeInsets.all(_inset),child:Column(
            crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Semantics(liveRegion:true,child:Text(status,style:Theme.of(context).textTheme.titleMedium)),
              if(checking)const Padding(padding:EdgeInsets.only(top:12),child:LinearProgressIndicator()),
            ])),
        ]),
        if(release!=null)_SettingsGroup('Latest stable Windows release',[
          ListTile(leading:const _StudioIcon(Icons.system_update_outlined),
            title:Text('OpenReflection ${release.version}')),
          for(final asset in release.assets)ListTile(
            leading:_StudioIcon(asset.endsWith('.zip')?Icons.archive_outlined:Icons.install_desktop),
            title:Text(tr(asset.endsWith('.zip')?'Portable ZIP':'Windows x64 installer')),
            subtitle:SelectableText(asset)),
        ]),
        _SettingsGroup('Updates',[
          Padding(padding:const EdgeInsets.all(_inset),child:Text(tr(
            'Open the official release in your browser. For a portable copy, close the app and extract the entire ZIP to a new folder. For an installed copy, use the Windows x64 installer. Nothing is downloaded or installed automatically.'))),
          if(openFailed)Padding(padding:const EdgeInsets.all(_inset),child:Semantics(liveRegion:true,
            child:Text(tr('Could not open the browser. Try again.')))),
          Padding(padding:const EdgeInsets.all(_inset),child:Column(
            crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              FilledButton.icon(key:const ValueKey('windows-updates-check'),onPressed:checking||opening?null:check,
                icon:const _StudioIcon(Icons.refresh),label:Text(tr('Check for updates'))),
              const SizedBox(height:8),
              OutlinedButton.icon(key:const ValueKey('windows-updates-open'),onPressed:checking||opening?null:open,
                icon:const _StudioIcon(Icons.open_in_new),label:Text(tr('Open official stable release'))),
            ])),
        ]),
      ])));
  }
}
