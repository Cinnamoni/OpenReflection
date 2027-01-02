part of 'main.dart';

// Archive identifiers stay stable; display labels use the same localized
// names as the rest of the Library rather than raw file-group codes.
const _workspaceArchiveLabels={'projects':'Projects','favourites':'Favourites',
  'sent':'Sent photos','collages':'Saved collages','lut':'LUT','settings':'Settings'};

Future<bool?> _showLibraryStorage(BuildContext context,Map sizes,{bool showSettings=false,bool conserveMotion=false})async{
  if(Platform.isWindows||Platform.isAndroid){
    try{
      final bytes=await CollageStore.local().storageBytes();
      sizes={...sizes,'Saved collages':bytes};
    }catch(_){/* Other storage figures remain useful. */}
    if(!context.mounted)return null;
  }
  ModalRoute<dynamic>? route;
  final motion=conserveMotion?AnimationStyle.noAnimation:_sheetMotion(context);
  Widget builder(BuildContext ctx){
    route=ModalRoute.of(ctx);
    if(_desktop){
      final theme=Theme.of(ctx);
      final values=sizes.entries.where((e)=>e.value is num).toList();
      return SafeArea(child:ConstrainedBox(
        constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.78),
        // All summary rows and footer actions are mounted for keyboard
        // focus traversal, even when magnification requires scrolling.
        child:SingleChildScrollView(key:const ValueKey('windows-library-storage-summary'),
          padding:const EdgeInsetsDirectional.fromSTEB(20,16,20,12),
          child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(tr('Storage'),style:theme.textTheme.titleLarge),
            const SizedBox(height:6),
            Text(tr('Shared images count in each collection.'),style:theme.textTheme.bodyMedium?.copyWith(
              color:highContrast?theme.colorScheme.onSurface:theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height:12),
            LayoutBuilder(builder:(ctx,box){
              final columns=box.maxWidth>=300&&MediaQuery.textScalerOf(ctx).scale(16)<=20.8;
              final sizeStyle=theme.textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w600,
                fontFeatures:const [ui.FontFeature.tabularFigures()]);
              return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                for(final e in values)...[
                  const Divider(height:1),
                  Padding(key:ValueKey('windows-storage-row-${e.key}'),
                    padding:EdgeInsets.symmetric(vertical:columns?9:8),
                    child:columns?Row(children:[
                      Expanded(flex:3,child:Text(tr(e.key.toString()),style:theme.textTheme.bodyMedium)),
                      const SizedBox(width:12),
                      Expanded(flex:2,child:Text(_memoryLabel(e.value),textAlign:TextAlign.end,style:sizeStyle)),
                    ]):Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                      Text(tr(e.key.toString()),style:theme.textTheme.bodyMedium),
                      const SizedBox(height:4),
                      Text(_memoryLabel(e.value),style:sizeStyle),
                    ])),
                ],
                if(values.isNotEmpty)const Divider(height:1),
              ]);
            }),
            const SizedBox(height:12),
            Wrap(alignment:WrapAlignment.end,spacing:8,runSpacing:8,
              children:[
                TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close'))),
                if(showSettings)FilledButton.icon(
                  onPressed:()=>Navigator.pop(ctx,true),icon:const _StudioIcon(Icons.settings_outlined),
                  label:Text(tr('Photo library'))),
              ]),
          ]))));
    }
    return SafeArea(child:ConstrainedBox(
      constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.78),
      child:ListView(shrinkWrap:true,children:[
        ListTile(title:Text(tr('Storage')),subtitle:Text(tr('Shared images count in each collection.'))),
        for(final e in sizes.entries)if(e.value is num)
          LayoutBuilder(builder:(ctx,box){
            // Long labels and magnified sizes must not compete for the
            // narrow trailing slot. Keep the normal phone layout compact.
            final stacked=box.maxWidth<300||MediaQuery.textScalerOf(ctx).scale(16)>20.8;
            final amount=Text(_memoryLabel(e.value));
            return ListTile(key:ValueKey('android-storage-row-${e.key}'),
              title:Text(tr(e.key.toString())),
              subtitle:stacked?amount:null,trailing:stacked?null:amount);
          }),
        if(showSettings)Padding(padding:const EdgeInsets.all(16),child:FilledButton.icon(
          onPressed:()=>Navigator.pop(ctx,true),icon:const _StudioIcon(Icons.settings_outlined),
          label:Text(tr('Photo library')))),
      ])));
  }
  final result=await (_desktop?_desktopToolDialog<bool>(context,builder,width:460,
      conserveMotion:motion==AnimationStyle.noAnimation):
    _adaptiveTool<bool>(context:context,showDragHandle:true,isScrollControlled:true,
      sheetAnimationStyle:motion,builder:builder));
  // Library can open the storage settings from this sheet. Wait for
  // its actual departure so the next page never appears below a fading modal.
  await route?.completed;
  return result;
}

enum _SettingsCategory {
  appearance('Appearance',Icons.palette_outlined),
  frame('Frame & transfer',Icons.devices_outlined),
  editor('Editor & rendering',Icons.tune),
  tables('Colour tables',Icons.color_lens_outlined),
  camera('Camera calibration',Icons.photo_camera_outlined),
  library('Photo library',Icons.photo_library_outlined),
  looks('Saved looks',Icons.bookmarks_outlined),
  reading('Reading',Icons.menu_book_outlined),
  updates('Software updates',Icons.system_update_outlined),
  help('Help',Icons.help_outline);

  final String title;
  final IconData icon;
  const _SettingsCategory(this.title,this.icon);
}

class Workspace extends StatefulWidget{
  final Map<String,num>? edit;
  final Uint8List? proof;
  final Map catalog;
  final String? initialCategory;
  final bool storageOnly;
  final bool homeLibrary;
  const Workspace(this.edit,this.proof,{super.key,this.catalog=const {},this.initialCategory,this.homeLibrary=false,this.storageOnly=false});
  @override State<Workspace> createState()=>_WorkspaceState();
}
class _WorkspaceState extends State<Workspace>{
  Map settings={},presets={};
  _DesktopCpuStatus? desktopCpu;
  bool loading=false,initialLoading=true,profileMenuPending=false;
  bool professionalCalibration=false;
  Int32List? firstCalibrationSheet;
  int get chartPage=>professionalCalibration&&firstCalibrationSheet!=null?1:0;
  _SettingsCategory? category;
  final searchController=TextEditingController();
  final helpSearchController=TextEditingController();
  final searchFocus=FocusNode();
  final targetKey=GlobalKey();
  String query='';
  _SettingsHit? target;
  @override void initState(){
    super.initState();
    for(final page in _SettingsCategory.values){if(page.name==widget.initialCategory)category=page;}
    searchFocus.addListener(searchChanged);initialLoad();
  }
  void searchChanged(){if(mounted)setState((){});}
  @override void dispose(){
    for(final node in categoryFocus.values){node.dispose();}
    navigationScroll.dispose();
    preferencesFocus.dispose();
    searchFocus.dispose();searchController.dispose();helpSearchController.dispose();super.dispose();}
  void openHit(_SettingsHit hit,{bool focusMatch=false}){
    searchFocus.unfocus();
    if(_desktop&&query.isNotEmpty&&preferencesFocus.context!=null)clearFilter();
    if(!_desktop&&hit.page==_SettingsCategory.updates){
      openPage(context,const SoftwareUpdates());return;
    }
    _settingsRecent.removeWhere((r)=>r.page==hit.page&&r.label==hit.label);
    _settingsRecent.insert(0,hit);
    if(_settingsRecent.length>5)_settingsRecent.removeLast();
    setState((){category=hit.page;target=null;helpSearchController.clear();});
    if(hit.group.isNotEmpty){
      setState(()=>target=hit);
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(mounted&&targetKey.currentContext!=null){
          final anchor=targetKey.currentContext!;
          if(focusMatch&&target==hit){
            for(final node in preferencesFocus.traversalDescendants){
              var matches=false;
              node.context?.visitAncestorElements((element){
                matches=element==anchor;
                return !matches;
              });
              if(matches){node.requestFocus();break;}
            }
          }
          Scrollable.ensureVisible(anchor,alignment:.05,duration:_motion(context,220));
        }
      });
    }
  }
  Future<void> initialLoad()async{
    await load();
    if(mounted)setState(()=>initialLoading=false);
  }
  Future<void> load()async{
    try{
      final opts=(await bridge.invokeMethod<Map>('settings'))!;
      final cpu=_desktop?_DesktopCpuStatus.from(opts['desktopCpuBudget']):null;
      if(mounted){_readAppearance(opts);_readMotionSettings(opts);contrastMode.value=opts['highContrast']==true;}
      if(mounted)setState((){settings=opts;presets=jsonDecode(opts['presets']);desktopCpu=cpu;});
    }catch(e){if(mounted)notice(context,e);}
  }
  Future<void> task(Future<void> Function() work)async{
    if(loading)return;
    setState(()=>loading=true);
    try{await work();}catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>loading=false);}
  }
  void reader(String cmd)=>task(()async{
    final data=await bridge.invokeMethod<Map>(cmd);
    if(!mounted||data==null)return;
    try{await openPage(context,Reader(data,legacyEconomy:
      settings['constrained']==true||settings['renderBudget']=='Power saving'));}
    finally{await bridge.invokeMethod('closeBook');await load();}
  });
  void sample(String cmd)=>task(()async{
    final page=chartPage;
    final pro=professionalCalibration;
    final scan=await bridge.invokeMethod<Map>(cmd,pro?page:-2);
    if(!mounted||scan==null)return;
    try{
      if(await openPage<bool>(context,ChartReview(scan,edit:pro?null:widget.edit,
          requiredPage:pro?page:null))==true&&mounted){
        if(pro&&page==0){
          final samples=await bridge.invokeMethod<Int32List>('acceptSheet');
          if(samples==null||samples.length!=51)throw StateError('Measure all patches on sheet 1.');
          if(mounted)setState(()=>firstCalibrationSheet=samples);
        }else if(pro){
          await bridge.invokeMethod('applyProfessional',firstCalibrationSheet!);
          if(mounted)setState(()=>firstCalibrationSheet=null);
          await load();
        }else{
          await bridge.invokeMethod('apply',true);await load();
        }
      }
    }finally{await bridge.invokeMethod('releaseScan');}
  });
  Future<void> chooseTheme()async{
    ModalRoute<dynamic>? pickerRoute;
    final next=await (_desktop?_motionActionDialog<String>(context,(ctx)=>DesktopFormDialog(
      title:tr('Theme'),width:320,
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        for(final mode in _appearances)ListTile(
          key:ValueKey('windows-theme-$mode'),contentPadding:EdgeInsets.zero,
          leading:Container(width:32,height:32,decoration:BoxDecoration(
            borderRadius:BorderRadius.circular(6),border:Border.all(color:Theme.of(ctx).colorScheme.outline),
            color:mode=='Light'?const Color(0xfff6f4fa):mode=='OLED'?Colors.black:const Color(0xff302c3b)),
            child:_StudioIcon(mode=='Light'?Icons.light_mode_outlined:mode=='Dark'?Icons.dark_mode_outlined:Icons.contrast,
              size:_WinSpace.icon,color:mode=='Light'?const Color(0xff63329e):const Color(0xfff6f4fa))),
          title:Text(tr(mode)),selected:appearance.value==mode,
          subtitle:mode=='OLED'?Text(tr('Pure black backgrounds'),style:Theme.of(ctx).textTheme.bodySmall):null,
          trailing:appearance.value==mode?_StudioIcon(Icons.check_rounded,color:_accentInk,size:_WinSpace.icon):null,
          onTap:()=>Navigator.pop(ctx,mode)),
      ]),
      actions:[TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]),
      conserveMotion:conserveMotion):_adaptiveTool<String>(context:context,sheetAnimationStyle:_sheetMotion(context),useSafeArea:true,
      builder:(ctx){
        pickerRoute=ModalRoute.of(ctx);
        return SafeArea(child:ListView(shrinkWrap:true,padding:const EdgeInsets.fromLTRB(_inset,0,_inset,24),children:[
        Text(tr('Theme'),style:Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height:12),
        for(final mode in [..._appearances,if(!_desktop)'System'])ListTile(
          leading:Container(width:42,height:42,decoration:BoxDecoration(
            borderRadius:BorderRadius.circular(12),border:Border.all(color:_hairline),
            color:mode=='Light'?const Color(0xfff6f4fa):mode=='OLED'?Colors.black:const Color(0xff302c3b)),
            child:_StudioIcon(mode=='Light'?Icons.light_mode_outlined:mode=='Dark'?Icons.dark_mode_outlined:Icons.contrast,
              color:mode=='Light'?const Color(0xff63329e):accent)),
          title:Text(tr(mode)),selected:appearance.value==mode,
          subtitle:mode=='OLED'?Text(tr('Pure black backgrounds')):null,
          trailing:appearance.value==mode?_StudioIcon(Icons.check_rounded,color:_accentInk):null,
          onTap:()=>Navigator.pop(ctx,mode)),
      ]));}));
    if(!mounted||next==null||next==appearance.value)return;
    // Keep the picker and its scrim in the old theme until the exit has
    // finished. Recolouring the moving sheet causes a full-screen flash.
    await pickerRoute?.completed;
    if(!mounted||next==appearance.value)return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('setAppearance',next)!=true)throw StateError(tr('Could not save theme'));
      appearance.value=next;
    });
  }
  static const _nfcVibrationLevels={
    'off':'Off','gentle':'Gentle vibration','medium':'Medium vibration','strong':'Strong vibration',
  };
  String get nfcVibration=>_nfcVibrationLevels.containsKey(settings['nfcTapVibration'])?
    settings['nfcTapVibration'] as String:'medium';
  Future<void> chooseNfcVibration()async{
    final selected=nfcVibration;
    final next=await _motionActionDialog<String>(context,(ctx)=>AlertDialog(
      title:Text(tr('NFC tap vibration')),scrollable:true,
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr('Vibrate after a successful NFC tap in Transfer and NFC Remote. This confirms the tap, not the photo transfer.')),
        const SizedBox(height:8),
        for(final level in _nfcVibrationLevels.entries)RadioListTile<String>(
          key:ValueKey('nfc-vibration-${level.key}'),contentPadding:EdgeInsets.zero,
          title:Text(tr(level.value)),value:level.key,groupValue:selected,
          onChanged:(value)=>Navigator.pop(ctx,value)),
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]),
      conserveMotion:conserveMotion);
    if(!mounted||next==null||next==selected||!_nfcVibrationLevels.containsKey(next))return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('setting',{'key':'nfcTapVibration','value':next})!=true)
        throw StateError(tr('Could not save preferences'));
      await load();
    });
  }
  Future<void> chooseWindowsNotifications()async{
    var enabled=DesktopNotifications.enabled;
    final capability=DesktopNotifications.capability();
    final applied=await _motionActionDialog<bool>(context,(ctx)=>StatefulBuilder(
      builder:(ctx,update){
        final theme=Theme.of(ctx);
        final supporting=theme.textTheme.bodySmall?.copyWith(color:theme.colorScheme.onSurfaceVariant);
        return DesktopFormDialog(title:tr('Windows notifications'),width:420,
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            SwitchListTile(key:const ValueKey('windows-notifications-toggle'),contentPadding:EdgeInsets.zero,
              value:enabled,title:Text(tr('Notify when an export or batch finishes')),
              subtitle:Text(tr('Only when OpenReflection is inactive. Paused or cancelled batches do not notify.'),style:supporting),
              onChanged:(value)=>update(()=>enabled=value)),
            const SizedBox(height:_WinSpace.panel),
            const Divider(height:1),
            const SizedBox(height:_WinSpace.panel),
            FutureBuilder<DesktopNotificationStatus>(future:capability,builder:(_,snapshot){
              final status=snapshot.data;
              return Semantics(liveRegion:true,child:Row(
                crossAxisAlignment:CrossAxisAlignment.start,children:[
                  ExcludeSemantics(child:_StudioIcon(
                    status==null?Icons.hourglass_empty:status==DesktopNotificationStatus.ready?Icons.check_circle_outline:Icons.info_outline,
                    size:_WinSpace.icon,color:theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(width:_WinSpace.related),
                  Expanded(child:Text(tr(status==null?'Checking Windows notification availability':
                    status==DesktopNotificationStatus.ready?'Windows notifications available. Delivery depends on Windows settings.':
                    status==DesktopNotificationStatus.blocked?'Windows is currently blocking notifications.':
                    'Windows notifications unavailable. Use the installed app with its Start menu shortcut.'),
                    key:const ValueKey('windows-notifications-status'),style:theme.textTheme.bodyMedium)),
                ]));
            }),
            const SizedBox(height:_WinSpace.related),
            Padding(padding:const EdgeInsetsDirectional.only(start:_WinSpace.icon+_WinSpace.related),
              child:Text(tr('Notifications are generic and never include image names or file paths.'),style:supporting)),
          ]),
          actions:[TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            FilledButton(key:const ValueKey('windows-notifications-apply'),
              onPressed:()=>Navigator.pop(ctx,enabled),child:Text(tr('Apply')))],
        );
      }),conserveMotion:conserveMotion);
    if(!mounted||applied==null)return;
    await task(()async{
      if(!await DesktopNotifications.save(applied,(value)=>bridge.invokeMethod<bool>('saveDesktopNotifications',value)))
        throw StateError(tr('Could not save preferences'));
    });
  }
  Future<void> chooseWindowsAppearance()async{
    var next=_desktopVisual;
    final applied=await _motionActionDialog<DesktopVisualSettings>(context,(ctx)=>StatefulBuilder(
      builder:(ctx,update){
        final theme=Theme.of(ctx);
        Widget choices(String id,String label,List<String> values,String selected,ValueChanged<String?> changed)=>
          Column(key:ValueKey('windows-appearance-$id'),mainAxisSize:MainAxisSize.min,
            crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Text(tr(label),style:theme.textTheme.titleSmall),
              const SizedBox(height:_WinSpace.micro),
              for(final value in values)RadioListTile<String>(
                key:ValueKey('windows-appearance-$id-$value'),contentPadding:EdgeInsets.zero,
                value:value,groupValue:selected,selected:value==selected,title:Text(tr(value)),
                onChanged:changed),
          ]);
        final styles=choices('style','Style',DesktopVisualSettings.styles,next.style,
          (value)=>update(()=>next=next.copyWith(style:value)));
        final densities=choices('density','Interface density',DesktopVisualSettings.densities,next.density,
          (value)=>update(()=>next=next.copyWith(density:value)));
        final media=MediaQuery.of(ctx);
        final columns=media.size.width-media.padding.horizontal>=640&&media.textScaler.scale(16)<=18;
        return DesktopFormDialog(
          title:tr('Windows appearance'),width:560,
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            if(columns)Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Expanded(child:styles),const SizedBox(width:_WinSpace.group),Expanded(child:densities),
            ])else ...[styles,const SizedBox(height:_WinSpace.group),densities],
            const SizedBox(height:_WinSpace.related),
            const Divider(height:1),
            const SizedBox(height:_WinSpace.related),
            SwitchListTile(key:const ValueKey('windows-appearance-accent'),contentPadding:EdgeInsets.zero,
              title:Text(tr('Use Windows accent colour')),value:next.systemAccent,
              onChanged:next.fluent?(value)=>update(()=>next=next.copyWith(systemAccent:value)):null),
            SwitchListTile(key:const ValueKey('windows-appearance-mica'),contentPadding:EdgeInsets.zero,
              title:Text(tr('Mica title bar')),value:next.mica,
              subtitle:Text(tr('Requires Windows 11 22H2 or later and transparency effects. The image area stays opaque.'),
                style:theme.textTheme.bodySmall),
              onChanged:next.fluent?(value)=>update(()=>next=next.copyWith(mica:value)):null),
          ]),
          actions:[TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            FilledButton(onPressed:()=>Navigator.pop(ctx,next),child:Text(tr('Apply')))],
        );
      }),conserveMotion:conserveMotion);
    if(!mounted||applied==null)return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('saveDesktopVisual',jsonEncode(applied.toJson()))!=true)
        throw StateError(tr('Could not save theme'));
      _setDesktopVisual(applied);
      await _refreshWindowsSystemAppearance();
      if(mounted&&applied.fluent&&applied.mica&&!_micaApplied){
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:Text(tr('Mica is unavailable. Using the standard Windows title bar.'))));
      }
    });
  }
  Map? profileCatalog;
  String get openingProfileDetail{
    final name=preferredOpeningProfile(settings);
    if(name.startsWith('look:')&&presets.containsKey(name.substring(5)))return name.substring(5);
    final known=profileCatalog??widget.catalog;
    final selected=known.isEmpty?name:effectiveOpeningProfile(known,name);
    return selected==name?catalogDisplayName('Profile',name):
      trFormat('{profile} (selected profile unavailable)',{'profile':catalogDisplayName('Profile',selected)});
  }
  Future<void> chooseDefaultProfile()async{
    // Settings can change the availability of optional profiles while open.
    List<String>? available;
    await task(()async{
      final latest=await bridge.invokeMethod<Map>('catalog')??widget.catalog;
      if(!mounted)return;
      setState(()=>profileCatalog=latest);
      final choices=openingProfileChoices(latest);
      if(choices.isEmpty)throw StateError(tr('No profiles available'));
      available=choices;
    });
    if(!mounted||available==null)return;
    final choices=available!;
    final preferred=preferredOpeningProfile(settings);
    final selected=preferred.startsWith('look:')&&presets.containsKey(preferred.substring(5))
      ?preferred:effectiveOpeningProfile(profileCatalog??widget.catalog,preferred);
    final next=await (_desktop?_motionActionDialog<String>(context,(ctx){
      final theme=Theme.of(ctx),colors=theme.colorScheme;
      final secondary=highContrast?colors.onSurface:colors.onSurfaceVariant;
      Widget option(String value,String label,{bool look=false})=>RadioListTile<String>(
        key:ValueKey('windows-opening-profile-$value'),value:value,groupValue:selected,selected:selected==value,
        contentPadding:_WinSpace.rail,title:Text(label),
        secondary:look?const _StudioIcon(Icons.bookmark_outline,size:_WinSpace.icon):null,
        onChanged:(value)=>Navigator.pop(ctx,value));
      Widget choicesPanel(List<Widget> rows)=>DecoratedBox(
        decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:_desktopPanelRadius),
        child:Column(mainAxisSize:MainAxisSize.min,children:rows));
      return DesktopFormDialog(title:tr('Default profile'),width:440,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(tr('Used for new photos only. Saved projects and looks keep their own settings.'),
            style:theme.textTheme.bodyMedium?.copyWith(color:secondary)),
          if(preferred!=selected)...[
            const SizedBox(height:_WinSpace.related),
            Text(trFormat('The selected profile is unavailable. New photos use {profile} instead.',
              {'profile':catalogDisplayName('Profile',selected)}),style:theme.textTheme.bodyMedium),
          ],
          if(presets.isNotEmpty)...[
            const SizedBox(height:_WinSpace.group),
            Text(tr('Saved looks'),style:theme.textTheme.titleSmall),
            const SizedBox(height:_WinSpace.micro),
            choicesPanel([for(final name in presets.keys)option('look:$name',name as String,look:true)]),
          ],
          const SizedBox(height:_WinSpace.group),
          Text(tr('Profile'),style:theme.textTheme.titleSmall),
          const SizedBox(height:_WinSpace.micro),
          choicesPanel([for(final name in choices)option(name,catalogDisplayName('Profile',name))]),
        ]),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]);
    },conserveMotion:conserveMotion):_adaptiveTool<String>(context:context,sheetAnimationStyle:_sheetMotion(context),useSafeArea:true,
      isScrollControlled:true,showDragHandle:true,backgroundColor:surface,
      builder:(ctx)=>FractionallySizedBox(heightFactor:.86,child:SafeArea(
        child:ListView(padding:const EdgeInsets.fromLTRB(_inset,0,_inset,24),children:[
          Text(tr('Default profile'),style:Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height:8),
          Text(tr('Used for new photos only. Saved projects and looks keep their own settings.')),
          if(preferred!=selected)Padding(padding:const EdgeInsets.only(top:8),
            child:Text(trFormat('The selected profile is unavailable. New photos use {profile} instead.',{'profile':catalogDisplayName('Profile',selected)}))),
          const SizedBox(height:8),
          for(final name in presets.keys)RadioListTile<String>(
            title:Text(name),secondary:const _StudioIcon(Icons.bookmark_outline),value:'look:$name',groupValue:selected,
            contentPadding:EdgeInsets.zero,onChanged:(value)=>Navigator.pop(ctx,value)),
          for(final name in choices)RadioListTile<String>(
            title:Text(catalogDisplayName('Profile',name)),value:name,groupValue:selected,
            contentPadding:EdgeInsets.zero,
            onChanged:(value)=>Navigator.pop(ctx,value)),
        ])))));
    if(!mounted||next==null)return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('setDefaultProfile',next)!=true)
        throw StateError(tr('Could not save default profile'));
      await load();
    });
  }
  String get derivativePreference=>settings['derivativeBasePreference'] as String? ?? 'Skipper Refined';
  String get derivativeBase=>settings['derivativeBase'] as String? ??
      (derivativePreference!='Automatic'&&derivativeChoices.contains(derivativePreference)
        ?derivativePreference:(measured?'My Frame':'Skipper'));
  String derivativeLabel(String name)=>name=='Automatic'?tr(name):catalogDisplayName('Color',name);
  List<String> get derivativeChoices=>settings['derivativeBaseOptions'] is List?
    (settings['derivativeBaseOptions'] as List).whereType<String>().toList():
    ['Automatic','Skipper','Ideal','Skipper Refined',if(measured)'My Frame',if(settings['privatePlus']==true)'Imported'];
  String get derivativeDetail=>!derivativeChoices.contains(derivativePreference)?
    trFormat('Selected base unavailable. Using {table} instead.',{'table':derivativeLabel(derivativeBase)}):
    '${derivativeLabel(derivativePreference)} · ${tr('Creative colour tables inherit the selected base LUT.')}';
  Future<void> chooseDerivativeBase()async{
    final choices=derivativeChoices;
    final preferred=derivativePreference;
    final selected=choices.contains(preferred)?preferred:'Automatic';
    final next=await (_desktop?_motionActionDialog<String>(context,(ctx){
      final theme=Theme.of(ctx),colors=theme.colorScheme;
      final secondary=highContrast?colors.onSurface:colors.onSurfaceVariant;
      return DesktopFormDialog(title:tr('Derivative base'),width:420,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(tr('Creative colour tables inherit the selected base LUT.'),
            style:theme.textTheme.bodyMedium?.copyWith(color:secondary)),
          if(!choices.contains(preferred))...[
            const SizedBox(height:_WinSpace.related),
            DecoratedBox(decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
              borderRadius:_desktopPanelRadius),child:Padding(padding:_WinSpace.panelInsets,
                child:Text(trFormat('Selected base unavailable. Using {table} instead.',
                  {'table':derivativeLabel(derivativeBase)}),style:theme.textTheme.bodyMedium))),
          ],
          const SizedBox(height:_WinSpace.group),
          DecoratedBox(decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
            borderRadius:_desktopPanelRadius),
            child:Column(mainAxisSize:MainAxisSize.min,children:[
              for(final choice in choices)RadioListTile<String>(
                key:ValueKey('windows-derivative-base-$choice'),value:choice,groupValue:selected,
                selected:choice==selected,contentPadding:_WinSpace.rail,title:Text(derivativeLabel(choice)),
                subtitle:choice=='Automatic'?Text(trFormat('Based on {table}',
                  {'table':derivativeLabel(choices.contains('My Frame')?'My Frame':'Skipper')})):null,
                onChanged:(value)=>Navigator.pop(ctx,value)),
            ])),
        ]),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]);
    },conserveMotion:conserveMotion):_adaptiveTool<String>(context:context,sheetAnimationStyle:_sheetMotion(context),
      useSafeArea:true,isScrollControlled:true,showDragHandle:true,backgroundColor:surface,
      builder:(ctx)=>SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(_inset,0,_inset,24),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(tr('Derivative base'),style:Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height:8),
          Text(tr('Creative colour tables inherit the selected base LUT.')),
          if(!choices.contains(preferred))Padding(padding:const EdgeInsets.only(top:8),
            child:Text(trFormat('Selected base unavailable. Using {table} instead.',{'table':derivativeLabel(derivativeBase)}))),
          for(final choice in choices)RadioListTile<String>(
            value:choice,groupValue:selected,contentPadding:EdgeInsets.zero,title:Text(derivativeLabel(choice)),
            subtitle:choice=='Automatic'?Text(trFormat('Based on {table}',{'table':derivativeLabel(choices.contains('My Frame')?'My Frame':'Skipper')})):null,
            onChanged:(value)=>Navigator.pop(ctx,value)),
        ])))));
    if(!mounted||next==null||next==preferred)return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('setDerivativeBase',next)!=true)throw StateError(tr('Could not save preferences'));
      await load();
    });
  }
  int get projectLimit{
    final value=settings['projectLimit'];
    return value is int&&value>0&&value<=10000?value:0;
  }

  String get projectLimitDetail=>projectLimit==0?tr('Disabled'):
    trFormat('Keep {count} projects + favourites',{'count':projectLimit});

  Future<void> chooseSentLimit()async{
    ModalRoute<dynamic>? route;
    final limit=await (_desktop?_motionActionDialog<int>(context,(ctx){
      final selected=settings['sentLimit']??24;
      return DesktopFormDialog(title:tr('Export history limit'),width:320,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          for(final n in [12,24,48,100,0])RadioListTile<int>(
            key:ValueKey('windows-sent-limit-$n'),value:n,groupValue:selected,selected:n==selected,
            title:Text(n==0?tr('Unlimited'):'$n',textDirection:n==0?null:TextDirection.ltr),
            onChanged:(value)=>Navigator.pop(ctx,value)),
        ]),
        actions:[TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))]);
    },conserveMotion:conserveMotion):_adaptiveTool<int>(context:context,showDragHandle:true,
      sheetAnimationStyle:conserveMotion?AnimationStyle.noAnimation:_sheetMotion(context),
      builder:(ctx){
        route=ModalRoute.of(ctx);
        return SafeArea(child:ListView(shrinkWrap:true,children:[
          for(final n in [12,24,48,100,0])RadioListTile<int>(value:n,groupValue:settings['sentLimit']??24,
            title:Text(n==0?tr('Unlimited'):'$n'),onChanged:(v)=>Navigator.pop(ctx,v))
        ]));
      }));
    // Keep the outgoing picker and its original selection stable until it closes.
    await route?.completed;
    if(!mounted||limit==null)return;
    await task(()async{
      if(await bridge.invokeMethod('sentLimit',limit)!=true)throw StateError(tr('Could not save project limit'));
      await load();
    });
  }
  Future<void> storageOverview()async{
    await task(()async{
      final sizes=await bridge.invokeMethod<Map>('libraryStorage');
      if(!mounted||sizes==null)return;
      await _showLibraryStorage(context,sizes,conserveMotion:_visualConserve(
        settings['constrained']==true||settings['renderBudget']=='Power saving'));
    });
  }
  Future<void> chooseProjectLimit()async{
    final form=GlobalKey<FormState>();
    var input=(projectLimit==0?100:projectLimit).toString();
    Widget fields(BuildContext ctx,{required bool desktop})=>Form(key:form,child:Column(
      mainAxisSize:MainAxisSize.min,crossAxisAlignment:desktop?CrossAxisAlignment.stretch:CrossAxisAlignment.start,children:[
      Text(tr('Older projects move to Recently deleted for seven days. Favourites, original photos and Sent are excluded.'),
        style:desktop?Theme.of(ctx).textTheme.bodyMedium:null),
      const SizedBox(height:_WinSpace.group),
      TextFormField(key:const ValueKey('project-limit-input'),initialValue:input,
        textDirection:desktop?TextDirection.ltr:null,
        decoration:InputDecoration(labelText:tr('Projects to keep')),
        keyboardType:TextInputType.number,inputFormatters:[FilteringTextInputFormatter.digitsOnly],
        onChanged:(value)=>input=value,
        validator:(value){
          final number=int.tryParse(value??'');
          return number==null||number<1||number>10000?tr('Enter a number from 1 to 10000'):null;
        }),
    ]));
    List<Widget> actions(BuildContext ctx,{required bool desktop})=>[
      if(projectLimit>0)
        if(desktop)OutlinedButton(onPressed:()=>Navigator.pop(ctx,0),child:Text(tr('Turn off')))
        else TextButton(onPressed:()=>Navigator.pop(ctx,0),child:Text(tr('Turn off'))),
      TextButton(autofocus:desktop,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
      FilledButton(onPressed:(){if(form.currentState!.validate())Navigator.pop(ctx,int.parse(input));},
        child:Text(tr('Save'))),
    ];
    final next=await (_desktop?_motionActionDialog<int>(context,(ctx)=>DesktopFormDialog(
      title:tr('Auto-delete old projects'),width:420,content:fields(ctx,desktop:true),
      actions:actions(ctx,desktop:true)),conserveMotion:conserveMotion):
      showDialog<int>(context:context,builder:(ctx)=>AlertDialog(
        title:Text(tr('Auto-delete old projects')),
        content:SingleChildScrollView(child:fields(ctx,desktop:false)),
        actions:actions(ctx,desktop:false))));
    if(!mounted||next==null||next==projectLimit)return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('setProjectLimit',next)!=true)
        throw StateError(tr('Could not save project limit'));
      await load();
    });
  }

  Widget toggle(String key,String title,IconData icon,{String? detail,bool enabled=true})=>SwitchListTile(
    secondary:_StudioIcon(icon),title:Text(tr(title)),subtitle:detail==null?null:Text(tr(detail)),
    contentPadding:const EdgeInsets.symmetric(horizontal:_inset,vertical:4),
    value:settings[key]==true,
    onChanged:enabled&&!loading?(v)=>task(()async{
      await bridge.invokeMethod('setting',{'key':key,'value':v});
      await load();
    }):null);

  Map get workspaceList=>jsonDecode(settings['workspaces']??'{}');
  Map get notes=>jsonDecode(settings['profileNotes']??'{}');
  Widget? desktopLookDetails(String name){
    final theme=Theme.of(context);
    final isDefault=settings['defaultProfile']=='look:$name';
    final detail=notes[name] as String? ?? (hasEdit?null:tr('Open a photo to apply this look.'));
    if(!isDefault&&detail==null)return null;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
      if(isDefault)Text(tr('Default profile'),key:ValueKey('windows-look-default-$name'),
        style:theme.textTheme.labelMedium?.copyWith(fontWeight:FontWeight.w600,color:theme.colorScheme.onSurface)),
      if(isDefault&&detail!=null)const SizedBox(height:_WinSpace.micro),
      if(detail!=null)Text(detail,key:ValueKey('windows-look-detail-$name'),
        style:theme.textTheme.bodySmall),
    ]);
  }
  Future<void> manageProfile(String name,String action,Future<dynamic>? menuExit)async{
    if(loading||profileMenuPending)return;
    setState(()=>profileMenuPending=true);
    try{
      // Keep the list and its material stationary until the options menu
      // leaves. A native write or another modal must not start under it.
      await menuExit;
      final life=WidgetsBinding.instance.lifecycleState;
      if(!mounted||category!=_SettingsCategory.looks||!presets.containsKey(name)||
          ModalRoute.isCurrentOf(context)!=true||
          (life!=null&&life!=AppLifecycleState.resumed&&life!=AppLifecycleState.detached))return;
      final profiles=Map.of(presets),meta=notes;
      String? opening;
      if(action=='Rename'||action=='Duplicate'){
        final next=await _nameDialog(context,tr(action),initial:name,conserveMotion:conserveMotion);
        if(!mounted||next==null||next.trim().isEmpty||next==name)return;
        if(profiles.containsKey(next))throw StateError(tr('Choose a different name'));
        profiles[next]=profiles[name];
        if(meta.containsKey(name))meta[next]=meta[name];
        if(action=='Rename'){
          profiles.remove(name);meta.remove(name);
          if(settings['defaultProfile']=='look:$name')opening='look:$next';
        }
      }else if(action=='Description'){
        final detail=await _nameDialog(context,tr(action),initial:meta[name]??'',conserveMotion:conserveMotion);
        if(!mounted||detail==null)return;
        meta[name]=detail;
      }else if(action=='Default profile'){opening='look:$name';}
      else if(action=='Move to top'){
        final rest=Map.of(profiles)..remove(name);
        profiles..clear()..[name]=presets[name]..addAll(rest);
      }else if(action=='Update from current edit'){
        final ok=await _motionActionDialog<bool>(context,(ctx){
          if(!_desktop)return AlertDialog(title:Text(name),
            actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
              FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr(action)))]);
          final theme=Theme.of(ctx);
          return DesktopFormDialog(title:tr('Replace'),width:420,
            content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                const _StudioIcon(Icons.tune,size:_WinSpace.icon),
                const SizedBox(width:_WinSpace.related),
                Expanded(child:Text(tr('Current edit'),style:theme.textTheme.titleSmall)),
              ]),
              Padding(padding:const EdgeInsetsDirectional.only(start:_WinSpace.icon+_WinSpace.related,
                top:_WinSpace.micro,bottom:_WinSpace.micro),
                child:Align(alignment:AlignmentDirectional.centerStart,
                  child:_StudioIcon(Icons.arrow_downward,size:_WinSpace.icon,color:theme.colorScheme.onSurfaceVariant))),
              Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                const _StudioIcon(Icons.bookmark_outline,size:_WinSpace.icon),
                const SizedBox(width:_WinSpace.related),
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(tr('Preset name'),style:theme.textTheme.titleSmall),
                  const SizedBox(height:_WinSpace.micro),
                  Text(name,key:const ValueKey('windows-update-look-name'),style:theme.textTheme.bodyMedium),
                ])),
              ]),
            ]),
            actions:[
              TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
              FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Replace'))),
            ]);
        },conserveMotion:conserveMotion);
        if(!mounted||ok!=true||_desktop&&ModalRoute.isCurrentOf(context)!=true)return;
        profiles[name]=Map.of(widget.edit!)..removeWhere((k,_)=>_framing.contains(k)||k.startsWith('@'));
      }
      await task(()async{
        if(await bridge.invokeMethod<bool>('profileManager',{'profiles':jsonEncode(profiles),
          'notes':jsonEncode(meta),if(opening!=null)'default':opening})!=true)throw StateError(tr('Could not save profile'));
        await load();
      });
    }catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>profileMenuPending=false);}
  }
  void backupWorkspace(bool restore)=>task(()async{
    final groups=_workspaceArchiveLabels.keys.toSet();
    final selected={...groups};
    final ok=await _motionActionDialog<bool>(context,(ctx)=>StatefulBuilder(builder:(ctx,refresh){
      final title=tr(restore?'Restore workspace':'Back up workspace');
      final warning=tr(restore?'Only open your own backups. Existing files or conflicting settings stop the restore.':
        'This unencrypted ZIP contains private images, projects and settings. Store it securely.');
      void select(String group,bool? on)=>refresh((){if(on==true){selected.add(group);}else{selected.remove(group);}});
      final actions=<Widget>[
        TextButton(autofocus:_desktop,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
        FilledButton(onPressed:selected.isEmpty?null:()=>Navigator.pop(ctx,true),child:Text(tr('Continue'))),
      ];
      if(_desktop){
        return DesktopFormDialog(title:title,width:440,
          content:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
            Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              const _StudioIcon(Icons.info_outline,size:_WinSpace.icon),
              const SizedBox(width:_WinSpace.related),
              Expanded(child:Text(warning)),
            ]),
            ...[
              const SizedBox(height:_WinSpace.group),const Divider(height:1),
              const SizedBox(height:_WinSpace.micro),
              for(final group in groups)CheckboxListTile(
                key:ValueKey('windows-archive-group-$group'),contentPadding:EdgeInsets.zero,
                controlAffinity:ListTileControlAffinity.leading,
                title:Text(tr(_workspaceArchiveLabels[group]!)),value:selected.contains(group),
                onChanged:(on)=>select(group,on)),
            ],
          ]),actions:actions);
      }
      return AlertDialog(title:Text(title),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          Text(warning),
          for(final group in groups)CheckboxListTile(title:Text(tr(_workspaceArchiveLabels[group]!)),value:selected.contains(group),
            onChanged:(on)=>select(group,on)),
        ])),actions:actions);
    }),conserveMotion:conserveMotion);
    // Native file selection must not open beneath a departing archive dialog.
    if(ok!=true||!mounted||ModalRoute.isCurrentOf(context)!=true)return;
    if(await bridge.invokeMethod<bool>(restore?'workspaceRestore':'workspaceSave',selected.toList())!=true)return;
    await load();
    if(mounted)notice(context,tr(restore?'Workspace restored. Restart the app to refresh all views.':'Backup saved'));
  });
  void storePreset()=>task(()async{
    if(await saveLook(context,presets,widget.edit!) && mounted)await load();
  });

  bool get conserveMotion=>_visualConserve(settings['constrained']==true||settings['renderBudget']=='Power saving');
  String get animationMode=>animationModes.contains(settings['animationMode'])
      ?settings['animationMode'] as String:'Adaptive';

  bool get advancedEnabled=>settings['advanced']==true;
  bool get measured=>settings['measured']==true;
  bool get calibrationOff=>settings['calibrationOff']==true;
  bool get hasEdit=>widget.edit!=null;
  String get calibrationStatus=>tr(measured?
    (settings['measurementCount']==96?'96 measured colours · Professional':settings['mix51']==true?'51 measured colours':'6 measured inks'):'Using standard colours');

  // Use the same surface, contrast and focus colours as the rest of the editor.
  Widget section(String title,List<Widget> items,{String? description})=>
    _SettingsGroup(title,items,description:description,
      target:target?.page==category&&target?.group==title?target:null,anchor:targetKey);

  String categoryTitle(_SettingsCategory page)=>_desktop&&page==_SettingsCategory.camera?
    'Colour calibration workspace':page.title;
  List<_SettingsHit> get searchable=>[
    for(final page in _SettingsCategory.values)if(!_desktop||page!=_SettingsCategory.reading)...[
      _SettingsHit(page,'',categoryTitle(page),''),
      if(_desktop&&page==_SettingsCategory.updates)...[
        _SettingsHit(page,'Status',tr('Check for updates'),''),
        _SettingsHit(page,'Updates',tr('Open official stable release'),''),
        if(WindowsAutomaticUpdates.instance.supported)
          _SettingsHit(page,'Updates',tr('Automatic updates'),''),
      ],
      for(final group in detail(page).whereType<_SettingsGroup>())
        for(final item in group.items)
          if(_settingsLabel(item).isNotEmpty)
            _SettingsHit(page,group.title,_settingsLabel(item),_settingsSubtitle(item)),
    ],
  ];
  Widget searchBox({bool compact=false})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(
    key:const ValueKey('settings-search'),controller:searchController,focusNode:searchFocus,onTapOutside:(_)=>searchFocus.unfocus(),
    onSubmitted:!compact?null:(_){
      if(query.isEmpty)return;
      for(final hit in searchable){if(hit.matches(query)){openHit(hit,focusMatch:true);break;}}
    },
    decoration:InputDecoration(isDense:compact?true:null,
      prefixIcon:compact?const Tooltip(message:'Ctrl+F',child:_StudioIcon(Icons.search)):
        const _StudioIcon(Icons.search),
      labelText:_desktop?tr('Search settings'):null,hintText:_desktop?null:tr('Search settings'),
      suffixIcon:query.isEmpty?null:IconButton(tooltip:tr('Clear search'),icon:const _StudioIcon(Icons.close),
        onPressed:(){searchController.clear();setState(()=>query='');}),
      filled:!_desktop,fillColor:_desktop?null:surface,
      border:_desktop?null:OutlineInputBorder(borderRadius:_cardRadius,borderSide:BorderSide.none)),
    onChanged:(value)=>setState(()=>query=value.trim())));
  List<Widget> searchResults(){
    final available=searchable;
    if(query.isEmpty){
      final recent=_settingsRecent.where((r)=>available.any((a)=>a.page==r.page&&a.label==r.label&&a.group==r.group));
      return [if(recent.isNotEmpty)section('Recent settings',[for(final r in recent)hitRow(r)])];
    }
    final hits=available.where((h)=>h.matches(query)).toList();
    return [if(hits.isEmpty)Padding(padding:const EdgeInsets.all(20),child:Text(tr('No matching settings')))
      else section('Search results',[for(final hit in hits)hitRow(hit)])];
  }
  Widget hitRow(_SettingsHit hit)=>ListTile(
    leading:_StudioIcon(hit.page.icon),title:Text(tr(hit.label)),
    subtitle:Text([tr(hit.page.title),if(hit.group.isNotEmpty)tr(hit.group)].join(' · ')),
    trailing:const _StudioIcon(Icons.chevron_right),onTap:()=>openHit(hit));

  Widget row(IconData icon,String label,VoidCallback? action,{String? detail,Key? key})=>
    ListTile(key:key,leading:_StudioIcon(icon),title:Text(tr(label)),
      subtitle:detail==null?null:Text(tr(detail)),
      enabled:action!=null&&!loading,
      trailing:_StudioIcon(Icons.chevron_right,color:_secondaryText,size:22),onTap:loading?null:action);

  Widget categoryTile(_SettingsCategory page,String detail)=>ListTile(
    key:ValueKey('settings-category-${page.name}'),
    leading:Container(width:36,height:36,
      decoration:BoxDecoration(color:_lilacWash,borderRadius:BorderRadius.circular(11)),
      child:_StudioIcon(page.icon,color:_accentInk,size:21)),
    title:Text(tr(categoryTitle(page))),subtitle:Text(detail),
    trailing:_StudioIcon(Icons.chevron_right,color:_secondaryText,size:22),
    onTap:()=>openHit(_SettingsHit(page,'',categoryTitle(page),'')));

  List<Widget> index()=>[
    section('General',[
      categoryTile(_SettingsCategory.appearance,tr(appearance.value)),
      categoryTile(_SettingsCategory.frame,tr(_frames[settings['hardware']]??'Choose your frame')),
      categoryTile(_SettingsCategory.editor,tr(advancedEnabled?
        'Advanced adjustments and legacy tools':'Adjustments and test previews')),
    ]),
    section('Colour & calibration',[
      categoryTile(_SettingsCategory.tables,tr('Startup, calibration and imported LUTs')),
      categoryTile(_SettingsCategory.camera,calibrationStatus),
    ]),
    section('Library & reading',[
      categoryTile(_SettingsCategory.library,tr('Favourites and sent photos')),
      categoryTile(_SettingsCategory.looks,tr('Manage and share presets')),
      if(!_desktop)categoryTile(_SettingsCategory.reading,tr('EPUB, CBZ or PDF')),
    ]),
    section('Support',[
      categoryTile(_SettingsCategory.help,tr('Illustrated beginner guides')),
      categoryTile(_SettingsCategory.updates,tr('Check for updates')),
    ]),
  ];

  Future<void> chooseHardware()async{
    if(await openPage<bool>(context,_FramePicker(current:settings['hardware']))==true&&mounted){
      setState(()=>firstCalibrationSheet=null);await load();
    }
  }

  void calibrationWizard()=>task(()async{
    await openPage<void>(context,_CalibrationWizard(
      hardware:settings['hardware'] as String? ?? '',
      saved:settings['calibrationDraft'] as String? ?? '',
      banks:(settings['banks'] as List? ?? []).cast<String>(),
      lightweight:conserveMotion));
    if(mounted)await load();
  });

  void reviewChart()=>task(()async{
    final bytes=await bridge.invokeMethod<Uint8List>('chart',chartPage);
    if(mounted&&bytes!=null)await openPage(context,Review(bytes,professionalCalibration?'Calibration chart · Sheet ${chartPage+1}':'Calibration chart'));
  });

  void saveCalibration()=>task(()async{
    final name=await _nameDialog(context,tr('Calibration name'));
    if(name==null||name.isEmpty)return;
    if((settings['banks']??[]).contains(name))throw StateError(tr('Choose a unique name'));
    await bridge.invokeMethod('panelSave',name);await load();
  });

  void exportCalibration([String? profile])=>task(()async{
    if(await bridge.invokeMethod<bool>('exportCalibrationLut',profile)==true&&mounted)
      notice(context,tr('Calibration LUT exported'));
  });

  void resetCalibration()=>task(()async{
    final status=calibrationStatus;
    final ok=await (_desktop?_motionActionDialog<bool>(context,(ctx){
      final theme=Theme.of(ctx),colors=theme.colorScheme;
      return DesktopFormDialog(title:tr('Reset camera calibration'),width:400,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            const _StudioIcon(Icons.color_lens_outlined,size:_WinSpace.icon),
            const SizedBox(width:_WinSpace.related),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(tr('Calibration status'),style:theme.textTheme.titleSmall),
              const SizedBox(height:_WinSpace.micro),
              Text(status,key:const ValueKey('windows-calibration-reset-status'),style:theme.textTheme.bodyMedium),
            ])),
          ]),
          const SizedBox(height:_WinSpace.group),
          Text(tr('Remove measured colours?')),
        ]),
        actions:[
          TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(style:FilledButton.styleFrom(backgroundColor:colors.error,foregroundColor:colors.onError),
            onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Reset'))),
        ]);
    },conserveMotion:conserveMotion):showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(tr('Remove measured colours?')),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
        TextButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Reset'))),
      ])));
    if(ok==true&&(!_desktop||mounted&&ModalRoute.isCurrentOf(context)==true)){
      await bridge.invokeMethod('apply',false);await load();
    }
  });

  void openLutInspector()=>task(()async{
    final fresh=await bridge.invokeMethod<Map>('catalog');
    if(!mounted)return;
    if(fresh==null||fresh['Color'] is! List||catalogOptionIds('Color',fresh['Color'],catalog:fresh).isEmpty)
      throw StateError(tr('Colour tables unavailable'));
    await openPage<void>(context,DesktopLutInspector(fresh),waitForExit:true);
  });

  Future<void> enterMeasuredInks()async{
    if(loading)return;
    final form=GlobalKey<FormState>();
    final controllers=List.generate(6,(_)=>TextEditingController());
    const names=['Black','White','Yellow','Red','Blue','Green'];
    int? parse(String v){
      final text=v.trim().replaceFirst(RegExp(r'^#'),'');
      return RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(text)?int.parse(text,radix:16):null;
    }
    Int32List? samples;
    try{
      samples=await _motionActionDialog<Int32List>(context,(ctx){
        return LayoutBuilder(builder:(ctx,box){
          final available=box.maxWidth-MediaQuery.viewInsetsOf(ctx).horizontal-
            2*_WinSpace.panel-2*_WinSpace.group;
          final width=math.min(540.0,math.max(0.0,available));
          final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
          final columns=width>=480*scale;
          final fieldWidth=columns?(width-_WinSpace.related)/2:width;
          return DesktopFormDialog(title:tr('Enter measured inks'),width:width,
            content:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,
              crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Text(tr('Enter six measured sRGB values in RGB hex format from the physical frame under even lighting. Applying replaces the active calibration; save the current profile first if needed.'),
                  style:Theme.of(ctx).textTheme.bodyMedium),
                const SizedBox(height:_WinSpace.group),
                Wrap(spacing:_WinSpace.related,runSpacing:_WinSpace.panel,children:[
                  for(int i=0;i<names.length;i++)SizedBox(width:fieldWidth,child:TextFormField(
                    key:ValueKey('windows-measured-ink-$i'),controller:controllers[i],
                    textDirection:TextDirection.ltr,textCapitalization:TextCapitalization.characters,
                    style:Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      fontFeatures:const [ui.FontFeature.tabularFigures()]),
                    textInputAction:i==names.length-1?TextInputAction.done:TextInputAction.next,
                    decoration:InputDecoration(labelText:tr(names[i]),hintText:'RRGGBB'),
                    validator:(v)=>parse(v??'')==null?tr('Enter six hexadecimal digits'):null)),
                ]),
              ])),
            actions:[
              TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
              FilledButton(onPressed:(){
                if(form.currentState?.validate()!=true)return;
                final rgb=controllers.map((c)=>parse(c.text)!).toList();
                if([0,8,16].any((shift)=>((rgb[1]>>shift)&255)-((rgb[0]>>shift)&255)<40)){
                  notice(ctx,tr('Retake the calibration chart in even light'));return;
                }
                Navigator.pop(ctx,Int32List.fromList(rgb.map((v)=>0xff000000|v).toList()));
              },child:Text(tr('Apply calibration'))),
            ]);
        });
      },conserveMotion:conserveMotion);
    }finally{
      for(final controller in controllers)controller.dispose();
    }
    if(!mounted||samples==null)return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('desktopApplyMeasuredInks',samples)!=true)
        throw StateError(tr('Could not apply calibration'));
      await load();
    });
  }

  Future<void> desktopStorageLocations()async{
    if(loading)return;
    Map? info;
    try{info=await bridge.invokeMethod<Map>('desktopStorageInfo');}
    catch(e){if(mounted)notice(context,e);return;}
    if(!mounted||ModalRoute.isCurrentOf(context)!=true)return;
    if(info==null){notice(context,tr('Storage settings unavailable'));return;}
    final data=info;
    final portable=data['portable']==true,pending=data['pending'] is String;
    final choice=await _motionActionDialog<String>(context,(ctx){
      final theme=Theme.of(ctx),colors=theme.colorScheme;
      final columns=MediaQuery.sizeOf(ctx).width>=760&&MediaQuery.textScalerOf(ctx).scale(16)<=20.8;
      final labelStyle=theme.textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w600);
      Widget location(String id,String label,Object? value){
        final heading=Text(tr(label),key:ValueKey('windows-storage-label-$id'),style:labelStyle);
        final path=SelectableText(value?.toString()??'',key:ValueKey('windows-storage-path-$id'),
          textDirection:TextDirection.ltr,style:theme.textTheme.bodyMedium?.copyWith(
            color:highContrast?colors.onSurface:colors.onSurfaceVariant));
        return Padding(padding:const EdgeInsets.symmetric(vertical:6),child:columns?Row(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            SizedBox(width:142,child:heading),const SizedBox(width:12),Expanded(child:path),
          ]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            heading,const SizedBox(height:4),path,
          ]));
      }
      Widget action(String id,IconData icon,String label,String description,{bool enabled=true})=>ListTile(
        key:ValueKey('windows-storage-action-$id'),contentPadding:EdgeInsets.zero,
        dense:columns,leading:columns?_StudioIcon(icon):null,
        title:Text(tr(label),style:labelStyle),subtitle:Text(tr(description)),
        enabled:enabled,onTap:enabled?()=>Navigator.pop(ctx,id):null);
      return DesktopFormDialog(
        title:tr('Desktop storage locations'),
        content:SizedBox(width:520,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,
          mainAxisSize:MainAxisSize.min,children:[
            Text(tr(portable?'Portable mode active':'Standard mode'),style:theme.textTheme.labelLarge?.copyWith(
              color:highContrast?colors.onSurface:colors.onSurfaceVariant)),
            const SizedBox(height:4),
            location('workspace','Workspace location',data['workspace']),
            location('cache','Cache location',data['cache']),
            if(data['status'] is String&&data['status']!='')Padding(
              padding:const EdgeInsets.only(top:4),child:Text(tr(data['status']),style:theme.textTheme.bodySmall)),
            if(data['recoveryStatus'] is String&&data['recoveryStatus']!='')Container(
              margin:const EdgeInsets.only(top:8),padding:const EdgeInsets.all(10),
              decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
                borderRadius:BorderRadius.circular(6)),
              child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                const _StudioIcon(Icons.warning_amber_outlined,size:20),const SizedBox(width:8),
                Expanded(child:Text(tr(data['recoveryStatus']),style:theme.textTheme.bodyMedium)),
              ])),
            if(pending)...[
              const SizedBox(height:8),
              location('pending','Pending restart',data['destination']),
              Align(alignment:AlignmentDirectional.centerEnd,child:TextButton(
                onPressed:()=>Navigator.pop(ctx,'cancel'),child:Text(tr('Cancel pending change')))),
            ],
            const Divider(height:12),
            action('workspace',Icons.folder_copy_outlined,'Copy workspace to another folder',
              'On next startup, create a new copy and keep the previous workspace. The cache returns to its default location.'),
            action('cache',Icons.folder_open_outlined,'Choose cache folder',
              'Create a new cache on restart. Existing cache files are retained.',enabled:!portable),
            action('portable',Icons.usb_outlined,'Enable portable mode',
              'Copy workspace beside this application on restart. Requires a writable application folder.',enabled:!portable),
          ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close')))]);
    },conserveMotion:conserveMotion);
    // Do not open a native folder picker or successor dialogue until the
    // storage dialogue has actually departed.
    if(!mounted||choice==null||ModalRoute.isCurrentOf(context)!=true)return;
    if(choice=='cancel'){
      await task(()async{
        if(await bridge.invokeMethod<bool>('desktopCancelStorage')!=true)throw StateError(tr('Could not save preferences'));
      });
      return;
    }
    String? parent;
    if(choice!='portable'){
      try{parent=await bridge.invokeMethod<String>('chooseFolder');}
      catch(e){
        // The native picker can fail (including when another dialog is busy).
        // Keep the current storage settings intact and allow another attempt.
        if(mounted&&ModalRoute.isCurrentOf(context)==true)notice(context,e);
        return;
      }
      if(!mounted||parent==null||ModalRoute.isCurrentOf(context)!=true)return;
    }
    final confirmed=await _motionActionDialog<bool>(context,(ctx)=>DesktopFormDialog(
      key:const ValueKey('windows-storage-restart-confirmation'),
      title:tr('Apply storage change on restart?'),width:420,
      content:Text(tr('The selected destination must be new. Existing workspace data is kept. Finish your edits and restart OpenReflection to apply the change.')),
      actions:[
        TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Apply on restart'))),
      ]),conserveMotion:conserveMotion);
    if(!mounted||confirmed!=true||ModalRoute.isCurrentOf(context)!=true)return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('desktopScheduleStorage',{'mode':choice,'parent':parent})!=true)
        throw StateError(tr('Could not save preferences'));
      if(mounted)notice(context,tr('Storage change scheduled. Restart OpenReflection.'));
    });
  }

  List<Widget> detail(_SettingsCategory page){
    switch(page){
      case _SettingsCategory.appearance:
        return [
          section('Display',[
            row(Icons.palette_outlined,'Theme',chooseTheme,detail:appearance.value),
            if(_desktop)row(Icons.desktop_windows_outlined,'Windows appearance',chooseWindowsAppearance,
              detail:'${tr(_desktopVisual.style)} · ${tr(_desktopVisual.density)}'),
            if(_desktop)row(Icons.notifications_outlined,'Windows notifications',chooseWindowsNotifications,
              key:const ValueKey('windows-notifications-setting'),detail:DesktopNotifications.enabled?'On':'Off'),
            if(!_desktop)...[
              toggle('androidDynamic','Use wallpaper colours',Icons.color_lens_outlined),
              toggle('androidQuiet','Disable editing haptics',Icons.vibration),
              toggle('androidPicker','Prefer Android Photo Picker',Icons.photo_library_outlined,
                detail:'Turn off to use Files. Older devices always use Files.'),
            ],
            toggle('highContrast','High contrast',Icons.contrast,
              detail:'Increase contrast for text and controls.'),
          ]),
          if(!_desktop)section('Control placement',[
            for(final choice in const {'default':'Default','left':'Left-handed controls','right':'Right-handed controls'}.entries)
              RadioListTile<String>(key:ValueKey('android-hand-${choice.key}'),
                title:Text(tr(choice.value)),value:choice.key,
                groupValue:settings['androidLeft']==true?'left':settings['androidRight']==true?'right':'default',
                onChanged:loading?null:(next)=>task(()async{
                  if(next==null)return;
                  final saved=await bridge.invokeMethod('setting',{'key':'androidHand','value':next});
                  if(saved==false)throw StateError(tr('Could not save preferences'));
                  await load();
                })),
          ]),
        ];
      case _SettingsCategory.frame:
        return [
          section('Frame',[
            row(Icons.devices_outlined,'Frame hardware',chooseHardware,detail:tr(_frames[settings['hardware']]??'Choose your frame')),
          ]),
          section('Frame workspaces',[
            row(Icons.add,'Save current workspace',()=>task(()async{
              final name=await _nameDialog(context,tr('Workspace name'));
              if(name==null||name.isEmpty)return;
              if(await bridge.invokeMethod<bool>('saveWorkspace',name)!=true)throw StateError(tr('Could not save preferences'));
              await load();
            }),detail:'Frame, calibration, default profile and transfer settings'),
            for(final name in workspaceList.keys)ListTile(leading:const _StudioIcon(Icons.devices),
              title:Text(name),subtitle:Text(tr(_frames[workspaceList[name]['model']]??'')),
              onTap:()=>task(()async{
                final warning=tr('Replace active frame settings and calibration with this workspace?');
                final ok=await (_desktop?_motionActionDialog<bool>(context,(ctx){
                  final theme=Theme.of(ctx);
                  final model=tr(_frames[workspaceList[name]['model']]??'');
                  return DesktopFormDialog(title:name,width:420,
                    content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                      Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                        const _StudioIcon(Icons.devices_outlined,size:_WinSpace.icon),
                        const SizedBox(width:_WinSpace.related),
                        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                          Text(tr('Frame hardware'),style:theme.textTheme.titleSmall),
                          Text(model,key:const ValueKey('windows-frame-workspace-model')),
                        ])),
                      ]),
                      const SizedBox(height:_WinSpace.group),
                      Text(warning),
                    ]),
                    actions:[
                      TextButton(autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
                      FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Apply'))),
                    ]);
                },conserveMotion:conserveMotion):showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(name),
                  content:Text(warning),
                  actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
                  FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Apply')))])));
                if(ok!=true||_desktop&&(!mounted||ModalRoute.isCurrentOf(context)!=true))return;
                if(await bridge.invokeMethod<bool>('openWorkspace',name)!=true)throw StateError(tr('Could not save preferences'));
                await load();
              })),
          ]),
          section('Transfer',[
            if(!_desktop)row(Icons.vibration,'NFC tap vibration',chooseNfcVibration,
              key:const ValueKey('nfc-vibration-setting'),detail:_nfcVibrationLevels[nfcVibration]),
            if(!_desktop&&settings['hardware']=='other')
              ListTile(leading:const _StudioIcon(Icons.share_outlined),title:Text(tr('Share through another app')),
                subtitle:Text(tr('The selected app handles the device transfer.')))
            else ...[
              if(!_desktop)...[
                toggle('confirmSend','Confirm before sending',Icons.check_circle_outline,
                  detail:'Review the image before sending it to the frame.'),
                ListTile(leading:const _StudioIcon(Icons.computer),title:const Text('Windows NFC remote'),
                  subtitle:const Text('Pair with your PC and tap Skipper to send a photo.'),
                  trailing:const _StudioIcon(Icons.chevron_right),
                  onTap:()=>showPhoneTap(context,conserveMotion:conserveMotion)),
              ],
              toggle('fast','Fast Bluetooth transfer',Icons.bluetooth,
                detail:'Use the faster transfer mode when available.'),
              if(settings['fast']==true)
                toggle('adaptiveBle','Adaptive pacing (experimental)',Icons.speed,
                  detail:'Try fewer Bluetooth acknowledgements on stable links. Turn off if sending stalls.'),
            ],
          ]),
        ];
      case _SettingsCategory.editor:
        return [
          section('Adjustments',[
            toggle('advanced','Advanced adjustments',Icons.tune,
              detail:'Show additional editing controls and legacy tools.'),
          ]),
          AnimatedSize(duration:_motion(context,160),curve:Curves.easeOutCubic,alignment:Alignment.topCenter,child:advancedEnabled&&!_desktop?section('Legacy tools',[
            row(Icons.more_horiz_outlined,'Classic Studio',()=>bridge.invokeMethod('studio'),
              detail:'Legacy presets and specialist tools'),
          ]):const SizedBox.shrink()),
          section('New images',[
            row(Icons.auto_awesome_outlined,'Default profile',chooseDefaultProfile,
              detail:openingProfileDetail),
          ]),
          section('Diagnostics',[
            if(_desktop)_DesktopDiagnosticsExportRow(onExport:loading?null:()=>task(()async{
              await bridge.invokeMethod('exportDiagnostics',DesktopWorker.instance.diagnostics.exportReport);
            })),
            if(widget.proof!=null)
              row(Icons.grid_view_outlined,'Six-way test sheet',()=>openPage(context,CropSheet(widget.proof!,lightweight:conserveMotion)),
                detail:'Compare colour tables and dithering on the frame.')
            else ListTile(leading:const _StudioIcon(Icons.grid_view_outlined),
              title:Text(tr('Six-way test sheet')),
              subtitle:Text(tr('Open a photo to create a test sheet.')),enabled:false),
          ]),
          section('Rendering budget',_renderBudgetRows(
            settings['renderBudget'] as String? ?? 'Balanced',loading?null:(value)=>task(()async{
              if(value!=null){await bridge.invokeMethod('setRenderBudget',value);await load();}
            }))),
          if(_desktop)section('Desktop CPU utilisation',[
            if(desktopCpu==null)ListTile(title:Text(tr('CPU control unavailable'))),
            if(desktopCpu!=null)...[
              ListTile(leading:const _StudioIcon(Icons.memory),
                title:Text(tr('Effective render thread limit')),
                subtitle:Text(_effectiveCpuLabel(desktopCpu!.effective)),
                key:const ValueKey('desktop-cpu-effective')),
              for(final count in _desktopCpuChoices)RadioListTile<int>(
                key:ValueKey('desktop-cpu-limit-$count'),
                title:Text(tr(_desktopCpuLabels[count]!)),
                value:count,groupValue:desktopCpu!.limit,
                subtitle:count>desktopCpu!.maximum?Text(tr('Limited by this computer')):null,
                onChanged:loading?null:(value)=>task(()async{
                  if(value==null)return;
                  final next=_DesktopCpuStatus.from(await bridge.invokeMethod<Map>('saveDesktopCpuBudget',value));
                  if(next==null||next.limit!=value)throw StateError(tr('Could not save preferences'));
                  if(mounted)setState(()=>desktopCpu=next);
                })),
            ],
          ],description:'Limits parallel render work, including the caller. Power saving may use fewer threads. Serial dithering and other app tasks are unchanged.'),
          if(_desktop&&desktopDiskBudgets.contains(settings['desktopDiskGiB']))section('Disk cache',[
            _DesktopCacheSelector(disk:true,value:settings['desktopDiskGiB'] as int,
              onChanged:loading?null:(value)=>task(()async{
                if(value==null)return;
                if(await bridge.invokeMethod<bool>('saveDesktopDiskGiB',value)!=true)
                  throw StateError(tr('Could not save preferences'));
                if(mounted)setState(()=>settings['desktopDiskGiB']=value);
              })),
            ListTile(key:const ValueKey('windows-disk-cache-clear'),
              // Reserve the icon and numeric columns in the existing action.
              // A hidden progress row used to leave an extra divider when idle.
              leading:ValueListenableBuilder<double?>(valueListenable:DesktopWorker.instance.cacheProgress,
                builder:(ctx,progress,__)=>SizedBox.square(dimension:_WinSpace.icon,
                  child:progress==null?const _StudioIcon(Icons.delete_outline,size:_WinSpace.icon):
                    Semantics(liveRegion:true,child:CircularProgressIndicator(
                      key:const ValueKey('windows-disk-cache-progress-icon'),value:progress,strokeWidth:2,
                      semanticsLabel:tr('Disk cache'),semanticsValue:'${(progress*100).round()}%')))),
              title:Text(tr('Clear disk cache')),
              trailing:ValueListenableBuilder<double?>(valueListenable:DesktopWorker.instance.cacheProgress,
                builder:(ctx,progress,__){
                  final style=Theme.of(ctx).textTheme.labelMedium?.copyWith(
                    fontFeatures:const [ui.FontFeature.tabularFigures()]);
                  return ExcludeSemantics(child:Stack(alignment:AlignmentDirectional.centerEnd,children:[
                    Opacity(opacity:0,child:Text('100%',style:style,textDirection:TextDirection.ltr)),
                    if(progress!=null)Text('${(progress*100).round()}%',
                      key:const ValueKey('windows-disk-cache-percent'),style:style,textDirection:TextDirection.ltr),
                  ]));
                }),
              enabled:!loading,onTap:()=>task(()async{
                if(await bridge.invokeMethod<bool>('clearDesktopDiskCache')!=true)
                  throw StateError(tr('Could not save preferences'));
                if(mounted)notice(context,tr('Disk cache cleared'));
              })),
          ],description:'Stores thumbnails and renders between sessions. Off clears the cache. Originals are preserved.'),
          if(_desktop)section('Image cache budget',[
            _DesktopCacheSelector(disk:false,value:_desktopCacheMiB,
              onChanged:loading?null:(value)=>task(()async{
                if(value==null)return;
                if(await bridge.invokeMethod<bool>('saveDesktopCacheMiB',value)!=true)
                  throw StateError(tr('Could not save preferences'));
                if(mounted)setState(()=>_applyDesktopCacheBudget(value));
              })),
          ],description:'Limit cached decoded images; visible previews and rendering quality are unchanged.'),
          section('Animations',[
            SwitchListTile(
              key:const ValueKey('settings-startup-animation'),
              title:Text(tr('Startup animation')),
              value:settings['startupAnimation']!=false,
              onChanged:loading?null:(value)=>task(()async{
                if(await bridge.invokeMethod<bool>('setting',{'key':'startupAnimation','value':value})!=true)
                  throw StateError(tr('Could not save preferences'));
                await load();
              })),
            ..._animationModeRows(animationMode,loading?null:(value)=>task(()async{
              if(value==null)return;
              if(await bridge.invokeMethod<bool>('setAnimationMode',value)!=true)
                throw StateError(tr('Could not save preferences'));
              await load();
            })),
          ],description:_animationModeDescription),
        ];
      case _SettingsCategory.tables:
        return [
          if(_desktop)section('Colour analysis',[
            row(Icons.analytics_outlined,'LUT comparison and analysis',openLutInspector),
            row(Icons.color_lens_outlined,'Colour calibration workspace',()=>setState(()=>category=_SettingsCategory.camera)),
          ]),
          section('Derivative base',[
            ListTile(key:const ValueKey('derivative-base-setting'),leading:const _StudioIcon(Icons.account_tree_outlined),
              title:Text(derivativeLabel(derivativeBase)),
              subtitle:Text(derivativeDetail),
              enabled:!loading,trailing:const _StudioIcon(Icons.chevron_right),onTap:loading?null:chooseDerivativeBase),
          ]),
          section('Startup',[
            toggle('calibrationOff','Start uncalibrated',Icons.do_not_disturb_on_outlined,
              detail:'Disable calibration for profiles that use the startup colour table.'),
          ]),
          section('Imported LUT',[
            row(Icons.file_open_outlined,'Import .bin LUT',()=>task(()async{
              if(await bridge.invokeMethod<bool>('importPlus')==true)await load();
            }),detail:'EI41 v1 · 64³'),
            if(settings['privatePlus']==true)
              row(Icons.delete_outline,'Remove imported LUT',()=>task(()async{
                await bridge.invokeMethod('removePlus');await load();
              }),detail:'Imported table available'),
          ]),
        ];
      case _SettingsCategory.camera:
        return [
          section('Calibration status',[
            ListTile(leading:_StudioIcon(measured?Icons.check_circle_outline:Icons.color_lens_outlined),
              title:Text(calibrationStatus),subtitle:Text(tr('Camera measurements are used by My Calibration.'))),
            if(measured&&hasEdit)
              row(Icons.photo_outlined,'Use My Calibration on this photo',()=>Navigator.pop(context,'myFrame')),
          ]),
          if(_desktop)...[
            section('Measure and analyse',[
              row(Icons.grid_on,'Review calibration chart',reviewChart,
                detail:'Show the chart for external measurement.'),
              row(Icons.edit_outlined,'Enter measured inks',enterMeasuredInks,
                detail:'Six measured sRGB ink values from the physical frame'),
              row(Icons.analytics_outlined,'LUT comparison and analysis',openLutInspector),
            ]),
            section('Colour table management',[
              row(Icons.account_tree_outlined,'Derivative base',chooseDerivativeBase,detail:derivativeDetail),
              row(Icons.file_open_outlined,'Import .bin LUT',()=>task(()async{
                if(await bridge.invokeMethod<bool>('importPlus')==true)await load();
              }),detail:'EI41 v1 · 64³'),
              if(settings['privatePlus']==true)
                row(Icons.delete_outline,'Remove imported LUT',()=>task(()async{
                  await bridge.invokeMethod('removePlus');await load();
                })),
            ]),
          ]else...[
          section('Guided calibration',[
            row(Icons.auto_awesome_outlined,
              (settings['calibrationDraft'] as String? ?? '').isNotEmpty?'Resume calibration wizard':'Start calibration wizard',
              calibrationWizard,detail:'Guided transfer, capture and saving.'),
          ]),
          section('Manual calibration mode',[
            RadioListTile<bool>(value:false,groupValue:professionalCalibration,
              title:Text(tr('Standard')),subtitle:Text(tr('One sheet · 60 patches · 51 measured colours')),
              onChanged:loading?null:(v)=>setState((){professionalCalibration=false;firstCalibrationSheet=null;})),
            RadioListTile<bool>(value:true,groupValue:professionalCalibration,
              title:Text(tr('Professional')),subtitle:Text(tr('Two sheets · 120 patches · 96 measured colours')),
              onChanged:loading?null:(v)=>setState((){professionalCalibration=true;firstCalibrationSheet=null;})),
          ]),
          section(professionalCalibration?'Sheet ${chartPage+1} of 2':'Calibration chart',[
            if(professionalCalibration)ListTile(
              leading:_StudioIcon(chartPage==0?Icons.looks_one_outlined:Icons.check_circle_outline),
              title:Text(tr(chartPage==0?'Measure the six inks and pair mixtures':'Sheet 1 accepted. Measure triple mixtures.')),
              subtitle:Text(tr('Your active calibration stays unchanged until both sheets are accepted.'))),
            row(Icons.grid_on,'Review calibration chart',reviewChart,
              detail:professionalCalibration&&chartPage==1?'Send sheet 2 to your frame.':'Send the chart to your frame.'),
            row(Icons.photo_camera_outlined,'Photograph chart',()=>sample('camera'),
              detail:'Automatically capture when the four rings are steady.'),
            row(Icons.photo_library_outlined,'Choose chart photo',()=>sample('sample')),
            if(professionalCalibration&&firstCalibrationSheet!=null)
              row(Icons.restart_alt_outlined,'Restart two-sheet calibration',()=>setState(()=>firstCalibrationSheet=null)),
          ],description:'Wait for the frame to refresh. Keep all four rings visible in even, diffuse light. Use the same lighting for both sheets.'),
          ],
          section('Calibration profiles',[
            if(measured)row(Icons.bookmark_add_outlined,'Save calibration profile',saveCalibration),
            if(measured)row(Icons.file_download_outlined,'Export active LUT (.bin)',()=>exportCalibration(),
              detail:'Import later from Colour tables.'),
            for(final bank in settings['banks']??[])
              if(_desktop)
                _DesktopCalibrationBankRow(name:bank as String,enabled:!loading,conserveMotion:conserveMotion,
                  onApply:()=>task(()async{await bridge.invokeMethod('panelLoad',bank);await load();}),
                  onExport:()=>exportCalibration(bank),
                  onDelete:()=>task(()async{await bridge.invokeMethod('panelRemove',bank);await load();}))
              else ListTile(leading:const _StudioIcon(Icons.bookmark_outline),
                title:Text(bank),subtitle:Text(tr('Tap to apply calibration')),
                onTap:()=>task(()async{await bridge.invokeMethod('panelLoad',bank);await load();}),
                trailing:PopupMenuButton<String>(
                  tooltip:tr('Calibration profile options'),
                  onSelected:(action){
                    if(action=='export')exportCalibration(bank as String);
                    if(action=='delete')task(()async{await bridge.invokeMethod('panelRemove',bank);await load();});
                  },
                  itemBuilder:(_)=>[
                    PopupMenuItem(value:'export',child:Text(tr('Export LUT (.bin)'))),
                    PopupMenuItem(value:'delete',child:Text(tr('Delete calibration profile'))),
                  ])),
            if(!measured&&(settings['banks']??[]).isEmpty)
              ListTile(leading:const _StudioIcon(Icons.bookmark_border),title:Text(tr('No saved calibration profiles')),
                subtitle:Text(tr('Measure the chart to save a profile.'))),
          ]),
          if(measured)section('Reset',[
            row(Icons.restart_alt_outlined,'Reset camera calibration',resetCalibration),
          ]),
        ];
      case _SettingsCategory.library:
        return [
          if(!widget.storageOnly)section('Photos',[
            toggle('libraryInkPreview','E Ink preview',Icons.image_outlined,
              detail:'Show saved previews on Home and in the Library.'),
            for(final star in [true,false])
              row(star?Icons.favorite_border:Icons.history_outlined,
                star?'Favourites':'Sent photos',(){
                  if(widget.homeLibrary){Navigator.pop(context,star?'library-favourites':'library-sent');return;}
                  openPage(context,LibraryGrid(star,otherDevice:settings['hardware']=='other'&&!_desktop));
                }),
          ]),
          if(widget.homeLibrary)section('Workspace',[
            row(Icons.archive_outlined,'Back up workspace',()=>backupWorkspace(false)),
            row(Icons.restore,'Restore workspace',()=>backupWorkspace(true)),
          ]),
          section('Storage',[
            if(_desktop)row(Icons.storage,'Desktop storage locations',desktopStorageLocations,
              detail:'Workspace, cache and portable mode · changes apply on restart'),
            toggle('autoLibrarySync','Automatic Library sync',Icons.refresh,
              detail:'Enable on both paired devices. Android syncs periodically over Wi-Fi while OpenReflection is running on Windows.'),
            toggle('keep','Keep sent photos',Icons.save_outlined,
              detail:'Keep a local copy of images sent to the frame.'),
            row(Icons.delete_sweep_outlined,'Auto-delete old projects',chooseProjectLimit,
              detail:projectLimitDetail),
            row(Icons.history,'Sent history limit',chooseSentLimit,
              detail:settings['sentLimit']==0?tr('Unlimited'):"${settings['sentLimit']??24}"),
            row(Icons.storage,'Storage',storageOverview),
          ]),
        ];
      case _SettingsCategory.looks:
        return [
          section('Presets',[
            if(hasEdit)row(Icons.add_circle_outline,'Save current look',storePreset),
            row(Icons.file_open_outlined,'Import .orlook',()=>task(importLook)),
            if(presets.isNotEmpty)row(Icons.ios_share,'Export .orlook',()=>task(exportLook)),
          ]),
          section('Your looks',[
            if(presets.isEmpty)ListTile(leading:const _StudioIcon(Icons.bookmark_border),
              title:Text(tr('No saved looks')),subtitle:Text(tr('Save a look in the editor or import a preset.'))),
            for(final name in presets.keys)
              ListTile(key:_desktop?ValueKey('windows-look-row-$name'):null,
                leading:_PhotoActionMenu(tooltip:tr('Profile options'),
                  icon:_StudioIcon(settings['defaultProfile']=='look:$name'?Icons.star:Icons.more_vert),
                  enabled:!loading&&!profileMenuPending,conserveMotion:conserveMotion,
                  onSelected:(a,exit)=>manageProfile(name,a,exit),items:[
                    for(final a in ['Rename','Duplicate','Description','Move to top','Default profile',if(hasEdit)'Update from current edit'])
                      (a,a)]),title:Text(name,style:_desktop?Theme.of(context).textTheme.titleSmall:null),
                subtitle:_desktop?desktopLookDetails(name):
                  notes[name]!=null?Text(notes[name]):hasEdit?null:Text(tr('Open a photo to apply this look.')),
                onTap:hasEdit?()=>Navigator.pop(context,presets[name]):null,
                trailing:IconButton(tooltip:tr('Delete look'),icon:const _StudioIcon(Icons.delete_outline),
                  onPressed:()=>task(()async{
                    presets.remove(name);await bridge.invokeMethod('presets',jsonEncode(presets));await load();
                  }))),
          ]),
        ];
      case _SettingsCategory.reading:
        return [
          section('Books',[
            row(Icons.menu_book_outlined,'Open book',()=>reader('book'),detail:'EPUB, CBZ or PDF'),
            if(settings['recent']==true)row(Icons.bookmark_border,'Continue reading',()=>reader('resume')),
          ]),
        ];
      case _SettingsCategory.help:
        final showSearch=category==_SettingsCategory.help;
        final helpQuery=showSearch?helpSearchController.text.trim():'';
        final filtered=helpQuery.isNotEmpty;
        bool matches(_HelpGuide guide)=>!filtered||guide.matches(helpQuery);
        final groups=_platformHelpGroups,normalized=normalizedLanguageSearch(helpQuery);
        bool exactTitle(_HelpGuide guide)=>filtered&&guide.title.searchable
          .any((title)=>normalizedLanguageSearch(title)==normalized);
        // A guide matching its full title should precede related articles
        // that happen to mention the same words. Preserve chapter order
        // inside the actual document and all other search matches.
        final rankedGroups=[
          for(final group in groups)if(group.guides.any(exactTitle))group,
          for(final group in groups)if(!group.guides.any(exactTitle))group,
        ];
        Iterable<int> matchingOrder(_HelpGroup group) sync*{
          for(int i=0;i<group.guides.length;i++)if(exactTitle(group.guides[i]))yield i;
          for(int i=0;i<group.guides.length;i++)if(!exactTitle(group.guides[i])&&matches(group.guides[i]))yield i;
        }
        final count=groups.expand((group)=>group.guides).where(matches).length;
        return [
          if(showSearch)Padding(padding:const EdgeInsets.only(bottom:14),child:TextField(
            key:const ValueKey('help-search'),controller:helpSearchController,
            onTapOutside:(_)=>FocusManager.instance.primaryFocus?.unfocus(),
            decoration:InputDecoration(prefixIcon:const _StudioIcon(Icons.search),
              labelText:_desktop?tr('Search help'):null,hintText:_desktop?null:tr('Search help'),
              suffixIcon:filtered?IconButton(tooltip:tr('Clear search'),
                onPressed:()=>setState(helpSearchController.clear),icon:const _StudioIcon(Icons.close)):null,
              filled:!_desktop,fillColor:_desktop?null:surface,
              border:_desktop?null:OutlineInputBorder(borderRadius:_cardRadius,borderSide:BorderSide.none)),
            onChanged:(_)=>setState(()=>target=null))),
          if(!filtered)section('Guides',[
            row(Icons.school_outlined,'Getting started',()=>playTour(context)),
          ],description:'Illustrated beginner guides'),
          if(filtered&&count==0)Padding(padding:const EdgeInsets.all(20),
            child:Text(tr('No matching help guides'),textAlign:TextAlign.center)),
          for(final guideGroup in rankedGroups)
            section(guideGroup.title.en,[
              for(final i in matchingOrder(guideGroup))
                  row(guideGroup.guides[i].icon,guideGroup.guides[i].title.en,
                    (){FocusManager.instance.primaryFocus?.unfocus();openPage<void>(context,_HelpDocumentPage(guideGroup,i));},
                    detail:guideGroup.guides[i].summary.en,key:ValueKey('help-guide-${guideGroup.guides[i].id}')),
            ]),
        ];
      case _SettingsCategory.updates:
        if(_desktop)return [_WindowsUpdatePane(target,targetKey)];
        return [section('Software updates',[row(Icons.system_update_outlined,'Check for updates',()=>openPage(context,const SoftwareUpdates()))])];
    }
  }

  final categoryFocus={for(final page in _SettingsCategory.values)page:FocusNode()};
  final navigationScroll=ScrollController();
  final preferencesFocus=FocusScopeNode(debugLabel:'Settings controls');

  void findSetting(){
    searchFocus.requestFocus();
    searchController.selection=TextSelection(baseOffset:0,extentOffset:searchController.text.length);
  }

  void clearFilter(){
    searchController.clear();
    setState(()=>query='');
  }

  Widget desktopSettings(bool waiting,double railWidth){
    final current=category??_SettingsCategory.appearance;
    final pages=_SettingsCategory.values.where((p)=>p!=_SettingsCategory.reading).toList();
    final colors=Theme.of(context).colorScheme;
    void focusPage(_SettingsCategory page){
      final node=categoryFocus[page]!;
      node.requestFocus();
      if(node.context!=null)Scrollable.ensureVisible(node.context!,alignment:.5);
    }
    void focusControls(){
      if(preferencesFocus.focusedChild!=null){
        preferencesFocus.requestFocus();
      }else{
        preferencesFocus.nextFocus();
      }
    }
    void select(_SettingsCategory page){
      openHit(_SettingsHit(page,'',categoryTitle(page),''));
    }
    Widget navigationItem(_SettingsCategory page){
      final selected=current==page&&query.isEmpty;
      return Focus(canRequestFocus:false,skipTraversal:true,onKeyEvent:(_,event){
        if(event is! KeyDownEvent&&event is! KeyRepeatEvent)return KeyEventResult.ignored;
        final keyboard=HardwareKeyboard.instance;
        if(keyboard.isControlPressed||keyboard.isAltPressed||keyboard.isMetaPressed)return KeyEventResult.ignored;
        if(event.logicalKey==LogicalKeyboardKey.tab){
          if(keyboard.isShiftPressed){findSetting();}else{focusControls();}
          return KeyEventResult.handled;
        }
        final index=pages.indexOf(page);
        final next=switch(event.logicalKey){
          LogicalKeyboardKey.arrowUp=>index-1,
          LogicalKeyboardKey.arrowDown=>index+1,
          LogicalKeyboardKey.home=>0,
          LogicalKeyboardKey.end=>pages.length-1,
          _=>null,
        };
        if(next==null)return KeyEventResult.ignored;
        focusPage(pages[next.clamp(0,pages.length-1)]);
        return KeyEventResult.handled;
      },child:ListTile(
        autofocus:page==current,key:ValueKey('settings-category-${page.name}'),focusNode:categoryFocus[page],
        selected:selected,selectedTileColor:colors.secondaryContainer,
        selectedColor:colors.onSecondaryContainer,shape:_desktopControlShape,
        contentPadding:_WinSpace.rail,minLeadingWidth:_WinSpace.icon,horizontalTitleGap:_gap,
        leading:_StudioIcon(page.icon,size:18),title:Text(tr(categoryTitle(page))),
        onTap:()=>select(page)));
    }
    final detailPane=_SettingsCategoryArrival(page:category,
      animate:_decorativeMotionEnabled(context)&&!conserveMotion,
      child:query.isNotEmpty?ListView(key:ValueKey('settings-results-$query'),
        padding:const EdgeInsets.all(16),children:searchResults()):
        target!=null?SingleChildScrollView(key:ValueKey('settings-target-${target!.label}'),
          padding:const EdgeInsets.all(16),child:Column(children:detail(current))):
        ListView(key:PageStorageKey('settings-${current.name}'),
          padding:const EdgeInsets.all(16),children:[
            ...detail(current),
            if(category==null&&_settingsRecent.isNotEmpty)...searchResults(),
          ]));
    final sidebar=Material(color:colors.surfaceContainerLow,child:Padding(
      padding:const EdgeInsets.all(_gap),child:Column(children:[
        searchBox(compact:true),
        Expanded(child:Scrollbar(controller:navigationScroll,thumbVisibility:true,
          child:SingleChildScrollView(controller:navigationScroll,
            padding:const EdgeInsetsDirectional.only(end:_gap),
            child:Column(children:[for(final page in pages)navigationItem(page)])))),
      ])));
    return CallbackShortcuts(bindings:{
      if(!waiting)...{
        const SingleActivator(LogicalKeyboardKey.keyF,control:true):findSetting,
        const SingleActivator(LogicalKeyboardKey.f6):()=>focusPage(current),
        if(query.isNotEmpty)const SingleActivator(LogicalKeyboardKey.escape):clearFilter,
        if(category!=null||query.isNotEmpty)
          const SingleActivator(LogicalKeyboardKey.arrowLeft,alt:true):query.isNotEmpty?clearFilter:backToIndex,
      },
    },child:Scaffold(
      appBar:AppBar(toolbarHeight:_WinSpace.toolbarHeight(context),automaticallyImplyLeading:false,
        leading:category==null&&!Navigator.canPop(context)?null:BackButton(
          onPressed:waiting?null:category==null?()=>Navigator.maybePop(context):backToIndex),
        title:Text(tr('Settings')),
        titleSpacing:16,
        actions:[IconButton(key:const ValueKey('settings-close'),tooltip:tr('Close'),
          icon:const _StudioIcon(Icons.close,size:18),
          onPressed:waiting||!Navigator.canPop(context)?null:()=>Navigator.pop(context))]),
      body:Column(children:[
        if(loading)const LinearProgressIndicator(),
        Expanded(child:AbsorbPointer(absorbing:waiting,child:ExcludeFocus(excluding:waiting,
          child:FocusTraversalGroup(policy:OrderedTraversalPolicy(),child:Row(
            // Keep the primary scrollable first, with navigation at the leading edge.
            textDirection:Directionality.of(context)==TextDirection.ltr?TextDirection.rtl:TextDirection.ltr,
            children:[
              Expanded(child:FocusTraversalOrder(order:const NumericFocusOrder(2),
                child:FocusScope(key:const ValueKey('windows-settings-detail'),
                   node:preferencesFocus,child:detailPane))),
              const VerticalDivider(width:1),
              SizedBox(key:const ValueKey('windows-settings-navigation'),width:railWidth,
                 child:FocusTraversalOrder(order:const NumericFocusOrder(1),child:sidebar)),
            ]))))),
      ])));
  }

  void backToIndex(){
    if(profileMenuPending)return;
    if(widget.storageOnly&&!loading){Navigator.pop(context);return;}
    if(!loading&&category!=null)setState((){category=null;target=null;query='';searchController.clear();helpSearchController.clear();});
  }

  Widget touchIndex()=>ListView(primary:false,key:const PageStorageKey('settings-index'),
                padding:const EdgeInsets.fromLTRB(_inset,8,_inset,24),children:[
                  searchBox(),if(query.isNotEmpty||searchFocus.hasFocus)...searchResults(),
                  if(query.isEmpty&&!searchFocus.hasFocus)...index(),
                ]);
  Widget touchDetail(_SettingsCategory page)=>target!=null?SingleChildScrollView(primary:false,
                  key:ValueKey('settings-target-${target!.label}'),
                  padding:const EdgeInsets.fromLTRB(_inset,8,_inset,24),
                  child:Column(children:detail(page))):
                ListView(primary:false,key:PageStorageKey('settings-${page.name}'),
                  padding:const EdgeInsets.fromLTRB(_inset,8,_inset,24),children:detail(page));

  Widget expandedTouchSettings(bool waiting,double usableWidth){
    final current=category??_SettingsCategory.appearance;
    return Scaffold(
      appBar:AppBar(title:Text(tr('Settings')),
        leading:category==null?null:BackButton(onPressed:waiting?null:backToIndex)),
      body:SafeArea(child:Column(children:[
        if(loading)const LinearProgressIndicator(),
        Expanded(child:AbsorbPointer(absorbing:waiting,child:Row(
          key:const ValueKey('android-settings-panes'),children:[
            SizedBox(width:(usableWidth*.36).clamp(320.0,400.0).toDouble(),child:touchIndex()),
            const VerticalDivider(width:1),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Padding(padding:const EdgeInsets.all(_inset),child:Semantics(header:true,
                child:Text(tr(categoryTitle(current)),maxLines:2,overflow:TextOverflow.ellipsis,
                  style:Theme.of(context).textTheme.titleLarge))),
              Expanded(child:touchDetail(current)),
            ])),
          ]))),
      ])));
  }

  @override Widget build(BuildContext context){
    final page=category;
    final waiting=loading||initialLoading||profileMenuPending;
    return PopScope(
      canPop:!loading&&!profileMenuPending&&(page==null||widget.storageOnly),
      onPopInvokedWithResult:(didPop,result){if(!didPop&&!loading)backToIndex();},
      child:_desktopActions(LayoutBuilder(builder:(ctx,box){
        if(!_desktop&&!widget.storageOnly&&!initialLoading&&settings.isNotEmpty&&
            box.maxWidth-MediaQuery.paddingOf(ctx).horizontal>=840&&box.maxHeight>=480&&
            MediaQuery.textScalerOf(ctx).scale(16)<=22&&MediaQuery.of(ctx).displayFeatures.isEmpty){
          return expandedTouchSettings(waiting,box.maxWidth-MediaQuery.paddingOf(ctx).horizontal);
        }
        if(_desktop&&!widget.storageOnly&&!initialLoading&&settings.isNotEmpty){
          // Large text needs more rail and detail space, not a blanket
          // switch to the touch index. Use logical dimensions so Windows
          // display scaling is handled independently from the text scaler.
          final textScale=MediaQuery.textScalerOf(ctx).scale(16)/16;
          final railWidth=(180*textScale).clamp(234.0,420.0).toDouble();
          final detailMin=math.max(445.0,280*textScale);
          if(box.maxWidth>=railWidth+1+detailMin&&box.maxHeight>=360){
            return desktopSettings(waiting,railWidth);
          }
        }
        final heading=tr(page==null?'Settings':categoryTitle(page));
        final scaler=MediaQuery.textScalerOf(ctx);
        final flexibleHeading=!_desktop&&scaler.scale(20)>26;
        double? headingHeight;
        if(flexibleHeading){
          // Match the real safe title slot: the existing Back target and
          // the normal 16px title spacing stay intact. Use the full Android
          // accessibility scaler rather than AppBar's default 134% cap.
          final theme=Theme.of(ctx);
          final hasLeading=page!=null||Navigator.canPop(ctx);
          final spacing=theme.appBarTheme.titleSpacing??16.0;
          final width=math.max(1.0,box.maxWidth-MediaQuery.paddingOf(ctx).horizontal-
            (hasLeading?56:0)-2*spacing);
          final style=theme.appBarTheme.titleTextStyle??theme.textTheme.titleLarge??const TextStyle(fontSize:20);
          final text=TextPainter(text:TextSpan(text:heading,style:style),
            textDirection:Directionality.of(ctx),textScaler:scaler,
            textAlign:TextAlign.center)..layout(maxWidth:width);
          headingHeight=math.max(kToolbarHeight,text.height.ceilToDouble()+8);
          text.dispose();
        }
        return Scaffold(
        appBar:AppBar(toolbarHeight:headingHeight,
          title:Text(heading,maxLines:flexibleHeading?null:1,softWrap:flexibleHeading?true:null,
            overflow:flexibleHeading?TextOverflow.clip:TextOverflow.ellipsis,
            textScaler:flexibleHeading?scaler:null,textAlign:flexibleHeading?TextAlign.center:null),
          leading:page!=null?BackButton(onPressed:waiting?null:backToIndex):null),
        body:SafeArea(child:Column(children:[
          if(loading||initialLoading)const LinearProgressIndicator(),
          Expanded(child:_SettingsCategoryArrival(page:page,
            animate:_decorativeMotionEnabled(context)&&!conserveMotion,
            child:AbsorbPointer(absorbing:waiting,
            child:initialLoading?const SizedBox.shrink():settings.isEmpty?
              Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
                Text(tr('Could not load settings')),
                TextButton(onPressed:()=>task(load),child:Text(tr('Retry'))),
              ])):
              page==null?touchIndex():touchDetail(page),
          ))),
        ])),
      );}),{
        if(!waiting&&page==null)'Search settings':()=>searchFocus.requestFocus(),
        if(!waiting&&page!=null&&!widget.storageOnly)'Settings':backToIndex,
        if(!waiting&&!widget.storageOnly)'Windows appearance':chooseWindowsAppearance,
      }));
  }
}


// Settings categories share one route. Give the incoming content a short
// directional arrival without keeping a second list, its focus, or hidden
// controls alive. Search anchors and native actions exist on the first frame.
class _SettingsCategoryArrival extends StatefulWidget {
  final _SettingsCategory? page;
  final bool animate;
  final Widget child;
  const _SettingsCategoryArrival({required this.page,required this.animate,required this.child});
  @override State<_SettingsCategoryArrival> createState()=>_SettingsCategoryArrivalState();
}

class _SettingsCategoryArrivalState extends State<_SettingsCategoryArrival>
    with SingleTickerProviderStateMixin {
  late final arrival=AnimationController(vsync:this,value:1,
    duration:const Duration(milliseconds:_Motion.normal));
  @override void didUpdateWidget(covariant _SettingsCategoryArrival oldWidget){
    super.didUpdateWidget(oldWidget);
    if(!widget.animate){
      if(arrival.value!=1)arrival.value=1;
    }else if(oldWidget.page!=widget.page)arrival.forward(from:0);
  }
  @override void dispose(){arrival.dispose();super.dispose();}

  @override Widget build(BuildContext context){
    final direction=(Directionality.of(context)==TextDirection.rtl?-1.0:1.0)*
      (widget.page==null?-1.0:1.0);
    return ClipRect(child:AnimatedBuilder(animation:arrival,child:widget.child,
      builder:(_,child){
        final remaining=1-_Motion.settle.transform(arrival.value);
        return Transform.translate(offset:Offset(12*remaining*direction,0),
          child:Opacity(key:const ValueKey('settings-category-arrival'),
            opacity:1-.18*remaining,child:child));
      }));
  }
}

// Search is derived from the actual current settings rows; hidden controls
// (including legacy tools and retired options) cannot leak in.
String _widgetText(Widget? widget)=>widget is Text?widget.data??widget.textSpan?.toPlainText()??'':'';
String _settingsLabel(Widget item)=>switch(item){
  ListTile tile=>_widgetText(tile.title),
  SwitchListTile tile=>_widgetText(tile.title),
  RadioListTile<bool> tile=>_widgetText(tile.title),
  RadioListTile<String> tile=>_widgetText(tile.title),
  RadioListTile<int> tile=>_desktop?_widgetText(tile.title):'',
  _DesktopDiagnosticsExportRow _=>tr('Desktop diagnostics'),
  _DesktopCacheSelector selector=>tr(selector.label),
  _DesktopCalibrationBankRow row=>row.name,
  _=>'',
};
String _settingsSubtitle(Widget item)=>switch(item){
  ListTile tile=>_widgetText(tile.subtitle),
  SwitchListTile tile=>_widgetText(tile.subtitle),
  RadioListTile<bool> tile=>_widgetText(tile.subtitle),
  RadioListTile<String> tile=>_desktop?_widgetText(tile.subtitle):'',
  RadioListTile<int> tile=>_desktop?_widgetText(tile.subtitle):'',
  _DesktopDiagnosticsExportRow _=>tr('Save to file'),
  _DesktopCacheSelector selector=>selector.values.map(selector.format).join(' '),
  _DesktopCalibrationBankRow _=>tr('Apply calibration'),
  _=>'',
};
final _settingsRecent=<_SettingsHit>[];
class _SettingsHit{
  final _SettingsCategory page;
  final String group,label,detail;
  const _SettingsHit(this.page,this.group,this.label,this.detail);
  bool matches(String query){
    String normal(String s)=>s.toLowerCase().replaceAll('colour','color')
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+',unicode:true),' ');
    final value=normal('$label ${tr(label)} $detail $group ${tr(group)} ${page.title} ${tr(page.title)} '
      '${sourceKeysFor(label).join(' ')} ${sourceKeysFor(detail).join(' ')}');
    // Add synonyms only to applicable rows, not whole categories.
    final aliases={
      'lut':'lut color table calibration bin',
      'bluetooth':'ble wireless connection speed upload',
      'camera':'camera photograph chart measurement white balance',
      'theme':'appearance dark light oled display',
      'contrast':'accessibility contrast readability',
      'rendering budget':'performance preview speed efficiency',
      if(_desktop)'desktop cpu utilisation':'cpu utilization processor threads performance worker',
      if(_desktop)'image cache budget':'memory ram cache decoded thumbnails',
      if(_desktop)'disk cache':'storage drive thumbnails renders gib',
      'animations':'motion effects smoothness reduce motion startup launch splash',
      'profile':'presets profiles looks',
      'my calibration':'my frame',
      'start uncalibrated':'start with calibration off',
      'legacy':'classic old advanced',
      'calibration':'calibrate calibrated measurement',
    };
    final expanded='$value ${[for(final e in aliases.entries)if(value.contains(e.key))e.value].join(' ')}';
    return normal(query).trim().split(RegExp(r'\s+')).every(expanded.contains);
  }
}
// Shared with Help so the illustrated settings retain the current choices,
// order, labels and explanations without any preference writes.
const _animationModeDescription='Independent of preview rendering quality.';
List<Widget> _renderBudgetRows(String selected,ValueChanged<String?>? onChanged)=>[
  for(final mode in renderBudgets)RadioListTile<String>(
    title:Text(tr(mode)),value:mode,groupValue:selected,
    subtitle:Text(tr(switch(mode){
      'Power saving'=>'Smaller drafts and no background suggestions',
      'Performance'=>'Larger previews when device conditions allow',
      _=>'Adjust preview size to rendering speed',
    })),onChanged:onChanged),
];
List<Widget> _animationModeRows(String selected,ValueChanged<String?>? onChanged)=>[
  for(final mode in animationModes)RadioListTile<String>(
    key:ValueKey('animation-mode-$mode'),
    title:Text(tr(mode)),value:mode,groupValue:selected,
    subtitle:Text(tr(switch(mode){
      'Off'=>'No custom motion effects',
      'Minimal'=>'Smooth progress, fewer visual effects',
      'Adaptive'=>'Adjust animations to device and frame timing',
      _=>'All visual effects when accessibility permits',
    })),onChanged:onChanged),
];

// The live Settings and read-only Help show the same compact selectors.
class _DesktopCacheSelector extends StatelessWidget{
  final bool disk;
  final int value;
  final ValueChanged<int?>? onChanged;
  const _DesktopCacheSelector({required this.disk,required this.value,required this.onChanged});
  String get label=>disk?'Disk cache':'Image cache budget';
  List<int> get values=>disk?desktopDiskBudgets:desktopCacheBudgets;
  String format(int amount)=>disk?_diskLabel(amount):'$amount MiB';
  @override Widget build(BuildContext context)=>Padding(padding:_WinSpace.panelInsets,
    child:LayoutBuilder(builder:(context,box){
      final stacked=box.maxWidth<360||MediaQuery.textScalerOf(context).scale(16)>20.8;
      final control=Semantics(label:tr(label),child:InputDecorator(
        decoration:InputDecoration(isDense:true,enabled:onChanged!=null,
          contentPadding:const EdgeInsets.symmetric(horizontal:_WinSpace.related,vertical:_WinSpace.micro)),
        child:DropdownButtonHideUnderline(child:DropdownButton<int>(
          key:ValueKey(disk?'windows-disk-cache-budget':'windows-memory-cache-budget'),
          value:value,isExpanded:true,onChanged:onChanged,
          items:[for(final amount in values)DropdownMenuItem<int>(
            key:disk?null:ValueKey('desktop-cache-budget-$amount'),
            value:amount,child:Text(format(amount),textDirection:amount==0?null:TextDirection.ltr))],
        ))));
      final title=Text(tr(label),style:Theme.of(context).textTheme.bodyMedium);
      return stacked?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        title,const SizedBox(height:_WinSpace.related),control,
      ]):Row(children:[
        Expanded(child:title),const SizedBox(width:_WinSpace.related),
        SizedBox(width:164,child:control),
      ]);
    }));
}

// This is a file export, not a navigation destination. Keep the visible
// action explicit and aligned with the Windows preference controls.
class _DesktopDiagnosticsExportRow extends StatelessWidget {
  final VoidCallback? onExport;
  const _DesktopDiagnosticsExportRow({required this.onExport});
  @override Widget build(BuildContext context)=>Padding(
    key:const ValueKey('windows-diagnostics-export-row'),
    padding:_WinSpace.panelInsets,
    child:LayoutBuilder(builder:(context,box){
      final stacked=box.maxWidth<360||MediaQuery.textScalerOf(context).scale(16)>20.8;
      final title=Row(children:[
        const SizedBox(width:_WinSpace.icon,child:_StudioIcon(Icons.save_alt_outlined,size:_WinSpace.icon)),
        const SizedBox(width:_WinSpace.related),
        Expanded(child:Text(tr('Desktop diagnostics'),key:const ValueKey('windows-diagnostics-export-title'),
          style:Theme.of(context).textTheme.bodyMedium)),
      ]);
      final action=OutlinedButton(key:const ValueKey('desktop-export-diagnostics'),
        onPressed:onExport,child:Text(tr('Save to file')));
      return stacked?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        title,const SizedBox(height:_WinSpace.related),
        Padding(padding:const EdgeInsetsDirectional.only(start:_WinSpace.icon+_WinSpace.related),child:action),
      ]):Row(children:[
        Expanded(child:title),const SizedBox(width:_WinSpace.related),action,
      ]);
    }));
}

// Named calibration banks are actions, not a radio selection: the native
// status reports measurements, not the identity of an applied bank.
class _DesktopCalibrationBankRow extends StatelessWidget{
  final String name;
  final bool enabled,conserveMotion;
  final VoidCallback onApply,onExport,onDelete;
  const _DesktopCalibrationBankRow({required this.name,required this.enabled,required this.conserveMotion,
    required this.onApply,required this.onExport,required this.onDelete});
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    final label=Row(children:[
      const SizedBox(width:_WinSpace.icon,
        child:_StudioIcon(Icons.bookmark_outline,size:_WinSpace.icon)),
      const SizedBox(width:_WinSpace.related),
      Expanded(child:Text(name,style:theme.textTheme.bodyMedium)),
    ]);
    final apply=OutlinedButton(key:ValueKey('windows-calibration-bank-apply-$name'),
      onPressed:enabled?onApply:null,child:Text(tr('Apply calibration')));
    final options=_PhotoActionMenu(
      key:ValueKey('windows-calibration-bank-options-$name'),
      enabled:enabled,conserveMotion:conserveMotion,tooltip:tr('Calibration profile options'),
      items:const [('export','Export LUT (.bin)'),('delete','Delete calibration profile')],
      onSelected:(action,exit)async{
        await exit;
        if(!context.mounted||ModalRoute.isCurrentOf(context)!=true||!enabled)return;
        final life=WidgetsBinding.instance.lifecycleState;
        if(life!=null&&life!=AppLifecycleState.resumed&&life!=AppLifecycleState.detached)return;
        if(action=='export')onExport();
        if(action=='delete')onDelete();
      });
    return Padding(padding:_WinSpace.panelInsets,
      child:LayoutBuilder(builder:(context,box){
        final stacked=box.maxWidth<360||MediaQuery.textScalerOf(context).scale(16)>20.8;
        return stacked?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          label,const SizedBox(height:_WinSpace.related),
          Row(children:[
            const SizedBox(width:_WinSpace.icon+_WinSpace.related),
            Expanded(child:apply),const SizedBox(width:_WinSpace.related),options,
          ]),
        ]):Row(children:[
          Expanded(child:label),const SizedBox(width:_WinSpace.related),
          apply,const SizedBox(width:_WinSpace.related),options,
        ]);
      }));
  }
}

class _SettingsGroup extends StatelessWidget{
  final String title;
  final List<Widget> items;
  final String? description;
  final _SettingsHit? target;
  final GlobalKey? anchor;
  const _SettingsGroup(this.title,this.items,{this.description,this.target,this.anchor});
  @override Widget build(BuildContext context){
    if(items.isEmpty)return const SizedBox.shrink();
    final theme=Theme.of(context).textTheme;
    final compact=_desktop&&Theme.of(context).visualDensity.vertical<0;
    bool selected(Widget item)=>target!=null&&target!.label==_settingsLabel(item);
    return Padding(padding:EdgeInsets.only(bottom:_desktop?(compact?_inset:_WinSpace.section):24),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Padding(padding:const EdgeInsets.fromLTRB(4,0,4,8),child:Semantics(header:true,child:Text(tr(title),
          style:theme.titleSmall?.copyWith(color:_accentInk,fontWeight:FontWeight.w700)))),
        if(description!=null)Padding(padding:EdgeInsets.fromLTRB(4,0,4,_gap),
          child:Text(tr(description!),style:theme.bodySmall)),
        Material(color:surface,shape:RoundedRectangleBorder(borderRadius:_desktop?_desktopPanelRadius:_cardRadius,
          side:BorderSide(color:_hairline)),clipBehavior:Clip.antiAlias,
          child:ListTileTheme(
            minLeadingWidth:24,horizontalTitleGap:_desktop?12:_gap,
            contentPadding:EdgeInsets.symmetric(horizontal:_inset,vertical:compact?0:4),
            dense:compact,iconColor:_accentInk,
            child:Column(children:[
            for(int i=0;i<items.length;i++)...[
              if(i!=0)Divider(height:1,thickness:1,indent:_desktop?52:_inset+24+_gap,endIndent:_inset,color:_hairline),
              if(selected(items[i]))ColoredBox(key:anchor,color:_lilacWash,child:items[i])else items[i],
            ],
          ]))),
      ]));
  }
}

class _SettingsActions extends StatelessWidget {
  final List<Widget> children;
  const _SettingsActions(this.children);
  @override Widget build(BuildContext context)=>Material(
    color:surface,child:SafeArea(top:false,child:Container(
      decoration:BoxDecoration(border:Border(top:BorderSide(color:_hairline))),
      padding:const EdgeInsets.fromLTRB(_inset,8,_inset,8),
      child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,
        children:children))));
}
