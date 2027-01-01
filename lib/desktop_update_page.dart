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
    unawaited(loadAccess());
  }
  bool accessBusy=true,hasAccess=false,accessError=false;
  Future<void> loadAccess()async{
    try{
      final saved=await WindowsReleaseAccess.saved();
      if(mounted)setState((){hasAccess=saved;accessError=false;accessBusy=false;});
    }catch(_){if(mounted)setState((){accessError=true;accessBusy=false;});}
  }
  Future<void> configureAccess({bool remove=false})async{
    if(accessBusy||checking||automatic.busy||automatic.saving)return;
    setState(()=>accessBusy=true);
    try{
      if(remove){
        final confirmed=await _motionActionDialog<bool>(context,(ctx)=>DesktopFormDialog(
          key:const ValueKey('windows-remove-release-access-dialog'),
          width:420,title:tr('Remove GitHub access'),
          content:Text(tr('This removes the saved token for all OpenReflection copies under this Windows account.')),
          actions:[
            TextButton(key:const ValueKey('windows-remove-release-access-cancel'),
              autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            FilledButton(key:const ValueKey('windows-remove-release-access-confirm'),
              onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Remove'))),
          ]),conserveMotion:false);
        if(confirmed!=true||!mounted||ModalRoute.isCurrentOf(context)!=true)return;
        if(!await WindowsReleaseAccess.remove())throw StateError('remove');
      }else{
        final value=await _motionActionDialog<String>(context,(_)=>const _WindowsAccessDialog(),conserveMotion:false);
        if(value==null||!mounted||ModalRoute.isCurrentOf(context)!=true)return;
        if(!await WindowsReleaseAccess.save(value))throw StateError('save');
      }
      if(!mounted)return;
      setState((){hasAccess=!remove;accessError=false;result=null;});
      if(!remove&&automatic.pending==null)await check();
    }catch(_){if(mounted)setState(()=>accessError=true);}
    finally{if(mounted)setState(()=>accessBusy=false);}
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
      case WindowsUpdateStatus.unavailable:return tr(hasAccess
          ?'No accessible release. Check token expiry, repository access and GitHub rate limits.'
          :'No accessible stable Windows release. Sign in to GitHub in your browser if needed.');
      case WindowsUpdateStatus.failed:return tr('Could not check for updates. Try again.');
      case WindowsUpdateStatus.invalid:return tr('Invalid Windows release information. Check in your browser.');
      case WindowsUpdateStatus.unknownVersion:return tr('Cannot compare the current version. Check the release in your browser.');
      case null:return tr('No update check yet');
    }
  }
  @override Widget build(BuildContext context){
    final release=result?.release;
    final waiting=automatic.busy||automatic.saving||checking||opening||accessBusy;
    final version=WindowsReleaseVersion.parse(service.installed);
    final theme=Theme.of(context);
    final versionStyle=theme.textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w600,
      fontFeatures:const [ui.FontFeature.tabularFigures()]);
    final detailStyle=highContrast?theme.textTheme.bodyMedium:
      theme.textTheme.bodySmall?.copyWith(color:theme.colorScheme.onSurfaceVariant);
    final pane=widget is _WindowsUpdatePane?widget as _WindowsUpdatePane:null;
    Widget group(String title,List<Widget> rows)=>_SettingsGroup(title,rows,
      target:pane?.target?.group==title?pane?.target:null,anchor:pane?.anchor);
    final groups=[
      group('Status',[
        Padding(padding:_WinSpace.panelInsets,child:LayoutBuilder(builder:(ctx,box){
          final paired=release!=null&&box.maxWidth>=420&&MediaQuery.textScalerOf(ctx).scale(16)<=20.8;
          Widget versionBlock(String key,IconData icon,String label,String value)=>Row(
            key:ValueKey(key),crossAxisAlignment:CrossAxisAlignment.start,children:[
              SizedBox(width:_WinSpace.icon,child:_StudioIcon(icon,size:_WinSpace.icon)),
              const SizedBox(width:_WinSpace.related),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(tr(label),style:theme.textTheme.titleSmall),
                const SizedBox(height:_WinSpace.micro),
                Text(value,style:versionStyle),
              ])),
            ]);
          final installed=versionBlock('windows-installed-version',Icons.info_outline,
            'Installed version',version?.toString()??tr('Version unavailable'));
          if(release==null)return installed;
          final latest=versionBlock('windows-latest-version',Icons.system_update_outlined,
            'Latest stable Windows release','OpenReflection ${release.version}');
          return paired?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Expanded(child:installed),const SizedBox(width:_WinSpace.group),Expanded(child:latest),
          ]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            installed,const SizedBox(height:_WinSpace.related),latest,
          ]);
        })),
        ListTile(key:const ValueKey('windows-updates-check'),
          leading:const _StudioIcon(Icons.refresh),
          title:Text(tr('Check for updates')),
          subtitle:Semantics(liveRegion:true,child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(status,style:theme.textTheme.bodyMedium?.copyWith(
                fontWeight:FontWeight.w600)),
              if(checking||automatic.busy||automatic.progress!=null)
                Padding(padding:const EdgeInsets.only(top:6),
                  child:LinearProgressIndicator(value:automatic.progress,minHeight:4)),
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
        if(release!=null)for(final asset in release.assets)ListTile(
          leading:_StudioIcon(asset.endsWith('.zip')?Icons.archive_outlined:Icons.install_desktop),
          title:Text(tr(asset.endsWith('.zip')?'Portable ZIP':'Windows x64 installer')),
          subtitle:SelectableText(asset,style:detailStyle)),
      ]),
      group('Read-only GitHub access',[
        ListTile(key:const ValueKey('windows-release-access'),
          leading:const _StudioIcon(Icons.lock_outline),
          title:Text(tr(hasAccess?'Replace GitHub token':'Set up private release access')),
          subtitle:Text(tr(hasAccess
              ?'Saved in Windows Credential Manager. Browser downloads still require GitHub sign-in.'
              :'Optional for private releases. Shared by OpenReflection copies under this Windows account.')),
          enabled:!waiting,onTap:waiting?null:()=>configureAccess()),
        if(hasAccess||accessError)ListTile(key:const ValueKey('windows-remove-release-access'),
          leading:const _StudioIcon(Icons.link_off),title:Text(tr('Remove GitHub access')),
          enabled:!waiting,onTap:waiting?null:()=>configureAccess(remove:true)),
        if(accessError)ListTile(title:Text(tr('Could not access Windows Credential Manager. Try again.'))),
      ]),

    ];
    if(pane!=null)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:groups);
    return Scaffold(
      appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr('Software updates'))),
      body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:groups)));
  }
}

class _WindowsAccessDialog extends StatefulWidget {
  const _WindowsAccessDialog();
  @override State<_WindowsAccessDialog> createState()=>_WindowsAccessDialogState();
}

class _WindowsAccessDialogState extends State<_WindowsAccessDialog>{
  final input=TextEditingController();
  bool invalid=false;
  @override void dispose(){input.dispose();super.dispose();}
  void save(){
    final value=input.text.trim();
    if(!WindowsReleaseAccess.valid(value)){setState(()=>invalid=true);return;}
    input.clear();
    Navigator.pop(context,value);
  }
  @override Widget build(BuildContext context)=>DesktopFormDialog(
    key:const ValueKey('windows-release-access-dialog'),
    width:420,title:tr('Read-only GitHub access'),
    content:Align(alignment:AlignmentDirectional.centerStart,widthFactor:1,
      child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),
        child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(tr('Create a fine-grained GitHub token for Cinnamoni/OpenReflection only. Grant read-only Contents permission. Windows Credential Manager stores the token on this PC.'),
          style:Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height:12),
        TextField(key:const ValueKey('windows-release-token'),controller:input,
          autofocus:true,obscureText:true,enableSuggestions:false,autocorrect:false,
          enableIMEPersonalizedLearning:false,autofillHints:null,
          onSubmitted:(_)=>save(),decoration:InputDecoration(
            prefixIcon:const _StudioIcon(Icons.lock_outline,size:18),
            labelText:tr('GitHub access token'),
            errorText:invalid?tr('Enter a fine-grained GitHub token.'):null)),
      ]))),
    actions:[
      TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr('Cancel'))),
      FilledButton(onPressed:save,child:Text(tr('Save'))),
    ]);
}
