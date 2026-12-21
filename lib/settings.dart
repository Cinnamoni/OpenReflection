part of 'main.dart';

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
  const Workspace(this.edit,this.proof,{super.key,this.catalog=const {},this.initialCategory});
  @override State<Workspace> createState()=>_WorkspaceState();
}
class _WorkspaceState extends State<Workspace>{
  Map settings={},presets={};
  bool loading=false,initialLoading=true;
  bool professionalCalibration=false;
  Int32List? firstCalibrationSheet;
  int get chartPage=>professionalCalibration&&firstCalibrationSheet!=null?1:0;
  _SettingsCategory? category;
  final searchController=TextEditingController();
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
  @override void dispose(){searchFocus.dispose();searchController.dispose();super.dispose();}
  void openHit(_SettingsHit hit){
    searchFocus.unfocus();
    if(hit.page==_SettingsCategory.updates){
      openPage(context,const SoftwareUpdates());return;
    }
    _settingsRecent.removeWhere((r)=>r.page==hit.page&&r.label==hit.label);
    _settingsRecent.insert(0,hit);
    if(_settingsRecent.length>5)_settingsRecent.removeLast();
    setState((){category=hit.page;target=null;});
    if(hit.group.isNotEmpty){
      setState(()=>target=hit);
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(mounted&&targetKey.currentContext!=null){
          Scrollable.ensureVisible(targetKey.currentContext!,alignment:.05,duration:_motion(context,220));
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
      if(mounted){_readAppearance(opts);contrastMode.value=opts['highContrast']==true;}
      if(mounted)setState((){settings=opts;presets=jsonDecode(opts['presets']);});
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
    try{await openPage(context,Reader(data));}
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
    final next=await showModalBottomSheet<String>(context:context,useSafeArea:true,
      builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,padding:const EdgeInsets.fromLTRB(16,0,16,20),children:[
        Text(tr('Theme'),style:Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height:12),
        for(final mode in _appearances)ListTile(
          leading:Container(width:42,height:42,decoration:BoxDecoration(
            borderRadius:BorderRadius.circular(12),border:Border.all(color:_hairline),
            color:mode=='Light'?const Color(0xfff6f4fa):mode=='OLED'?Colors.black:const Color(0xff302c3b)),
            child:Icon(mode=='Light'?Icons.light_mode_outlined:mode=='Dark'?Icons.dark_mode_outlined:Icons.contrast,
              color:mode=='Light'?const Color(0xff63329e):accent)),
          title:Text(tr(mode)),selected:appearance.value==mode,
          subtitle:mode=='OLED'?Text(tr('Pure black backgrounds')):null,
          trailing:appearance.value==mode?Icon(Icons.check_rounded,color:_accentInk):null,
          onTap:()=>Navigator.pop(ctx,mode)),
      ])));
    if(!mounted||next==null||next==appearance.value)return;
    await task(()async{
      if(await bridge.invokeMethod<bool>('setAppearance',next)!=true)throw StateError(tr('Could not save theme'));
      appearance.value=next;
    });
  }
  Widget toggle(String key,String title,IconData icon,{String? detail,bool enabled=true})=>SwitchListTile(
    secondary:Icon(icon),title:Text(tr(title)),subtitle:detail==null?null:Text(tr(detail)),
    contentPadding:const EdgeInsets.symmetric(horizontal:_inset,vertical:3),
    value:settings[key]==true,
    onChanged:enabled?(v)=>task(()async{
      await bridge.invokeMethod('setting',{'key':key,'value':v});
      await load();
    }):null);

  void storePreset()=>task(()async{
    if(await saveLook(context,presets,widget.edit!) && mounted)await load();
  });

  bool get advancedEnabled=>settings['advanced']==true;
  bool get measured=>settings['measured']==true;
  bool get officialEnabled=>settings['officialSupport']==true;
  bool get officialAvailable=>settings['officialAvailable']==true;
  bool get calibrationOff=>settings['calibrationOff']==true;
  bool get hasEdit=>widget.edit!=null;
  String get calibrationStatus=>tr(measured?
    (settings['measurementCount']==96?'96 measured colours · Professional':settings['mix51']==true?'51 measured colours':'6 measured inks'):'Using standard colours');

  // Use the same surface, contrast and focus colours as the rest of the editor.
  Widget section(String title,List<Widget> items,{String? description})=>
    _SettingsGroup(title,items,description:description,
      target:target?.page==category&&target?.group==title?target:null,anchor:targetKey);

  List<_SettingsHit> get searchable=>[
    for(final page in _SettingsCategory.values)...[
      _SettingsHit(page,'',page.title,''),
      for(final group in detail(page).whereType<_SettingsGroup>())
        for(final item in group.items)
          if(_settingsLabel(item).isNotEmpty)
            _SettingsHit(page,group.title,_settingsLabel(item),_settingsSubtitle(item)),
    ],
  ];
  Widget searchBox()=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(
    key:const ValueKey('settings-search'),controller:searchController,focusNode:searchFocus,onTapOutside:(_)=>searchFocus.unfocus(),
    decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr('Search settings'),
      suffixIcon:query.isEmpty?null:IconButton(tooltip:tr('Clear search'),icon:const Icon(Icons.close),
        onPressed:(){searchController.clear();setState(()=>query='');}),
      filled:true,fillColor:surface,border:OutlineInputBorder(borderRadius:_cardRadius,borderSide:BorderSide.none)),
    onChanged:(value)=>setState(()=>query=value.trim())));
  List<Widget> searchResults(){
    final available=searchable;
    if(query.isEmpty){
      final recent=_settingsRecent.where((r)=>available.any((a)=>a.page==r.page&&a.label==r.label&&a.group==r.group));
      return [if(recent.isNotEmpty)section('Recent settings',[for(final r in recent)hitRow(r)])];
    }
    final hits=available.where((h)=>h.matches(query)).toList();
    return [if(hits.isEmpty)Padding(padding:const EdgeInsets.all(20),child:Text(tr('No matching settings')))
      else for(final hit in hits)hitRow(hit)];
  }
  Widget hitRow(_SettingsHit hit)=>ListTile(
    leading:Icon(hit.page.icon),title:Text(tr(hit.label)),
    subtitle:Text([tr(hit.page.title),if(hit.group.isNotEmpty)tr(hit.group)].join(' · ')),
    trailing:const Icon(Icons.chevron_right),onTap:()=>openHit(hit));

  Widget row(IconData icon,String label,VoidCallback? action,{String? detail})=>
    rowTile(icon,label,action,detail:detail==null?null:tr(detail));

  Widget categoryTile(_SettingsCategory page,String detail)=>ListTile(
    key:ValueKey('settings-category-${page.name}'),
    leading:Container(width:40,height:40,decoration:BoxDecoration(
      color:_lilacWash,borderRadius:BorderRadius.circular(12)),
      alignment:Alignment.center,child:Icon(page.icon,color:_accentInk,size:22)),
    title:Text(tr(page.title)),subtitle:Text(detail),
    trailing:Icon(Icons.chevron_right,color:_secondaryText,size:22),
    onTap:()=>openHit(_SettingsHit(page,'',page.title,'')));

  List<Widget> index()=>[
    section('General',[
      categoryTile(_SettingsCategory.appearance,tr(appearance.value)),
      categoryTile(_SettingsCategory.frame,_frames[settings['hardware']]??tr('Choose your frame')),
      categoryTile(_SettingsCategory.editor,tr(advancedEnabled?
        'Advanced adjustments and legacy tools':'Adjustments and test previews')),
    ]),
    section('Colour & calibration',[
      categoryTile(_SettingsCategory.tables,tr('Startup, Official and imported LUTs')),
      categoryTile(_SettingsCategory.camera,calibrationStatus),
    ]),
    section('Library & reading',[
      categoryTile(_SettingsCategory.library,tr('Favourites and sent photos')),
      categoryTile(_SettingsCategory.looks,tr('Manage and share presets')),
      categoryTile(_SettingsCategory.reading,tr('EPUB, CBZ or PDF')),
    ]),
    section('Support',[
      categoryTile(_SettingsCategory.help,tr('Getting started')),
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
      banks:(settings['banks'] as List? ?? []).cast<String>()));
    if(mounted)await load();
  });

  void reviewChart()=>task(()async{
    final bytes=await bridge.invokeMethod<Uint8List>('chart',chartPage);
    if(mounted&&bytes!=null)await openPage(context,Review(bytes,professionalCalibration?'Calibration chart · Sheet ${chartPage+1}':'Calibration chart'));
  });

  void reviewValidation()=>task(()async{
    final bytes=await bridge.invokeMethod<Uint8List>('chart',2);
    if(mounted&&bytes!=null)await openPage(context,Review(bytes,'Independent validation sheet'));
  });

  void validateCalibration(String cmd)=>task(()async{
    final scan=await bridge.invokeMethod<Map>(cmd,2);
    if(!mounted||scan==null)return;
    try{
      if(await openPage<bool>(context,ChartReview(scan,requiredPage:2))!=true||!mounted)return;
      final names=(settings['banks'] as List? ?? []).cast<String>();
      await openPage(context,_ValidationReport(names));
    }finally{await bridge.invokeMethod('releaseScan');}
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
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(tr('Remove measured colours?')),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
        TextButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Reset'))),
      ]));
    if(ok==true){await bridge.invokeMethod('apply',false);await load();}
  });

  List<Widget> detail(_SettingsCategory page){
    switch(page){
      case _SettingsCategory.appearance:
        return [
          section('Display',[
            row(Icons.palette_outlined,'Theme',chooseTheme,detail:appearance.value),
            toggle('highContrast','High contrast',Icons.contrast,
              detail:'Increase contrast for text and controls.'),
          ]),
        ];
      case _SettingsCategory.frame:
        return [
          section('Frame',[
            row(Icons.devices_outlined,'Frame hardware',chooseHardware,detail:_frames[settings['hardware']]),
          ]),
          section('Transfer',[
            toggle('confirmSend','Confirm editor sends',Icons.check_circle_outline,
              detail:'Review the image before sending it from the editor.'),
            toggle('fast','Fast Bluetooth transfer',Icons.bluetooth,
              detail:'Use the faster transfer mode when available.'),
          ]),
        ];
      case _SettingsCategory.editor:
        return [
          section('Adjustments',[
            toggle('advanced','Advanced adjustments',Icons.tune,
              detail:'Show additional editing controls and legacy tools.'),
          ]),
          if(advancedEnabled)section('Legacy tools',[
            row(Icons.more_horiz_outlined,'Classic Studio',()=>bridge.invokeMethod('studio'),
              detail:'Legacy presets and specialist tools'),
          ]),
          section('Diagnostics',[
            if(widget.proof!=null)
              row(Icons.grid_view_outlined,'Six-way test sheet',()=>openPage(context,CropSheet(widget.proof!)),
                detail:'Compare colour tables and dithering on the frame.')
            else ListTile(leading:const Icon(Icons.grid_view_outlined),
              title:Text(tr('Six-way test sheet')),
              subtitle:Text(tr('Open a photo to create a test sheet.')),enabled:false),
          ]),
        ];
      case _SettingsCategory.tables:
        return [
          section('Derivative base',[
            ListTile(leading:const Icon(Icons.account_tree_outlined),
              title:Text(tr(settings['derivativeBase'] as String? ??
                (officialEnabled&&officialAvailable?'Official':measured?'My Frame':'Standard'))),
              subtitle:Text(tr('Creative colour tables inherit the active calibration automatically.'))),
          ]),
          section('Startup',[
            toggle('calibrationOff','Start with calibration Off',Icons.do_not_disturb_on_outlined,
              detail:'Open new photos with colour calibration disabled.'),
          ]),
          section('Official',[
            toggle('officialSupport','Official support',Icons.verified_outlined,
              detail:'Enable supported colour tables from the installed Reflection Frame app.'),
            if(officialEnabled&&!officialAvailable)
              ListTile(leading:const Icon(Icons.info_outline),
                title:Text(tr('Install a compatible Reflection Frame app to use Official.'))),
            if(officialEnabled&&officialAvailable)
              toggle('startOfficial','Start with Official',Icons.play_circle_outline,
                enabled:!calibrationOff,detail:calibrationOff?
                  'Turn off Start with calibration Off to enable this option.':
                  'Use Official when opening new photos.'),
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
            ListTile(leading:Icon(measured?Icons.check_circle_outline:Icons.color_lens_outlined),
              title:Text(calibrationStatus),subtitle:Text(tr('Camera measurements are used by My Frame.'))),
            if(measured&&hasEdit)
              row(Icons.photo_outlined,'Use My Frame on this photo',()=>Navigator.pop(context,'myFrame')),
          ]),
          section('Guided calibration',[
            row(Icons.auto_awesome_outlined,
              (settings['calibrationDraft'] as String? ?? '').isNotEmpty?'Resume calibration wizard':'Start calibration wizard',
              calibrationWizard,detail:'Guided transfer, capture, verification and saving.'),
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
              leading:Icon(chartPage==0?Icons.looks_one_outlined:Icons.check_circle_outline),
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
          if(measured)section('Independent validation',[
            row(Icons.grid_on,'Review validation sheet',reviewValidation,
              detail:'45 unseen mixtures, including four-ink colours. Send to your frame first.'),
            row(Icons.photo_camera_outlined,'Photograph validation sheet',()=>validateCalibration('camera')),
            row(Icons.photo_library_outlined,'Choose validation photo',()=>validateCalibration('sample')),
          ],description:'Checks the current model against new measurements without modifying your calibration.'),
          section('Calibration profiles',[
            if(measured)row(Icons.bookmark_add_outlined,'Save calibration profile',saveCalibration),
            if(measured)row(Icons.file_download_outlined,'Export active LUT (.bin)',()=>exportCalibration(),
              detail:'Import later from Colour tables.'),
            for(final bank in settings['banks']??[])
              ListTile(leading:const Icon(Icons.bookmark_outline),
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
              ListTile(leading:const Icon(Icons.bookmark_border),title:Text(tr('No saved calibration profiles')),
                subtitle:Text(tr('Measure the chart to save a profile.'))),
          ]),
          if(measured)section('Reset',[
            row(Icons.restart_alt_outlined,'Reset camera calibration',resetCalibration),
          ]),
        ];
      case _SettingsCategory.library:
        return [
          section('Photos',[
            for(final star in [true,false])
              row(star?Icons.favorite_border:Icons.history_outlined,
                star?'Favourites':'Sent photos',()=>openPage(context,LibraryGrid(star))),
          ]),
          section('Storage',[
            toggle('keep','Keep sent photos',Icons.save_outlined,
              detail:'Keep a local copy of images sent to the frame.'),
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
            if(presets.isEmpty)ListTile(leading:const Icon(Icons.bookmark_border),
              title:Text(tr('No saved looks')),subtitle:Text(tr('Save a look in the editor or import a preset.'))),
            for(final name in presets.keys)
              ListTile(leading:const Icon(Icons.bookmark_outline),title:Text(name),
                subtitle:hasEdit?null:Text(tr('Open a photo to apply this look.')),
                onTap:hasEdit?()=>Navigator.pop(context,presets[name]):null,
                trailing:IconButton(tooltip:tr('Delete look'),icon:const Icon(Icons.delete_outline),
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
        return [
          section('Guides',[
            row(Icons.school_outlined,'Getting started',()=>playTour(context)),
          ]),
        ];
      case _SettingsCategory.updates:
        return [section('Software updates',[row(Icons.system_update_outlined,'Check for updates',()=>openPage(context,const SoftwareUpdates()))])];
    }
  }

  void backToIndex(){
    if(!loading&&category!=null)setState((){category=null;target=null;query='';searchController.clear();});
  }

  @override Widget build(BuildContext context){
    final page=category;
    final waiting=loading||initialLoading;
    return PopScope(
      canPop:!loading&&page==null,
      onPopInvokedWithResult:(didPop,result){if(!didPop&&!loading)backToIndex();},
      child:Scaffold(
        appBar:AppBar(title:Text(tr(page?.title??'Settings')),
          leading:page!=null?BackButton(onPressed:backToIndex):null),
        body:SafeArea(child:Column(children:[
          if(waiting)const LinearProgressIndicator(),
          Expanded(child:AbsorbPointer(absorbing:waiting,
            child:initialLoading?const SizedBox.shrink():settings.isEmpty?
              Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
                Text(tr('Could not load settings')),
                TextButton(onPressed:()=>task(load),child:Text(tr('Retry'))),
              ])):
              page==null?ListView(key:const PageStorageKey('settings-index'),
                padding:const EdgeInsets.fromLTRB(_inset,8,_inset,8),children:[
                  searchBox(),if(query.isNotEmpty||searchFocus.hasFocus)...searchResults(),
                  if(query.isEmpty&&!searchFocus.hasFocus)...index(),
                ]):target!=null?SingleChildScrollView(
                  key:ValueKey('settings-target-${target!.label}'),
                  padding:const EdgeInsets.fromLTRB(_inset,8,_inset,8),
                  child:Column(children:detail(page))):
                ListView(key:PageStorageKey('settings-${page.name}'),
                  padding:const EdgeInsets.fromLTRB(_inset,8,_inset,8),children:detail(page)),
          )),
        ])),
      ));
  }
}


class _ValidationReport extends StatefulWidget{
  final List<String> names;
  final bool confirm;
  const _ValidationReport(this.names,{this.confirm=false});
  @override State<_ValidationReport> createState()=>_ValidationReportState();
}
class _ValidationReportState extends State<_ValidationReport>{
  Map? results;
  String? saved;
  Object? error;
  bool busy=true;
  @override void initState(){super.initState();load();}
  Future<void> load()async{
    setState((){busy=true;error=null;});
    try{
      final data=await bridge.invokeMethod<Map>('validationReport',saved);
      if(mounted)setState(()=>results=data);
    }catch(e){if(mounted)setState(()=>error=e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  String value(Map data,String key)=>(data[key] as num).toStringAsFixed(2);
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(tr('Calibration validation'))),
    body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:[
      const Text('45 unseen mixtures · camera-relative CIEDE2000'),
      const SizedBox(height:8),
      Text('Lower error is better. These estimates compare the predicted mixture with the photographed patch after black/white normalization; they are not certified colour measurements.',style:TextStyle(color:_secondaryText)),
      if(widget.names.isNotEmpty)DropdownButtonFormField<String>(
        value:saved,isExpanded:true,decoration:const InputDecoration(labelText:'Compare saved calibration'),
        items:[const DropdownMenuItem<String>(value:null,child:Text('None')),
          for(final name in widget.names)DropdownMenuItem(value:name,child:Text(name,overflow:TextOverflow.ellipsis))],
        onChanged:busy?null:(v){setState(()=>saved=v);load();}),
      if(busy)const Padding(padding:EdgeInsets.all(20),child:Center(child:CircularProgressIndicator())),
      if(error!=null)ListTile(title:Text(error.toString()),trailing:IconButton(onPressed:load,icon:const Icon(Icons.refresh))),
      if(!busy&&error==null&&results!=null)for(final entry in results!.entries)
        Padding(padding:const EdgeInsets.only(top:12),child:Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(entry.key.toString(),style:Theme.of(context).textTheme.titleMedium),
          const SizedBox(height:10),
          for(final item in {'mean':'Mean ΔE00','max':'Maximum ΔE00','neutral':'Neutral ΔE00','lightness':'Mean lightness error','hue':'Mean hue component'}.entries)
            Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Row(children:[Expanded(child:Text(item.value)),Text(value(entry.value as Map,item.key))])),
          const SizedBox(height:8),
          const Text('Measured / predicted'),
          for(int row=0;row<9;row++)Row(children:[
            for(int i=row*5;i<row*5+5;i++)Expanded(child:Padding(padding:const EdgeInsets.all(2),child:Column(children:[
              Container(height:16,color:Color((entry.value['observed'] as Int32List)[i])),
              Container(height:16,color:Color((entry.value['predicted'] as Int32List)[i])),
            ]))),
          ]),
        ])))),
      if(widget.confirm&&!busy&&error==null&&results!=null)
        FilledButton(onPressed:()=>Navigator.pop(context,true),child:Text(tr('Accept validation report'))),
    ])));
}

// Search is derived from the actual current settings rows; hidden controls
// (including legacy tools and unavailable Official options) cannot leak in.
String _widgetText(Widget? widget)=>widget is Text?widget.data??widget.textSpan?.toPlainText()??'':'';
String _settingsLabel(Widget item)=>switch(item){
  ListTile tile=>_widgetText(tile.title),
  SwitchListTile tile=>_widgetText(tile.title),
  RadioListTile<bool> tile=>_widgetText(tile.title),
  _=>'',
};
String _settingsSubtitle(Widget item)=>switch(item){
  ListTile tile=>_widgetText(tile.subtitle),
  SwitchListTile tile=>_widgetText(tile.subtitle),
  RadioListTile<bool> tile=>_widgetText(tile.subtitle),
  _=>'',
};
final _settingsRecent=<_SettingsHit>[];
class _SettingsHit{
  final _SettingsCategory page;
  final String group,label,detail;
  const _SettingsHit(this.page,this.group,this.label,this.detail);
  bool matches(String query){
    String normal(String s)=>s.toLowerCase().replaceAll('colour','color')
      .replaceAll(RegExp(r'[^a-z0-9æøåé]+'),' ');
    final value=normal('$label ${tr(label)} $detail $group ${tr(group)} ${page.title} ${tr(page.title)} '
      '${_nb.entries.where((e)=>e.value==label||e.value==detail).map((e)=>e.key).join(' ')}');
    // Add synonyms only to applicable rows, not whole categories.
    final aliases={
      'lut':'lut color table calibration bin',
      'bluetooth':'ble wireless connection speed upload',
      'camera':'camera photograph chart measurement white balance',
      'theme':'appearance dark light oled display',
      'contrast':'accessibility contrast readability',
      'profile':'presets profiles looks',
      'official':'official manufacturer stock vendor',
      'legacy':'classic old advanced',
      'calibration':'calibrate calibrated measurement',
    };
    final expanded='$value ${[for(final e in aliases.entries)if(value.contains(e.key))e.value].join(' ')}';
    return normal(query).trim().split(RegExp(r'\s+')).every(expanded.contains);
  }
}
class _SettingsGroup extends StatelessWidget{
  final String title;
  final List<Widget> items;
  final String? description;
  final _SettingsHit? target;
  final GlobalKey anchor;
  const _SettingsGroup(this.title,this.items,{this.description,this.target,required this.anchor});
  @override Widget build(BuildContext context){
    if(items.isEmpty)return const SizedBox.shrink();
    final theme=Theme.of(context).textTheme;
    bool selected(Widget item)=>target!=null&&target!.label==_settingsLabel(item);
    return Padding(padding:const EdgeInsets.only(bottom:22),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Padding(padding:const EdgeInsets.fromLTRB(4,0,4,8),child:Text(tr(title),
          style:theme.titleSmall?.copyWith(color:_accentInk,fontWeight:FontWeight.w700))),
        if(description!=null)Padding(padding:const EdgeInsets.fromLTRB(4,0,4,10),
          child:Text(tr(description!),style:theme.bodySmall)),
        Material(color:surface,shape:RoundedRectangleBorder(borderRadius:_panelRadius,
          side:BorderSide(color:_hairline)),clipBehavior:Clip.antiAlias,
          child:Column(children:[
            for(int i=0;i<items.length;i++)...[
              if(i!=0)Divider(height:1,thickness:1,indent:_inset,endIndent:_inset,color:_hairline),
              if(selected(items[i]))ColoredBox(key:anchor,color:_lilacWash,child:items[i])else items[i],
            ],
          ])),
      ]));
  }
}
