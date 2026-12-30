// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

class _WindowsUpdatePane extends SoftwareUpdates {
  final _SettingsHit? target;
  final GlobalKey anchor;
  const _WindowsUpdatePane(this.target,this.anchor);
}

/// Separate Windows presentation: independent of Android APK updates.
class _WindowsSoftwareUpdatesState extends State<SoftwareUpdates>{
  final automatic=WindowsAutomaticUpdates.instance;
  @override void initState(){
    super.initState();
    if(automatic.enabled)result=automatic.result;
    automatic.addListener(refreshAutomatic);
    unawaited(automatic.start());
  }
  void refreshAutomatic(){
    if(mounted)setState((){if(automatic.enabled)result=automatic.result;});
  }
  final service=WindowsUpdateService.forPage();
  WindowsUpdateResult? result;
  bool checking=false,opening=false,openFailed=false;
  int generation=0;
  @override void dispose(){automatic.removeListener(refreshAutomatic);generation++;super.dispose();}
  Future<void> check()async{
    if(automatic.enabled){
      await automatic.check(force:true);
      return;
    }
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
    if(automatic.pending!=null)return '${tr("Ready to install on exit")} · ${automatic.pending}';
    if(automatic.progress!=null)return tr('Downloading update…');
    if(automatic.busy||checking)return tr('Checking for updates…');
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
    final waiting=automatic.busy||automatic.saving||checking||opening;
    final version=WindowsReleaseVersion.parse(service.installed);
    final pane=widget is _WindowsUpdatePane?widget as _WindowsUpdatePane:null;
    Widget group(String title,List<Widget> rows)=>_SettingsGroup(title,rows,
      target:pane?.target?.group==title?pane?.target:null,anchor:pane?.anchor);
    final groups=[
      group('Status',[
        ListTile(leading:const _StudioIcon(Icons.info_outline),
          title:Text(tr('Installed version')),subtitle:Text(version?.toString()??tr('Version unavailable'))),
        ListTile(key:const ValueKey('windows-updates-check'),
          leading:const _StudioIcon(Icons.refresh),
          title:Text(tr('Check for updates')),
          subtitle:Semantics(liveRegion:true,child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(status),
              if(checking||automatic.busy||automatic.progress!=null)
                Padding(padding:const EdgeInsets.only(top:8),
                  child:LinearProgressIndicator(value:automatic.progress)),
            ])),
          enabled:!waiting&&automatic.pending==null,
          onTap:waiting||automatic.pending!=null?null:check),
      ]),
      group('Updates',[
        if(automatic.supported)SwitchListTile(key:const ValueKey('windows-automatic-updates'),
          secondary:const _StudioIcon(Icons.sync),
          title:Text(tr('Automatic updates')),
          subtitle:Text(tr('Check daily and download stable updates. Installation starts when you close OpenReflection. Turn this off to cancel a pending installation.')),
          value:automatic.enabled,onChanged:automatic.saving||checking?null:automatic.setEnabled),
        if(automatic.pending!=null)ListTile(leading:const _StudioIcon(Icons.install_desktop),
          title:Text(tr('Close all OpenReflection windows. Wait for Setup to finish before reopening.'))),
        if(automatic.failed)ListTile(leading:const _StudioIcon(Icons.error_outline),
          title:Text(tr('Automatic update unavailable. Retry or open the official release.'))),
        ListTile(key:const ValueKey('windows-updates-open'),
          leading:const _StudioIcon(Icons.open_in_new),
          title:Text(tr('Open official stable release')),
          subtitle:automatic.enabled?null:Text(tr(
            'Open the official release in your browser. For a portable copy, close the app and extract the entire ZIP to a new folder. For an installed copy, use the Windows x64 installer. Nothing is downloaded or installed automatically.')),
          enabled:!checking&&!opening,onTap:checking||opening?null:open),
        if(openFailed)ListTile(leading:const _StudioIcon(Icons.error_outline),
          title:Semantics(liveRegion:true,child:Text(tr('Could not open the browser. Try again.')))),
      ]),
      if(release!=null)_SettingsGroup('Latest stable Windows release',[
        ListTile(leading:const _StudioIcon(Icons.system_update_outlined),
          title:Text('OpenReflection ${release.version}')),
        for(final asset in release.assets)ListTile(
          leading:_StudioIcon(asset.endsWith('.zip')?Icons.archive_outlined:Icons.install_desktop),
          title:Text(tr(asset.endsWith('.zip')?'Portable ZIP':'Windows x64 installer')),
          subtitle:SelectableText(asset)),
      ]),
    ];
    if(pane!=null)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:groups);
    return Scaffold(
      appBar:AppBar(title:Text(tr('Software updates'))),
      body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:groups)));
  }
}
