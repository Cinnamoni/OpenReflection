// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Read-only crops of the current native UI. Use the live app theme, controls,
/// translations, icons and reusable widgets, not screenshots containing
/// English text or private photos. No preview calls app state or the bridge.
/// Outside Help these controls are interactive; here they are illustrations.
class _HelpUiExample extends StatelessWidget {
  final String guide;
  final int index;
  final _HelpPanel panel;
  const _HelpUiExample(this.guide,this.index,this.panel);

  static bool supports(String guide,int index)=>
    // These examples explain physical colour or Android's external share
    // sheet, not an in-app control.
    !(guide=='first'&&index==1||guide=='colours'&&index==0||
      guide=='dither'&&index==0);

  static void _noop(){}
  static bool preservesPainter(String kind)=>const [
    'compare-original','compare-left-right','compare-top-bottom','ideal-softening',
  ].contains(kind);

  Widget icon(IconData glyph,{String? tooltip})=>IconButton(
    tooltip:tooltip==null?null:tr(tooltip),onPressed:_noop,icon:_StudioIcon(glyph));
  Widget button(String label,{IconData? glyph,bool primary=true})=>primary?
    (glyph==null?FilledButton(onPressed:_noop,child:Text(tr(label),textAlign:TextAlign.center)):
      FilledButton.icon(onPressed:_noop,icon:_StudioIcon(glyph),label:Text(tr(label),textAlign:TextAlign.center))):
    (glyph==null?OutlinedButton(onPressed:_noop,child:Text(tr(label),textAlign:TextAlign.center)):
      OutlinedButton.icon(onPressed:_noop,icon:_StudioIcon(glyph),label:Text(tr(label),textAlign:TextAlign.center)));
  Widget action(String label)=>ConstrainedBox(constraints:const BoxConstraints(maxWidth:120),
    child:TextButton(onPressed:_noop,child:Text(tr(label),textAlign:TextAlign.center)));
  Widget title(BuildContext ctx,String label)=>Text(tr(label),style:Theme.of(ctx).textTheme.titleLarge);
  Widget header(BuildContext ctx,String label,{List<Widget> actions=const [],bool back=true,String? status})=>
    Row(children:[
      if(label=='OpenReflection')icon(Icons.settings_outlined,tooltip:'Settings')
      else if(back)icon(Icons.arrow_back),
      Expanded(child:status==null?Text(tr(label),style:Theme.of(ctx).appBarTheme.titleTextStyle,
        maxLines:2,overflow:TextOverflow.ellipsis):Wrap(children:[
          Text(tr(label),style:Theme.of(ctx).appBarTheme.titleTextStyle),
          Text(' · ${tr(status)}',style:Theme.of(ctx).appBarTheme.titleTextStyle),
        ])),
      ...actions,
      if(label=='OpenReflection'&&actions.isEmpty)icon(Icons.language_rounded,tooltip:'Language'),
    ]);
  Widget screen(BuildContext ctx,String label,List<Widget> children,{List<Widget> actions=const [],bool back=true,String? status})=>
    Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
      header(ctx,label,actions:actions,back:back,status:status),
      Padding(padding:const EdgeInsets.fromLTRB(10,4,10,10),
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:children)),
    ]);
  Widget tile(String label,IconData glyph,{String? detail,Widget? trailing,bool selected=false})=>ListTile(
    contentPadding:const EdgeInsets.symmetric(horizontal:10,vertical:1),
    leading:_StudioIcon(glyph,color:_accentInk),title:Text(tr(label)),
    subtitle:detail==null?null:Text(tr(detail)),trailing:trailing??const _StudioIcon(Icons.chevron_right),
    selected:selected,selectedTileColor:_lilacWash,onTap:_noop);
  Widget toggle(String label,IconData glyph,{bool value=true,String? detail})=>SwitchListTile(
    contentPadding:const EdgeInsets.symmetric(horizontal:4),
    secondary:_StudioIcon(glyph,color:_accentInk),title:Text(tr(label)),subtitle:detail==null?null:Text(tr(detail)),
    value:value,onChanged:(_){});
  // The Windows send dialog uses a trailing action bar, with the same
  // secondary-before-primary order when enlarged text requires a stack.
  Widget phoneActions({String? secondary,String? primary})=>LayoutBuilder(builder:(ctx,box){
    final actions=<Widget>[
      if(secondary!=null)TextButton(onPressed:_noop,child:Text(tr(secondary))),
      if(primary!=null)FilledButton(onPressed:_noop,child:Text(tr(primary))),
    ];
    final stacked=box.maxWidth<340||MediaQuery.textScalerOf(ctx).scale(16)>20.8;
    return stacked?Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,
      children:[for(int i=0;i<actions.length;i++)...[if(i>0)const SizedBox(height:8),actions[i]]]):
      Wrap(alignment:WrapAlignment.end,spacing:8,runSpacing:8,crossAxisAlignment:WrapCrossAlignment.center,children:actions);
  });
  Widget phoneTransferStages(BuildContext ctx,String selected){
    final theme=Theme.of(ctx),colors=theme.colorScheme;
    return Container(
      padding:const EdgeInsets.all(10),
      decoration:BoxDecoration(color:colors.surfaceContainerLow,borderRadius:_desktopPanelRadius,
        border:Border.all(color:colors.outlineVariant)),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(trFormat('{pairing} · {address} · {speed} Bluetooth',{
          'pairing':tr('Pairing configured'),'address':'192.168.1.10','speed':tr('Standard')}),
          textAlign:TextAlign.center,style:theme.textTheme.bodySmall),
        const SizedBox(height:8),
        Wrap(alignment:WrapAlignment.center,spacing:4,runSpacing:4,children:[
          for(final stage in ['Tap','Connect','Send to frame','Accepted'])
            Semantics(key:ValueKey('help-phone-stage-$stage'),selected:stage==selected,
              child:DecoratedBox(decoration:BoxDecoration(
                color:stage==selected?colors.secondaryContainer:colors.surface,
                border:Border.all(color:highContrast?colors.onSurface:colors.outlineVariant),
                borderRadius:_desktopControlRadius),
                child:Padding(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),
                  child:Text(tr(stage),textAlign:TextAlign.center,
                    style:theme.textTheme.labelMedium?.copyWith(
                      color:stage==selected?colors.onSecondaryContainer:highContrast?colors.onSurface:colors.onSurfaceVariant,
                      fontWeight:stage==selected?FontWeight.w600:FontWeight.normal))))),
        ]),
      ]));
  }
  Widget search(String label)=>TextField(readOnly:true,decoration:InputDecoration(
    prefixIcon:const _StudioIcon(Icons.search),hintText:tr(label),isDense:true));
  Widget choices(List<String> labels,String selected)=>Wrap(spacing:_desktop?_gap:6,runSpacing:_desktop?_gap:4,children:[
    for(final label in labels)ChoiceChip(label:Text(tr(label)),selected:label==selected,
      showCheckmark:false,onSelected:(_){})]);
  Widget photo(BuildContext ctx,String kind,{double height=112,double width=132,bool originalPainter=false})=>
    Align(alignment:Alignment.center,child:SizedBox(width:width,height:height,
      child:CustomPaint(key:originalPainter?ValueKey('help-art-$kind'):null,
        painter:_HelpArt(kind,Theme.of(ctx).colorScheme))));
  Widget artwork(BuildContext ctx,{String kind='art',double height=112})=>
    photo(ctx,kind,height:height,width:height*.75);
  Widget diagnosticPreview(BuildContext ctx,{required bool shadow})=>Align(
    alignment:Alignment.center,child:SizedBox(height:126,width:96,child:CustomPaint(
      painter:_HelpArt('art',Theme.of(ctx).colorScheme),
      foregroundPainter:_HelpDiagnosticSample(shadow),
    )));
  Widget thumbnails(BuildContext ctx,{bool favorite=false,bool selection=false,bool queue=false})=>Row(children:[
    for(int i=0;i<3;i++)Expanded(child:Padding(padding:const EdgeInsets.all(3),child:Stack(children:[
      Container(height:76,decoration:BoxDecoration(color:_interactive,borderRadius:_cardRadius,
        border:Border.all(color:_hairline)),
        child:ClipRRect(borderRadius:_cardRadius,child:CustomPaint(
          painter:_HelpArt(['art','soft','bright'][i],Theme.of(ctx).colorScheme),child:const SizedBox.expand()))),
      if(queue)Positioned(right:0,top:0,child:IconButton(
        tooltip:tr(['Unfavourite','Saving…','Favourite'][i]),onPressed:_noop,
        icon:_LibraryFavouriteMark(pending:i==1,starred:i==0,animate:false)))
      else if(selection&&i<2)Positioned.fill(child:ClipRRect(borderRadius:_cardRadius,
        child:ColoredBox(color:_accentInk.withOpacity(.4),
          child:const Center(child:_StudioIcon(Icons.check_circle,color:Colors.white)))))
      else if(favorite&&i<2)PositionedDirectional(top:3,end:3,child:Container(
        padding:const EdgeInsets.all(3),decoration:BoxDecoration(color:surface,shape:BoxShape.circle),
        child:_StudioIcon(Icons.favorite,color:_accentInk,size:17))),
    ]))),
  ]);
  Widget libraryTabs(int selected,{bool allProjects=false})=>_HomeLibraryTabs(selected:selected,enabled:true,animate:false,onSelected:(_) {},allProjects:allProjects);
  Widget librarySearch()=>Row(children:[
    Expanded(child:search('Search photos and albums')),
    icon(Icons.tune,tooltip:'Sort and filter'),
  ]);
  Widget shelf(BuildContext ctx,int selected)=>Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[
        Expanded(child:Wrap(spacing:4,crossAxisAlignment:WrapCrossAlignment.center,children:[
          title(ctx,'Library'),const _StudioIcon(Icons.chevron_right,size:20),
          if(selected==0)Text(_projectCount(6),style:Theme.of(ctx).textTheme.bodySmall),
        ])),action(selected==0?'Manage':'View all')]),
      libraryTabs(selected),const SizedBox(height:10),
      if(selected==0)Align(alignment:AlignmentDirectional.centerStart,child:TextButton.icon(
        onPressed:_noop,icon:const _StudioIcon(Icons.play_circle_outline,size:20),
        label:Text(tr('Continue editing')))),
      const SizedBox(height:4),
      Row(children:[
        for(int i=0;i<2;i++)...[
          if(i>0)const SizedBox(width:10),
          Expanded(child:AspectRatio(aspectRatio:.75,child:Material(color:surface,
            shape:RoundedRectangleBorder(borderRadius:_panelRadius,side:BorderSide(color:_hairline)),
            clipBehavior:Clip.antiAlias,child:Stack(fit:StackFit.expand,children:[
              CustomPaint(painter:_HelpArt(['art','soft'][i],Theme.of(ctx).colorScheme)),
              if(selected==0)Positioned(right:0,bottom:0,child:SizedBox.square(dimension:48,
                child:IconButton(tooltip:tr('Project options'),onPressed:_noop,
                  icon:_projectActionIcon(Icons.more_vert)))),
            ])))),
        ],
      ]),
      _HomeShelfPager(projects:selected==0,first:1,last:2,count:6,onPrevious:null,onNext:_noop),
    ]);
  Widget homeCreate(BuildContext ctx)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    title(ctx,'Create'),const SizedBox(height:8),
    for(final (label,detail,glyph,primary) in [
      ('Choose photo','Single photo',Icons.add_photo_alternate_outlined,true),
      ('Create collage','2–12 photos',Icons.dashboard_outlined,false),
    ])Padding(padding:const EdgeInsets.only(bottom:6),child:Material(
      color:primary&&!highContrast&&!_oled?_lilacWash:surface,
      shape:RoundedRectangleBorder(borderRadius:_panelRadius,side:BorderSide(color:primary?_accentInk:_hairline)),
      child:ListTile(leading:Container(width:34,height:34,decoration:BoxDecoration(
        color:primary?_accentInk:_interactive,borderRadius:BorderRadius.circular(11)),
        child:_StudioIcon(glyph,color:primary?_onAccent:_accentInk,size:22)),
        title:Text(tr(label),style:Theme.of(ctx).textTheme.titleSmall),
        subtitle:Text(tr(detail)),onTap:_noop))),
  ]);
  Widget editorBar()=>Row(children:[
    icon(Icons.home_outlined,tooltip:'Home'),icon(Icons.undo_outlined,tooltip:'Undo'),
    Expanded(child:TextButton(onPressed:_noop,style:TextButton.styleFrom(padding:EdgeInsets.zero),
      child:FittedBox(fit:BoxFit.scaleDown,child:Row(mainAxisSize:MainAxisSize.min,children:[
        const _StudioIcon(Icons.auto_awesome_outlined,size:18),const SizedBox(width:5),Text(tr('Auto')),
      ])))),
    icon(Icons.tune_rounded,tooltip:'Tools'),
    Flexible(child:TextButton(onPressed:_noop,style:TextButton.styleFrom(backgroundColor:_lilacWash,
      padding:const EdgeInsets.symmetric(horizontal:6),foregroundColor:_accentInk,shape:_desktop?null:const StadiumBorder()),
      child:FittedBox(fit:BoxFit.scaleDown,child:Text(tr('Done'))))),
  ]);
  Widget rail(String selected,{bool pro=false})=>Row(children:[
    for(final section in _sections)Expanded(child:Container(
      padding:const EdgeInsets.symmetric(vertical:6,horizontal:1),
      decoration:BoxDecoration(color:selected==section?_lilacWash:Colors.transparent,borderRadius:_panelRadius),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        _StudioIcon(categories[section],size:21,color:selected==section?_accentInk:_primaryText),
        const SizedBox(height:4),
        Text(tr(!pro&&section=='Looks'?'Profile':!pro&&section=='Dither'?'Dithering':section),
          textAlign:TextAlign.center,style:TextStyle(fontSize:11,height:1.1,fontWeight:FontWeight.w600,
            color:selected==section?_accentInk:_primaryText)),
      ]))),
  ]);
  Widget editor(BuildContext ctx,String section,List<Widget> controls,{String kind='art',bool pro=false})=>
    Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      editorBar(),artwork(ctx,kind:kind,height:96),const SizedBox(height:6),
      Padding(padding:const EdgeInsets.symmetric(horizontal:10),
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:controls)),
      const Divider(height:10),rail(section,pro:pro),
    ]);
  Widget frameControls(String selected,{bool smart=false})=>Row(children:[
    for(final label in ['Fit','Fill'])Flexible(child:ChoiceChip(
      padding:EdgeInsets.zero,labelPadding:const EdgeInsets.symmetric(horizontal:6),
      label:FittedBox(fit:BoxFit.scaleDown,child:Text(tr(label))),showCheckmark:false,
      selected:label==selected,onSelected:(_){})),
    for(final (glyph,label) in [(Icons.center_focus_strong,'Smart framing'),(Icons.rotate_right_outlined,'Rotate'),
      (Icons.grid_3x3,'Composition grid'),(Icons.flip_outlined,'Mirror')])
      Expanded(child:IconButton(tooltip:tr(label),padding:EdgeInsets.zero,
        style:IconButton.styleFrom(backgroundColor:smart&&label=='Smart framing'?_lilacWash:null),
        icon:_StudioIcon(glyph),onPressed:_noop)),
  ]);
  Widget options(BuildContext ctx,String active,List<Widget> items)=>Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[Expanded(child:Text(tr(active)+' · '+tr('Options'),
        style:Theme.of(ctx).textTheme.titleLarge)),icon(Icons.slideshow_outlined,tooltip:'Try options live')]),
      _optionGroupTabs(selected:active=='Profile'?'Looks':active=='Color table'?'Color':'Dither',
        animate:false,onSelected:(_){}),
      const Divider(height:12),...items,
      Row(children:[Expanded(child:button('Reset adjustments',primary:false)),const SizedBox(width:8),
        Expanded(child:button('Done'))]),
    ]);
  Widget slider(String label,double v,{double min=0,double max=100,String suffix='%'})=>Column(children:[
    Row(children:[Expanded(child:Text(tr(label))),
      TextButton(onPressed:_noop,style:TextButton.styleFrom(backgroundColor:_interactive,
        foregroundColor:_accentInk,shape:_desktop?null:const StadiumBorder()),
        child:_EditorValueLabel('${v.round()}$suffix',['${min.round()}$suffix','${max.round()}$suffix'])),
      icon(Icons.restart_alt_outlined,tooltip:'Reset'),icon(Icons.info_outline,tooltip:'Help'),
    ]),
    Slider(min:min,max:max,value:v,onChanged:(_){}),
  ]);
  // The direct Adjust control differs from the expanded options panel:
  // tap the number for exact entry, double-tap to reset, long-press the
  // heading for Help, and use the same graduated track and ±1 buttons.
  Widget brightnessControl(BuildContext ctx,int value){
    final label=tr('Brightness');
    return Column(key:const ValueKey('help-direct-brightness'),children:[
      Row(children:[
        Expanded(child:TextButton(
          style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:6),foregroundColor:_primaryText),
          onPressed:_noop,onLongPress:_noop,child:Row(children:[
            if(value!=0)const Padding(padding:EdgeInsets.only(right:6),child:_ChangeDot(active:false)),
            Flexible(child:Text(label,maxLines:2,overflow:TextOverflow.ellipsis,
              style:const TextStyle(fontSize:16,height:1.1))),
            _StudioIcon(Icons.expand_more,size:20,color:_accentInk),
          ]))),
        Tooltip(message:'$label · ${tr('Enter value')}',child:TextButton(onPressed:_noop,
          style:TextButton.styleFrom(foregroundColor:_accentInk,backgroundColor:highContrast?surface:_interactive,
            shape:_desktop?null:const StadiumBorder(),side:BorderSide(color:_hairline),
            padding:const EdgeInsets.symmetric(horizontal:14)),
          child:_EditorValueLabel('$value',['-60','60'],duration:Duration.zero,
            style:const TextStyle(fontSize:17,fontWeight:FontWeight.w700)))),
      ]),
      SizedBox(height:48,child:Row(children:[
        IconButton(tooltip:'$label −1',onPressed:_noop,icon:const _StudioIcon(Icons.remove)),
        Expanded(child:Stack(alignment:Alignment.center,children:[
          Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:_Graduations(
            (value+60)/120,.5,120,Directionality.of(ctx)==TextDirection.rtl,highContrast,_accentInk)))),
          SliderTheme(data:SliderTheme.of(ctx).copyWith(
            activeTrackColor:Colors.transparent,inactiveTrackColor:Colors.transparent,
            thumbShape:SliderComponentShape.noThumb,
            overlayShape:const RoundSliderOverlayShape(overlayRadius:24),
            thumbColor:_accentInk,overlayColor:_accentInk.withAlpha(36)),
            child:Slider(min:-60,max:60,value:value.toDouble(),onChanged:(_){})),
        ])),
        IconButton(tooltip:'$label +1',onPressed:_noop,icon:const _StudioIcon(Icons.add)),
      ])),
    ]);
  }
  Widget bottomSheet(BuildContext ctx,String label,List<Widget> items)=>Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Center(child:Container(width:32,height:4,margin:const EdgeInsets.symmetric(vertical:8),
        decoration:BoxDecoration(color:_hairline,borderRadius:BorderRadius.circular(8)))),
      if(label.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:title(ctx,label)),
      ...items,
    ]);
  Widget transferProgress(BuildContext ctx,{bool nfc=false,bool retry=false,bool complete=false,bool keep=false})=>
    screen(ctx,'Send photo',[
      artwork(ctx,height:88),
      if(nfc)...[
        Row(children:[photo(ctx,'tap',width:86,height:70),
          Expanded(child:Text(tr('Tap your frame'),style:Theme.of(ctx).textTheme.titleMedium))]),
        Text(tr('Waiting for NFC'),style:Theme.of(ctx).textTheme.bodySmall?.copyWith(color:_accentInk)),
      ]else if(retry)...[
        Text(tr('Check Bluetooth and NFC, then send again with a fresh tap.')),
      ]else if(complete)...[
        Row(children:[_StudioIcon(Icons.check_circle_outline,color:_transferSuccess,size:32),
          const SizedBox(width:8),Expanded(child:title(ctx,'Photo sent'))]),
        Text(tr('Your frame is refreshing.')),
        if(keep)Row(children:[
          for(final (label,glyph) in [('Add to Favorites',Icons.favorite_border),('Save as Profile',Icons.bookmark_add_outlined)])
            Expanded(child:Padding(padding:const EdgeInsets.all(3),child:OutlinedButton(
              style:_desktop?null:OutlinedButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:4,vertical:6),
                shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
              onPressed:_noop,child:Column(mainAxisSize:MainAxisSize.min,children:[
                _StudioIcon(glyph,size:18),Text(tr(label),textAlign:TextAlign.center)])))),
        ]),
      ]else...[
        Text(tr('Sending photo'),style:Theme.of(ctx).textTheme.titleMedium),
        Text('64%',style:Theme.of(ctx).textTheme.headlineSmall),
        OperationProgressBar(progress:const AlwaysStoppedAnimation<double>(.64),color:_accentInk,track:_hairline),
      ],
      const SizedBox(height:8),
      button(nfc||!complete&&!retry?'Stop transfer':retry?'Retry':'Done',
        glyph:nfc||!complete&&!retry?Icons.close_rounded:retry?Icons.refresh_rounded:Icons.check_rounded,
        primary:complete||retry),
    ]);
  // Crop two ranked alternatives from the real result-card layout. Scores
  // describe this illustrative scene only; no native proof is requested.
  Widget autoCards(BuildContext ctx,{required bool inspect,required bool refine,bool refresh=false,bool retry=false,bool desktopHelp=false})=>
    LayoutBuilder(builder:(context,box){
      final width=math.min(desktopHelp?160.0:136.0,(box.maxWidth-(desktopHelp?_WinSpace.panel:0))/2);
      final labels=refine?['Too dark 1','Starting point']:['Recommended','Natural'];
      final titles=labels.map(_recipeTitle).toList();
      final inks=refine?['bright','art']:['art','soft'];
      final scores=refresh?['—','—']:refine?['91.0/100','87.3/100']:['94.2/100','91.6/100'];
      final height=_autoCardTitleHeight(ctx,titles,width:width-18);
      return IntrinsicHeight(child:Row(mainAxisAlignment:MainAxisAlignment.center,
        crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          for(int i=0;i<2;i++)...[
          if(desktopHelp&&i>0)const SizedBox(width:_WinSpace.panel),
          _autoResultCard(ctx,
            materialKey:ValueKey('help-auto-card-$i'),selected:i==(inspect?1:0),
            title:titles[i],score:scores[i],titleHeight:height,duration:Duration.zero,width:width,
            artwork:retry&&i==1?Center(child:icon(Icons.broken_image_outlined,tooltip:'Retry preview')):
              Stack(fit:StackFit.expand,children:[
              photo(ctx,inks[i],height:82,width:61.5),
              Positioned(right:0,bottom:0,child:IconButton.filledTonal(
                tooltip:tr('Zoom preview'),onPressed:_noop,icon:const _StudioIcon(Icons.zoom_in_outlined))),
            ]),
            onPick:_noop,footer:[
              if(desktopHelp)Wrap(alignment:WrapAlignment.center,children:[
                icon(i==0?Icons.push_pin:Icons.push_pin_outlined,tooltip:i==0?'Unpin candidate':'Pin candidate'),
                icon(Icons.analytics_outlined,tooltip:'Score breakdown'),icon(Icons.compare_outlined,tooltip:'Compare'),
              ])else if(!refine)TextButton(onPressed:_noop,child:Text(tr(i==0?'Best score':'Error diffusion'),
                textAlign:TextAlign.center)),
              if(!refine&&i==0)Text(tr('Applied')),
            ]),
          ],
        ]));
    });
  Widget autoSuggestions(BuildContext ctx,{bool inspect=false,bool refine=false,bool refresh=false,bool retry=false})=>
    Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
      // The compact result screen has Close on the leading edge, and
      // secondary actions are in the trailing More menu, not the dock.
      Row(children:[
        icon(Icons.close_rounded,tooltip:'Close'),
        Expanded(child:Text(tr('Auto suggestions'),textAlign:TextAlign.center,
          maxLines:2,overflow:TextOverflow.ellipsis,
          style:Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700))),
        if(refine)icon(Icons.history,tooltip:'Previous suggestions'),
        icon(Icons.more_horiz_rounded,tooltip:'More options'),
      ]),
      Padding(padding:const EdgeInsets.fromLTRB(10,4,10,10),child:Column(
        crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
          if(refine)Align(alignment:AlignmentDirectional.centerEnd,
            child:Material(key:const ValueKey('help-auto-more-menu'),color:surface,elevation:3,
              borderRadius:_cardRadius,child:Column(mainAxisSize:MainAxisSize.min,
                crossAxisAlignment:CrossAxisAlignment.start,children:[
                  for(final label in ['Combine','Save as Profile'])
                    PopupMenuItem<String>(value:label,child:Text(tr(label))),
                ]))),
          // Refresh is a crop of the utility row and stale cards, not
          // another full editor preview above the actual action.
          if(!refresh&&!retry)artwork(ctx,kind:refine?'bright':inspect?'soft':'art',height:96),
          if(inspect)Wrap(alignment:WrapAlignment.center,crossAxisAlignment:WrapCrossAlignment.center,children:[
            PopupMenuButton<String>(initialValue:'Previous edit',itemBuilder:(_)=>[
              for(final label in ['Previous edit','Original','Recommended'])PopupMenuItem(value:label,child:Text(tr(label)))],
              child:Padding(padding:const EdgeInsets.all(8),child:Row(mainAxisSize:MainAxisSize.min,children:[
                Flexible(child:Text(tr('Previous edit'),textAlign:TextAlign.center)),
                const _StudioIcon(Icons.expand_more,size:16),
              ]))),
            Chip(label:Text(tr('Hold to compare'))),
            Row(mainAxisSize:MainAxisSize.min,children:[
              icon(Icons.center_focus_strong,tooltip:'Inspect changes'),icon(Icons.fit_screen,tooltip:'Reset zoom'),
            ])]),
          if(refresh)Row(children:[
            for(final label in ['Compare any two','Refresh scores'])
              Expanded(child:TextButton(onPressed:_noop,child:Text(tr(label),maxLines:1,
                overflow:TextOverflow.ellipsis))),
          ])else if(!refine)TextButton(onPressed:_noop,child:Text(tr('Compare any two'),textAlign:TextAlign.center)),
          autoCards(ctx,inspect:inspect,refine:refine,refresh:refresh,retry:retry),
          Row(children:[
            Expanded(child:Container(alignment:Alignment.center,
              decoration:BoxDecoration(color:_interactive,borderRadius:BorderRadius.circular(24)),
              constraints:const BoxConstraints(minHeight:48),
              padding:const EdgeInsets.symmetric(horizontal:6,vertical:8),
              child:Text(tr(_desktop?'Generate variations':'Refine')+' ▾',textAlign:TextAlign.center))),
            const SizedBox(width:10),Expanded(child:button('Apply')),
          ]),
        ]),
      ),
    ]);

  // Crop the desktop results grid and inspector into a readable walkthrough.
  // This uses the same cards and labels; all sample scores are illustrative.
  Widget desktopAutoReview(BuildContext ctx)=>screen(ctx,'Auto suggestions',[
    Wrap(spacing:_WinSpace.group,runSpacing:_gap,crossAxisAlignment:WrapCrossAlignment.center,children:[
      Text('${tr('Sort')}: '),
      DropdownButton<String>(value:'Quality',onChanged:(_){},items:[
        for(final mode in ['Quality','Saturation','Detail','Smoothness'])
          DropdownMenuItem(value:mode,child:Text(tr(mode))),
      ]),
      icon(Icons.chevron_left,tooltip:'Previous'),
      Text('1 / 2',style:Theme.of(ctx).textTheme.labelMedium),
      icon(Icons.chevron_right,tooltip:'Next'),
      icon(Icons.info_outline,tooltip:'Inspect scores'),
    ]),
    LayoutBuilder(builder:(context,box){
      final scores=Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr('Inspect scores'),style:Theme.of(ctx).textTheme.titleMedium),
        const SizedBox(height:4),
        Wrap(spacing:8,runSpacing:4,children:[
          Text('${tr('Colour accuracy')} 94/100'),Text('${tr('Neutral accuracy')} 90/100'),
          Text('${tr('Brightness')} 0 → 8'),
        ]),
      ]);
      final cards=autoCards(ctx,inspect:false,refine:false,desktopHelp:true);
      // Wide Auto places the details beside the grid; a readable narrow
      // illustration puts the score inspector above it, like the real UI.
      return box.maxWidth>=520&&MediaQuery.textScalerOf(ctx).scale(16)<=21?
        Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Expanded(child:cards),const SizedBox(width:12),SizedBox(width:180,child:scores),
        ]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          scores,const Divider(),cards,
        ]);
    }),
    TextButton(onPressed:_noop,child:Text(tr('Compare any two'))),
    button('Apply'),
  ],actions:[icon(Icons.more_horiz_rounded,tooltip:'More options')]);
  Widget desktopAutoCompare(BuildContext ctx)=>screen(ctx,'Compare',[
    Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      for(final (label,kind) in [('A','art'),('B','soft')])
        Expanded(child:Column(children:[Text(label),artwork(ctx,kind:kind,height:110)])),
    ]),
    Text(tr('Side by side'),textAlign:TextAlign.center),
    choices(['E Ink preview','Ink pixels'],'E Ink preview'),
    Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:8,children:[
      button('Swap',primary:false,glyph:Icons.swap_horiz),
      button('Score breakdown',primary:false),
      button('Use A',primary:false),button('Use B',primary:false),
    ]),
  ],actions:[icon(Icons.zoom_out_map,tooltip:'Reset zoom')]);

  Widget settings(BuildContext ctx,String page,String group,List<Widget> rows,{String? description})=>
    screen(ctx,page,[_SettingsGroup(group,rows,description:description)]);
  // Windows keeps software updates in Settings. Crop the selected navigation
  // category and actual status/action rows rather than suggesting a new page.
  Widget windowsUpdateSettings(BuildContext ctx,List<Widget> groups)=>LayoutBuilder(
    builder:(context,box){
      if(box.maxWidth<450)return screen(ctx,'Software updates',groups);
      return screen(ctx,'Settings',[
        Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          SizedBox(width:152,child:Material(color:Theme.of(ctx).colorScheme.surfaceContainerLow,
            child:Padding(padding:const EdgeInsets.all(4),child:Column(children:[
              for(final (label,glyph) in [('Appearance',Icons.palette_outlined),
                ('Editor & rendering',Icons.tune),('Software updates',Icons.system_update_outlined),('Help',Icons.help_outline)])
                ListTile(shape:_desktopControlShape,contentPadding:_WinSpace.rail,
                  horizontalTitleGap:_gap,minLeadingWidth:_WinSpace.icon,
                  leading:_StudioIcon(glyph,size:18),
                  title:Text(tr(label),maxLines:2,overflow:TextOverflow.ellipsis),
                  selected:label=='Software updates',selectedTileColor:_lilacWash,onTap:_noop),
            ])))),
          const SizedBox(width:_inset),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:groups)),
        ]),
      ],actions:[icon(Icons.close,tooltip:'Close')]);
    });
  Widget windowsUpdateStatus(String status,{bool waiting=false})=>Builder(builder:(ctx)=>_SettingsGroup('Status',[
    ListTile(leading:const _StudioIcon(Icons.info_outline),title:Text(tr('Installed version'))),
    ListTile(leading:const _StudioIcon(Icons.refresh),title:Text(tr('Check for updates')),
      subtitle:Text(tr(status),style:Theme.of(ctx).textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w600)),
      enabled:!waiting,onTap:waiting?null:_noop),
  ]));
  Widget windowsUpdateOpen()=>ListTile(leading:const _StudioIcon(Icons.open_in_new),
    title:Text(tr('Open official stable release')),onTap:_noop);
  Widget windowsUpdateToggle()=>SwitchListTile(secondary:const _StudioIcon(Icons.sync),
    title:Text(tr('Automatic updates')),value:true,onChanged:(_){});

  // Catalogue rows use its actual searchable list presentation.
  Widget paletteRows(BuildContext ctx,List<String> names,String active,{String? history})=>screen(ctx,
    active=='Color table'?'Color calibration':active,[
      search('Search options'),choices(['All','Favourites','Recent'],'All'),
      for(int i=0;i<names.length;i++)ListTile(
        contentPadding:const EdgeInsets.symmetric(horizontal:4),
        leading:SizedBox(width:34,height:44,child:CustomPaint(
          painter:_HelpArt(['art','bright','soft'][i%3],Theme.of(ctx).colorScheme))),
        title:Text(tr(names[i])),selected:i==0,selectedTileColor:_lilacWash,
        trailing:icon(Icons.favorite_border,tooltip:'Favourites'),onTap:_noop),
      if(history!=null)ListTile(leading:const _StudioIcon(Icons.history),
        title:Text(tr('History')),subtitle:Text(tr(history))),
    ],actions:[icon(Icons.close,tooltip:'Close')]);
  Widget compare(BuildContext ctx,String kind,bool horizontal)=>screen(ctx,'Compare',[
    photo(ctx,kind,height:154,width:116,originalPainter:true),
    Row(children:[Expanded(child:button('Use A',primary:false)),const SizedBox(width:6),Expanded(child:button('Use B',primary:false))])
  ],actions:[icon(horizontal?Icons.vertical_split:Icons.horizontal_split,tooltip:horizontal?'A | B':'A ↕ B'),
    icon(Icons.zoom_out_map,tooltip:'Reset zoom')]);

  // The file-only edition follows the same Ready and Review screens as
  // Android with a PNG badge and save action, but no frame transfer icons.
  Widget windowsSavePreview(BuildContext ctx,{required bool ready,String artKind='art'}){
    final stage=_GalleryTransferStage(hardware:'skipper',animateSpotlight:false,snugDock:true,
      caption:ready?'Final frame preview':'Final image preview',
      artwork:CustomPaint(key:artKind=='collage-output'?const ValueKey('help-collage-finished-art'):null,
        painter:_HelpArt(artKind,Theme.of(ctx).colorScheme),child:const SizedBox.expand()),
      content:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        Text(tr('Skipper Balanced'),style:Theme.of(ctx).textTheme.titleMedium),
        Text('${tr('Skipper Balanced')} · ${tr('Six-pigment coverage')}',style:Theme.of(ctx).textTheme.bodySmall),
        if(ready)...[
          const SizedBox(height:6),
          Row(children:[
            for(final (label,glyph) in [('Replace',Icons.image_outlined),('Edit',Icons.tune_outlined),('Settings',Icons.settings_outlined)])
              Expanded(child:TextButton(onPressed:_noop,
                style:TextButton.styleFrom(backgroundColor:_interactive,
                  shape:const RoundedRectangleBorder(borderRadius:_cardRadius),
                  padding:const EdgeInsets.symmetric(horizontal:2,vertical:5)),
                child:Column(mainAxisSize:MainAxisSize.min,children:[
                  _StudioIcon(glyph,size:19,color:_accentInk),const SizedBox(height:3),
                  Text(tr(label),textAlign:TextAlign.center,style:Theme.of(ctx).textTheme.labelMedium?.copyWith(fontSize:12)),
                ]))),
          ]),
        ],
      ]),
      action:FilledButton.icon(onPressed:_noop,icon:const _StudioIcon(Icons.save_alt_rounded),
        style:_desktop?_desktopSaveStyle():FilledButton.styleFrom(minimumSize:const Size(0,56),shape:const StadiumBorder()),
        label:Text(tr('Save to file'),textAlign:TextAlign.center)));
    return screen(ctx,'Save photo',[
      SizedBox(height:artKind=='collage-output'?310:178,child:stage.frame(ctx)),
      const SizedBox(height:10),
      stage.dockPanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        stage.content,const SizedBox(height:8),stage.action,
      ])),
    ],actions:[icon(Icons.more_vert)],back:!ready);
  }

  Widget content(BuildContext ctx){
    switch((guide,index)){
      case ('windows-save',0):
        return screen(ctx,'OpenReflection',[homeCreate(ctx)],actions:[icon(Icons.language_rounded,tooltip:'Language')],back:false);
      case ('windows-save',1):
        return editor(ctx,'Looks',[tile('Skipper Balanced',Icons.auto_awesome_outlined,trailing:const _StudioIcon(Icons.expand_more))]);
      case ('windows-save',2):
        return windowsSavePreview(ctx,ready:true);
      case ('windows-save',3):
        return windowsSavePreview(ctx,ready:false);
      case ('windows-storage',0):
        return screen(ctx,'Photo library',[
          _SettingsGroup('Workspace',[tile('Back up workspace',Icons.archive_outlined)]),
          _SettingsGroup('Storage',[tile('Desktop storage locations',Icons.storage)]),
        ]);
      case ('windows-storage',1):
        return screen(ctx,'Desktop storage locations',[
          Text(tr('Workspace location')),const SelectableText(r'C:\OpenReflection-data'),
          const SizedBox(height:8),Text(tr('Cache location')),const SelectableText(r'C:\OpenReflection-cache'),
          const Divider(),
          tile('Copy workspace to another folder',Icons.folder_copy_outlined),
          tile('Choose cache folder',Icons.folder_open_outlined),
          tile('Enable portable mode',Icons.computer_outlined),
        ]);
      case ('windows-storage',2):
        return screen(ctx,'Desktop storage locations',[
          Text(tr('Apply storage change on restart?')),
          button('Apply on restart'),
          const Divider(),
          Text(tr('Pending restart')),const SelectableText(r'D:\OpenReflection-data'),
          button('Cancel pending change',primary:false),
          Text(tr('Storage change paused until interrupted writes are reviewed.'),
            style:Theme.of(ctx).textTheme.bodySmall),
        ]);
      case ('windows-backup',0):
        return Padding(padding:const EdgeInsets.all(8),child:screen(ctx,'Back up workspace',[
          Text(tr('This unencrypted ZIP contains private images, projects and settings. Store it securely.')),
          for(final group in _workspaceArchiveLabels.keys)
            CheckboxListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4),dense:true,
              title:Text(tr(_workspaceArchiveLabels[group]!)),value:true,onChanged:(_){}),
          Wrap(alignment:WrapAlignment.end,spacing:8,runSpacing:4,children:[action('Cancel'),button('Continue')]),
        ],back:false));
      case ('windows-backup',1):
        return Padding(padding:const EdgeInsets.all(8),child:screen(ctx,'Restore workspace',[
          Text(tr('Only open your own backups. Existing files or conflicting settings stop the restore.')),
          for(final group in _workspaceArchiveLabels.keys)
            CheckboxListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4),dense:true,
              title:Text(tr(_workspaceArchiveLabels[group]!)),value:const {'projects','favourites','sent','collages'}.contains(group),onChanged:(_){}),
          Wrap(alignment:WrapAlignment.end,spacing:8,runSpacing:4,children:[action('Cancel'),button('Continue')]),
        ],back:false));
      case ('windows-updates',0):
        return windowsUpdateSettings(ctx,[
          windowsUpdateStatus('No update check yet'),
          _SettingsGroup('Updates',[windowsUpdateToggle(),windowsUpdateOpen()]),
        ]);
      case ('windows-updates',1):
        return windowsUpdateSettings(ctx,[
          windowsUpdateStatus('Ready to install on exit',waiting:true),
          _SettingsGroup('Updates',[
            windowsUpdateToggle(),
            ListTile(leading:const _StudioIcon(Icons.install_desktop),
              title:Text(tr('Close all OpenReflection windows. Wait for Setup to finish before reopening.'))),
            windowsUpdateOpen(),
          ]),
        ]);
      case ('windows-updates',2):
        return windowsUpdateSettings(ctx,[
          windowsUpdateStatus('Update available'),
          _SettingsGroup('Updates',[windowsUpdateOpen()]),
          _SettingsGroup('Latest stable Windows release',[
            ListTile(leading:const _StudioIcon(Icons.install_desktop),title:Text(tr('Windows x64 installer'))),
            ListTile(leading:const _StudioIcon(Icons.archive_outlined),title:Text(tr('Portable ZIP'))),
          ]),
        ]);
      case ('windows-updates',3):
        return screen(ctx,'Desktop storage locations',[
          Text(tr('Workspace location')),const SelectableText(r'C:\OpenReflection-old\OpenReflection-data'),
          const SizedBox(height:8),Text(tr('Cache location')),
          const SelectableText(r'C:\OpenReflection-old\OpenReflection-data\cache'),
          const SizedBox(height:8),
          Row(children:[const _StudioIcon(Icons.folder_outlined),const SizedBox(width:8),
            Expanded(child:Text(tr('Portable mode active')))]),
          button('Close',primary:false),
        ]);
      case ('windows-updates',4):
        return windowsUpdateSettings(ctx,[
          _SettingsGroup('Read-only GitHub access',[
            ListTile(leading:const _StudioIcon(Icons.lock_outline),
              title:Text(tr('Replace GitHub token')),
              subtitle:Text(tr('Saved in Windows Credential Manager. Browser downloads still require GitHub sign-in.'))),
            ListTile(leading:const _StudioIcon(Icons.link_off),
              title:Text(tr('Remove GitHub access'))),
          ]),
        ]);
      // The QR icon is illustrative, never a pairing secret.
      case ('phone-tap',0):
        return screen(ctx,'Send to Skipper',[
          Center(child:_StudioIcon(Icons.devices,size:44,color:_accentInk)),
          const SizedBox(height:8),
          Text(tr('Pair your phone'),textAlign:TextAlign.center),
          // Show the expanded connection field, without generating a real QR or selecting a network.
          Text(tr('Transfer options'),style:Theme.of(ctx).textTheme.titleSmall),
          DropdownButtonFormField<String>(key:const ValueKey('help-phone-address'),
            value:'192.168.1.10',isExpanded:true,decoration:InputDecoration(labelText:tr('PC address')),
            items:const [DropdownMenuItem(value:'192.168.1.10',child:Text('192.168.1.10',textDirection:TextDirection.ltr))],
            onChanged:(_){}),
          phoneActions(secondary:'Close',primary:'Pair and wait for tap'),
          const Divider(),
          Text(tr('Scan with Android'),textAlign:TextAlign.center),
          const Center(child:_StudioIcon(Icons.qr_code_2,size:80)),
          const Text('192.168.1.10',textAlign:TextAlign.center),
          action('Enter manually'),
        ]);
      case ('phone-tap',1):
        return screen(ctx,'Windows NFC remote',[
          const Center(child:_StudioIcon(Icons.qr_code_scanner,size:44)),
          Text(tr('Pair with Windows'),textAlign:TextAlign.center),
          button('Scan QR code'),
          action('Enter manually'),
          const Divider(),
          Text(tr('Check your PC'),textAlign:TextAlign.center),
          const Text('192.168.1.10',textAlign:TextAlign.center),
          button('Start NFC'),
          const SizedBox(height:8),
          photo(ctx,'tap',height:90,width:140),
          Text(tr('Tap sent to Windows'),textAlign:TextAlign.center),
        ]);
      case ('phone-tap',2):
        return screen(ctx,'Send to Skipper',[
          Center(child:_StudioIcon(Icons.bluetooth,size:34,color:_accentInk)),
          Text(tr('Sending photo'),textAlign:TextAlign.center),
          phoneTransferStages(ctx,'Send to frame'),
          const SizedBox(height:8),const Text('54%',textAlign:TextAlign.center),
          Text(trFormat('{bytes} bytes written · {rate} KiB/s · ~{seconds} s left',
            {'bytes':2048,'rate':'1.0','seconds':2}),textAlign:TextAlign.center),
          const SizedBox(height:8),const LinearProgressIndicator(value:.54),
          const SizedBox(height:8),
          phoneActions(secondary:'Stop and close'),
        ]);
      case ('phone-tap',3):
        return screen(ctx,'Send to Skipper',[
          const Center(child:_StudioIcon(Icons.check_circle_outline,size:32)),
          Text(tr('Photo accepted'),textAlign:TextAlign.center),
          phoneTransferStages(ctx,'Accepted'),
          const SizedBox(height:8),
          Row(mainAxisAlignment:MainAxisAlignment.center,children:[
            const _StudioIcon(Icons.computer,size:38),
            const Padding(padding:EdgeInsets.symmetric(horizontal:8),child:_StudioIcon(Icons.bluetooth,size:22)),
            artwork(ctx,height:70),
          ]),
          const SizedBox(height:8),
          phoneActions(secondary:'Send again',primary:'Done'),
        ]);
      case ('phone-tap',4):
        return screen(ctx,'Windows NFC remote',[
          Center(child:_StudioIcon(Icons.nfc_outlined,size:36,color:_accentInk)),
          Text(tr('Ready to tap'),textAlign:TextAlign.center),
          toggle('Listen while locked',Icons.notifications_active_outlined,value:true,
            detail:'Get a notification from your paired PC. Unlock to tap Skipper. Uses battery and Wi-Fi.'),
          const SizedBox(height:8),
          DecoratedBox(decoration:BoxDecoration(color:_interactive,borderRadius:_cardRadius,
            border:Border.all(color:_hairline)),child:Padding(padding:const EdgeInsets.all(10),
              child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Row(children:[const _StudioIcon(Icons.notifications_outlined),const SizedBox(width:8),
                  Expanded(child:Text(tr('Tap Skipper'),style:Theme.of(ctx).textTheme.titleSmall))]),
                const SizedBox(height:4),
                Text(tr('Unlock and open the NFC remote to continue.')),
              ]))),
          const SizedBox(height:8),
          DecoratedBox(decoration:BoxDecoration(color:_interactive,borderRadius:_cardRadius,
            border:Border.all(color:_hairline)),child:Padding(padding:const EdgeInsets.all(10),
              child:Row(children:[
                const _StudioIcon(Icons.wifi_tethering),const SizedBox(width:8),
                Expanded(child:Text(tr('Listening for paired PC requests'))),
                TextButton(onPressed:_noop,child:Text(tr('Stop'))),
              ]))),
          const SizedBox(height:8),
          button('Start NFC'),
        ]);
      case ('phone-tap',5):
        return screen(ctx,'Send to Skipper',[
          Text(tr('Transfer options'),style:Theme.of(ctx).textTheme.titleSmall),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(tr('Use phone Bluetooth')),
            subtitle:Text(tr('Send the photo over Wi-Fi. Keep the Android remote open near Skipper.')),
            value:true,onChanged:(_){}),
          const SizedBox(height:8),
          Row(mainAxisAlignment:MainAxisAlignment.center,children:[
            const _StudioIcon(Icons.computer,size:28),
            const Padding(padding:EdgeInsets.symmetric(horizontal:4),child:_StudioIcon(Icons.wifi,size:18)),
            const _StudioIcon(Icons.phone_android,size:28),
            const Padding(padding:EdgeInsets.symmetric(horizontal:4),child:_StudioIcon(Icons.bluetooth,size:18)),
            artwork(ctx,height:60),
          ]),
          Text(tr('Keep the Android remote open near Skipper and stay connected to Wi-Fi.'),textAlign:TextAlign.center),
          phoneActions(secondary:'Close',primary:'Wait for tap'),
        ]);
      case ('library-sync',0):
        return screen(ctx,'Library sync',[
          Center(child:_StudioIcon(Icons.link,size:32,color:_accentInk)),
          Text(tr('Paired device'),textAlign:TextAlign.center),
          Text(tr('Start Sync on this PC, then start Sync on Android.')),
          const SizedBox(height:8),
          DropdownButtonFormField<String>(key:const ValueKey('help-sync-address'),
            value:'192.168.1.10',isExpanded:true,decoration:InputDecoration(labelText:tr('PC address')),
            items:const [DropdownMenuItem(value:'192.168.1.10',child:Text('192.168.1.10',textDirection:TextDirection.ltr))],
            onChanged:(_){}),
          phoneActions(secondary:'Close',primary:'Sync now'),
          const Divider(),
          const Center(child:_StudioIcon(Icons.smartphone,size:32)),
          Text(tr('Start Sync on Windows first. Both devices must be on the same private Wi-Fi.')),
        ]);
      case ('library-sync',1):
        return screen(ctx,'Photo library',[
          Center(child:_StudioIcon(Icons.devices,size:38,color:_accentInk)),
          toggle('Automatic Library sync',Icons.refresh,value:true,
            detail:'Enable on both paired devices. Android syncs periodically over Wi-Fi while OpenReflection is running on Windows.'),
          const Divider(),
          Row(children:[const _StudioIcon(Icons.link),const SizedBox(width:8),
            Expanded(child:Text(tr('Paired device')))]),
        ]);
      case ('library-sync',2):
        return screen(ctx,'Library sync',[
          Row(children:[const _StudioIcon(Icons.check_circle_outline),const SizedBox(width:8),
            Expanded(child:Text(tr('Sync complete'),style:Theme.of(ctx).textTheme.titleMedium))]),
          Text(trFormat('{imported} imported · {sent} sent · {skipped} skipped · {conflicts} conflicts',
            {'imported':2,'sent':1,'skipped':0,'conflicts':1})),
          const Divider(),
          Text(tr('History'),style:Theme.of(ctx).textTheme.titleSmall),
          Row(children:[Expanded(child:Text(tr('Conflict copy'))),
            icon(Icons.open_in_new,tooltip:'Review copy')]),
          Row(mainAxisAlignment:MainAxisAlignment.center,children:[
            Expanded(child:artwork(ctx,height:64)),
            const Padding(padding:EdgeInsets.symmetric(horizontal:6),child:_StudioIcon(Icons.compare_outlined)),
            Expanded(child:artwork(ctx,kind:'bright',height:64)),
          ]),
          phoneActions(secondary:'Close'),
        ]);
      case ('library-sync',3):
        return screen(ctx,'Library sync',[
          Text(tr('History'),style:Theme.of(ctx).textTheme.titleSmall),
          Row(children:[const _StudioIcon(Icons.remove_circle_outline),const SizedBox(width:8),
            Expanded(child:Text(tr('Kept deleted locally')))]),
          const Divider(),
          Text(tr('Allow reimport?'),style:Theme.of(ctx).textTheme.titleMedium),
          Text(tr('The next sync may restore this record from the paired device.')),
          phoneActions(secondary:'Cancel',primary:'Allow reimport'),
        ]);
      case ('first',0):
      case ('home',0):
        return screen(ctx,'OpenReflection',[homeCreate(ctx)],actions:[icon(Icons.language_rounded,tooltip:'Language')],back:false);
      case ('first',2):
        return editor(ctx,'Looks',[tile('Skipper Balanced',Icons.auto_awesome_outlined,trailing:const _StudioIcon(Icons.expand_more))]);
      case ('first',3):
        return screen(ctx,'Send photo',[artwork(ctx),button(_sendToFrame('skipper'),glyph:Icons.nfc_outlined)]);
      case ('home',1):
      case ('projects',0):
        return screen(ctx,'OpenReflection',[shelf(ctx,0)],back:false);
      case ('home',2):
        // Desktop users find their completed file saves on Exported.
        return screen(ctx,'OpenReflection',[shelf(ctx,_desktop?2:1)],back:false);
      case ('frame',0):
      case ('frame',1):
      case ('frame',2):
        return editor(ctx,'Frame',[frameControls(index==0?'Fit':'Fill',smart:index==2)],
          kind:index==0?'fit':'fill');
      case ('transfer',0):
      case ('troubleshoot',0):
        return transferProgress(ctx,nfc:true);
      case ('transfer',1):
        return transferProgress(ctx);
      case ('transfer',2):
        return transferProgress(ctx,complete:true);
      case ('transfer',3):
        return screen(ctx,'Send photo',[artwork(ctx),button('Share image',glyph:Icons.share_outlined)],
          actions:[icon(Icons.share_outlined,tooltip:'Share image')]);
      case ('transfer',4):
        return transferProgress(ctx,complete:true,keep:true);
      case ('auto',0):
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          editorBar(),artwork(ctx,height:100),Padding(padding:const EdgeInsets.all(12),child:Column(children:[
            Row(children:[const _StudioIcon(Icons.auto_awesome_outlined,size:19),const SizedBox(width:8),
              Expanded(child:Text(tr('Comparing profiles'))),const Text('48%'),icon(Icons.close_outlined,tooltip:'Cancel Auto')]),
            OperationProgressBar(progress:const AlwaysStoppedAnimation<double>(.48),color:_accentInk,track:_hairline),
          ]))]);
      case ('auto',1):
        return _desktop?desktopAutoReview(ctx):autoSuggestions(ctx);
      case ('auto',2):
        return bottomSheet(ctx,'Auto preferences',[
          SwitchListTile(contentPadding:EdgeInsets.zero,value:true,
            title:Text(tr('Review before applying')),subtitle:Text(tr('Keep the current edit until you tap Apply.')),onChanged:(_){}),
          SwitchListTile(contentPadding:EdgeInsets.zero,value:true,
            title:Text(tr('Learn from my choices')),subtitle:Text(tr('Use my Auto selections on this device to adjust scores by up to 3 points.')),onChanged:(_){}),
          action('Reset learned preferences'),button('Save preferences'),
        ]);
      case ('auto',3):
        return _desktop?desktopAutoCompare(ctx):autoSuggestions(ctx,inspect:true);
      case ('auto',4):
        return autoSuggestions(ctx,refine:true);
      case ('auto',5):
        if(panel.art=='auto-refresh')return autoSuggestions(ctx,refresh:true);
        return screen(ctx,'Library',[libraryTabs(2),thumbnails(ctx),
          bottomSheet(ctx,'',[tile('Send',Icons.send_outlined),
            tile('Rate frame result',Icons.rate_review_outlined,selected:true),
            tile('Edit',Icons.edit_outlined)]),
        ]);
      case ('auto',6):
        return autoSuggestions(ctx,retry:true);
      case ('auto',7):
        // Windows-only example: the pinned action sits outside the
        // scrolling inspector; narrow or enlarged layouts keep header access.
        return LayoutBuilder(builder:(context,box){
          final docked=box.maxWidth>=420&&MediaQuery.textScalerOf(context).scale(16)<=20.8;
          final run=button('Auto',glyph:Icons.auto_awesome_outlined);
          final preferences=icon(Icons.settings_outlined,tooltip:'Auto preferences');
          return screen(ctx,'Editor',[
            if(docked)Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Expanded(child:artwork(ctx,height:150)),const SizedBox(width:8),
              Expanded(child:Container(key:const ValueKey('help-windows-auto-inspector'),
                padding:const EdgeInsets.all(8),decoration:BoxDecoration(
                  border:Border.all(color:_hairline),borderRadius:_desktopPanelRadius),
                child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                  Row(children:[Expanded(child:run),preferences]),
                  Text('${tr('Balanced')} · ${tr('Fast')} · ${tr('Review')}',
                    style:Theme.of(ctx).textTheme.bodySmall,maxLines:2,overflow:TextOverflow.ellipsis),
                  const Divider(),tile('Profile',Icons.tune),tile('Adjust',Icons.tune_rounded),
                ]))),
            ])else...[
              Row(key:const ValueKey('help-windows-auto-header'),children:[Expanded(child:run),preferences]),
              artwork(ctx,height:100),
            ],
          ],back:false);
        });
      case ('profiles',0):
        return editor(ctx,'Looks',[tile('Skipper Balanced',Icons.auto_awesome_outlined,trailing:const _StudioIcon(Icons.expand_more))]);
      case ('profiles',1):
        return paletteRows(ctx,['Anime','Skipper Balanced'],'Profile',history:'Skipper Illustration');
      case ('profiles',2):
        return paletteRows(ctx,['Photos','Art','Skipper Vivid'],'Profile');
      case ('profiles',3):
        return screen(ctx,'Profile',[
          TextFormField(initialValue:tr('Skipper Balanced'),readOnly:true,
            decoration:InputDecoration(prefixIcon:const _StudioIcon(Icons.search_outlined),
              hintText:tr('Search options'),filled:true,fillColor:_primaryText.withAlpha(20),isDense:true,
              border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none))),
          choices(['All','Favourites','Recent'],'All'),
          const SizedBox(height:8),
          _CatalogueListCard(name:tr('Skipper Balanced'),note:optionDescription('Profile','Skipper Refined'),
            selected:true,recommended:false,preview:CustomPaint(painter:_HelpArt('soft',Theme.of(ctx).colorScheme)),
            onTap:_noop,onLongPress:_noop,trailing:[
              IconButton(onPressed:_noop,icon:_CatalogueFavouriteGlyph(starred:false,animate:false,color:_accentInk)),
            ]),
        ]);
      case ('colours',1):
        return paletteRows(ctx,['Skipper Legacy','My Calibration','Imported LUT'],'Color table');
      case ('dither',1):
      case ('dither',2):
        return options(ctx,'Dithering',[
          tile(index==1?'Adaptive Screen':'Hybrid Diffusion',Icons.grain_outlined,selected:true),
          photo(ctx,panel.art,height:58,width:210),
          if(index==2)slider('Strength',100),
        ]);
      case ('dither',3):
        return options(ctx,'Dithering',[
          tile('Scene-aware diffusion',Icons.grain_outlined),slider('Ideal softening',20),
          photo(ctx,'ideal-softening',height:92,width:94,originalPainter:true),
        ]);
      case ('adjust',0):
      case ('adjust',1):
      case ('adjust',2):
        return editor(ctx,'Adjust',[brightnessControl(ctx,index==0?-12:index==1?0:12)],
          kind:panel.art);
      case ('adjust',3):
        return SizedBox(height:244,child:AlertDialog(
          insetPadding:const EdgeInsets.all(8),scrollable:true,title:Text(tr('Brightness')),
          content:TextFormField(readOnly:true,initialValue:'12',
            keyboardType:const TextInputType.numberWithOptions(signed:true),
            decoration:InputDecoration(labelText:'-60 – 60',helperText:tr('Default')+' · 0')),
          actions:[action('Cancel'),button('Apply')]));
      case ('compare',0):
        return Column(children:[editorBar(),photo(ctx,'compare-original',height:144,width:116,originalPainter:true),
          Row(children:[Expanded(child:button('Hold for original',primary:false)),icon(Icons.compare_outlined)]),
          rail('Frame')]);
      case ('compare',1):
      case ('compare',2):
        return compare(ctx,panel.art,index==2);
      case ('compare',3):
        return ColoredBox(color:Colors.black,child:Stack(children:[
          Center(child:Padding(padding:const EdgeInsets.symmetric(vertical:24),child:artwork(ctx,height:196))),
          Padding(padding:const EdgeInsets.all(8),child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
            IconButton.filled(tooltip:tr('Close'),style:_galleryChromeStyle(),onPressed:_noop,icon:const _StudioIcon(Icons.close_outlined)),
            IconButton.filled(tooltip:tr('Reset zoom'),style:_galleryChromeStyle(),onPressed:_noop,icon:const _StudioIcon(Icons.fit_screen_outlined)),
          ])),
        ]));
      case ('compare',4):
        return screen(ctx,'History',[
          tile('Bookmark',Icons.bookmark_outline),tile('Restore',Icons.restart_alt_outlined),
          tile('Branch into new project',Icons.copy_outlined),
        ]);
      case ('pro',0):
      case ('pro',1):
        return Column(children:[editorBar(),bottomSheet(ctx,'Tools',[
          tile(_desktop?'Legacy profiles':index==0?'Pro Edit':'Quick Edit',Icons.tune_outlined),
          tile('History',Icons.history_outlined),
          tile('Auto preferences',Icons.auto_awesome_outlined),
        ]),rail('Looks',pro:index==1)]);
      case ('pro',2):
        return bottomSheet(ctx,'Tools',[tile('Lab',Icons.grid_view_outlined),
          tile('Simulation',Icons.light_mode_outlined),tile('Report',Icons.analytics_outlined)]);
      case ('patterns',0):
      case ('patterns',1):
      case ('patterns',2):
        return options(ctx,'Dithering',[
          tile(['Regional Diffusion','Adaptive Screen','Nearest Ink'][index],Icons.grain_outlined),
          photo(ctx,panel.art,width:210,height:74),
          if(index<2)slider('Strength',100),
        ]);
      case ('patterns',3):
        // Same fixture, scale and strength; only the native screen changes.
        final labelStyle=Theme.of(ctx).textTheme.titleSmall;
        Widget sample(String label,bool blossom,double labelHeight)=>Expanded(child:Column(children:[
          SizedBox(height:labelHeight,child:Center(child:Text(tr(label),textAlign:TextAlign.center,
            maxLines:2,overflow:TextOverflow.ellipsis,style:labelStyle))),
          const SizedBox(height:8),
          LayoutBuilder(builder:(_,box){
            final scale=(box.maxWidth/48).floor().clamp(1,2).toDouble();
            return Center(child:SizedBox(width:48*scale,height:112*scale,
              child:RepaintBoundary(key:ValueKey(blossom?'help-pattern-sakura':'help-pattern-star'),
                child:CustomPaint(painter:_HelpPatternSample(blossom),child:const SizedBox.expand()))));
          }),
        ]));
        return screen(ctx,'Dithering',[
          LayoutBuilder(builder:(_,box){
            // Both samples begin at the same height even when a longer
            // translated method name wraps to an extra line.
            double height(String label){
              final p=TextPainter(text:TextSpan(text:tr(label),style:labelStyle),
                textDirection:Directionality.of(ctx),textScaler:MediaQuery.textScalerOf(ctx),
                maxLines:2,ellipsis:'…')..layout(maxWidth:math.max(1,(box.maxWidth-8)/2));
              final result=p.height.ceilToDouble();p.dispose();return result;
            }
            final labelHeight=math.max(height('Star Screen'),height('Sakura Screen'));
            return Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              sample('Star Screen',false,labelHeight),const SizedBox(width:8),sample('Sakura Screen',true,labelHeight),
            ]);
          }),
          const SizedBox(height:10),
          Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:4,children:[
            Text('${tr("Pattern size")} · 16',style:Theme.of(ctx).textTheme.bodySmall),
            Text('${tr("Strength")} · 100%',style:Theme.of(ctx).textTheme.bodySmall),
          ]),
        ]);
      case ('local',0):
        return screen(ctx,'Mixer',[
          artwork(ctx,height:82),Text(tr('Tap the photo to select a colour'),textAlign:TextAlign.center,
            style:TextStyle(fontSize:13,color:_secondaryText)),
          _MixerSwatches(selected:0,onSelected:(_){}),
          _MixerBandControls(band:0,warn:false,onReset:_noop,onWarning:(_){}),
          _MixerAxis(axis:0,value:6,onChanged:(_){}),
          _MixerAxis(axis:1,value:12,onChanged:(_){}),
          _MixerAxis(axis:2,value:0,onChanged:(_){}),
        ],actions:[action('Apply')]);
      case ('local',1):
        return screen(ctx,'Selective',[
          Align(alignment:Alignment.center,child:SizedBox(width:100,height:133,child:ClipRect(child:CustomPaint(
            painter:_HelpArt('art',Theme.of(ctx).colorScheme),
            foregroundPainter:_MaskOverlay(const <String,num>{'@tool':0,'@radius':80,'@count':3,
              '@x0':390,'@y0':720,'@break0':1,'@x1':600,'@y1':610,'@x2':790,'@y2':715}),
          )))),
          _SelectiveStatus(tool:0,failed:false,onRetry:_noop),
          _SelectiveTools(tool:0,onSelected:(_){}),
          _SelectiveAdjustment(tool:0,property:'brightness',value:12,onProperty:(_){},onValue:(_){}),
        ],actions:[icon(Icons.layers_clear,tooltip:'Clear mask'),action('Apply')]);
      case ('lab',0):
        return screen(ctx,'Lab',[
          Align(alignment:Alignment.center,child:SizedBox(width:123,child:Column(children:[
            for(int i=0;i<2;i++)Row(children:[
              for(int j=0;j<2;j++)Expanded(child:AspectRatio(aspectRatio:.75,
                child:_LabPanelChrome(panel:i*2+j,selected:i==0&&j==0,
                  child:CustomPaint(painter:_HelpArt(
                    ['art','bright','soft','dark'][i*2+j],Theme.of(ctx).colorScheme))))),
            ]),
          ]))),
          Text(tr('Tap a panel to edit · Pinch or double-tap to inspect'),textAlign:TextAlign.center),
        ],actions:[icon(Icons.zoom_out_map,tooltip:'Reset zoom'),icon(Icons.grid_on,tooltip:'Test sheet')]);
      case ('lab',1):
        // Lab goes straight to the four-way Review result, not the
        // separate Settings six-way crop picker. Reuse the real frame
        // and dock widgets without invoking the transfer or native bridge.
        final stage=_GalleryTransferStage(
            hardware:'skipper',animateSpotlight:false,snugDock:true,
            caption:_desktop?'Final image preview':'Final frame preview',
            artwork:Directionality(textDirection:TextDirection.ltr,child:Column(
              children:[for(final row in ['ab','cd'])Expanded(child:Row(children:[
                for(final letter in row.split(''))Expanded(child:CustomPaint(
                  key:ValueKey('help-lab-sheet-crop-$letter'),
                  painter:_HelpArt('lab-crop-$letter',Theme.of(ctx).colorScheme),
                  child:const SizedBox.expand())),
              ]))])),
            content:Text(tr('Final render ready'),style:Theme.of(ctx).textTheme.titleMedium),
            action:FilledButton.icon(
              style:_desktop?_desktopSaveStyle():FilledButton.styleFrom(minimumSize:const Size(0,56),
                shape:const StadiumBorder(),padding:const EdgeInsets.symmetric(horizontal:16,vertical:12)),
              onPressed:_noop,icon:_StudioIcon(_desktop?Icons.save_alt_rounded:Icons.nfc_outlined),
              label:Text(_desktop?tr('Save to file'):_sendToFrame('skipper'),textAlign:TextAlign.center)),
        );
        // Preserve the real chrome in a compact crop of Review, without
        // reserving the empty space needed for later transfer phases.
        return Column(mainAxisSize:MainAxisSize.min,children:[
          header(ctx,'A · B / C · D',actions:[if(!_desktop)icon(Icons.share_outlined,tooltip:'Share image'),
            icon(Icons.more_vert)]),
          Padding(padding:const EdgeInsets.fromLTRB(16,4,16,12),child:Column(
            crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              SizedBox(height:310,child:stage.frame(ctx)),
              const SizedBox(height:12),
              stage.dockPanel(key:const ValueKey('gallery-transfer-dock'),child:Column(
                crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                  stage.content,const SizedBox(height:8),stage.action,
                ])),
            ])),
        ]);
      case ('lab',2):
        return screen(ctx,'Shadow inspection',[
          diagnosticPreview(ctx,shadow:true),
          _ShadowControls(cutoff:64,overlay:true,endpoints:false,animate:false,
            onCutoff:(_){},onOverlay:(_){},onEndpoints:(_){}),
          button('Done'),
        ]);
      case ('lab',3):
        return screen(ctx,'Rendering diagnostics',[
          ExpansionTile(title:Text(tr('Colour accuracy')),initiallyExpanded:true,children:[
            diagnosticPreview(ctx,shadow:false),
            Slider(value:.7,onChanged:(_){}),
            for(int i=0;i<4;i++)Row(children:[
              _StudioIcon(Icons.square,size:14,color:const [Color(0xff23855e),Color(0xffe9c43a),Color(0xffed832e),Color(0xffc42e46)][i]),
              const SizedBox(width:6),Expanded(child:Text(tr(['Close','Moderate','Large','Very large'][i]))),
            ]),
          ]),
        ]);
      case ('projects',1):
        return screen(ctx,'Library',[
          libraryTabs(0,allProjects:true),librarySearch(),
          choices(['Recent','Name','Size'],'Recent'),thumbnails(ctx),
        ],actions:[icon(Icons.checklist,tooltip:'Select projects'),icon(Icons.more_vert,tooltip:'Project options')]);
      case ('projects',2):
        return screen(ctx,'Recent projects',[
          thumbnails(ctx,favorite:true),
          tile('Rename',Icons.drive_file_rename_outline),tile('Set album',Icons.folder_outlined),
          tile('Favourite',Icons.favorite_border),tile('Select for deletion',Icons.delete_outline),
        ]);
      case ('projects',3):
        return screen(ctx,'Library',[libraryTabs(0,allProjects:true),librarySearch(),_libraryBrowseSummary(ctx,_projectCount(3),'Recent'),thumbnails(ctx,queue:true)],status:'Saving…',
          actions:[icon(Icons.checklist,tooltip:'Select projects'),icon(Icons.more_vert,tooltip:'Project options')]);
      case ('projects',4):
        return screen(ctx,trFormat('{count} selected',{'count':2}),[
          _libraryBrowseSummary(ctx,_projectCount(3),'Recent'),thumbnails(ctx,selection:true),
          _librarySelectionDock(duration:Duration.zero,showFavourite:true,showDelete:true,trash:false,
            favourite:_noop,delete:_noop,actions:_noop),
          const Divider(),tile('Compare',Icons.compare_outlined),
          tile('Export ZIP',Icons.archive_outlined),tile('Set album',Icons.folder_outlined)],
          actions:[icon(Icons.select_all,tooltip:'Select all')]);
      case ('projects',5):
        return screen(ctx,'Compare',[
          Row(children:[
            for(int i=0;i<2;i++)Expanded(child:Row(children:[
              SizedBox(width:48,child:Center(child:_libraryComparisonChoice(i,
                selected:i==0,compact:true,onSelected:(_){}))),
              Expanded(child:AspectRatio(aspectRatio:.75,
                child:CustomPaint(painter:_HelpArt(['art','soft'][i],Theme.of(ctx).colorScheme)))),
              const SizedBox(width:4),
            ])),
          ]),
          const SizedBox(height:12),
          const _LibraryDifferenceRow('Brightness',['0','15'],0,key:ValueKey('library-difference-Brightness')),
          Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:4,children:[
            TextButton(onPressed:_noop,child:Text(tr('Save as Profile'))),
            FilledButton(onPressed:_noop,child:Text('${tr('Send')} A')),
          ]),
        ],actions:[icon(Icons.compare,tooltip:'Compare'),icon(Icons.zoom_out_map)]);
      case ('library-groups',0):
        return screen(ctx,'Variations',[
          for(final (i,kind) in ['art','soft','bright'].indexed)
            Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[
              artwork(ctx,kind:kind,height:56),const SizedBox(width:10),
              Expanded(child:Text('${i+1}. ${tr('Photo')}',style:Theme.of(ctx).textTheme.titleSmall)),
              const _StudioIcon(Icons.chevron_right),
            ])),
        ],back:false,actions:[icon(Icons.close,tooltip:'Close')]);
      case ('library-groups',1):
        return screen(ctx,trFormat('{count} selected',{'count':2}),[
          thumbnails(ctx,selection:true),
          _librarySelectionDock(duration:Duration.zero,showFavourite:true,showDelete:true,trash:false,
            favourite:_noop,delete:_noop,actions:_noop),
          const Divider(),tile('Stack images',Icons.layers_outlined,selected:true),
        ],actions:[icon(Icons.select_all,tooltip:'Select all')]);
      case ('library-groups',2):
        return screen(ctx,'Library',[
          libraryTabs(0,allProjects:true),librarySearch(),
          Row(children:[for(int i=0;i<2;i++)Expanded(child:Padding(padding:const EdgeInsets.all(3),
            child:Stack(children:[SizedBox(height:76,width:double.infinity,
              child:ClipRRect(borderRadius:_cardRadius,child:CustomPaint(
                painter:_HelpArt(['art','bright'][i],Theme.of(ctx).colorScheme)))),
              PositionedDirectional(start:4,bottom:4,child:Chip(label:Text('${i+1}/2'),
                avatar:const _StudioIcon(Icons.expand_less,size:18))),
            ])))]),
          tile('Remove from stack',Icons.remove_circle_outline),tile('Unstack',Icons.layers_clear_outlined),
        ],actions:[icon(Icons.more_vert,tooltip:'Project options')]);
      case ('projects',6):
        return screen(ctx,'Recently deleted',[
          ListTile(contentPadding:EdgeInsets.zero,leading:icon(Icons.photo_library_outlined,tooltip:'Library'),
            title:Text(tr('You can restore these items for seven days.'))),
          Row(children:[
            for(final (kind,name) in [('project',tr('Seascape')),('sent',tr('Photo')+' 2')])
              Expanded(child:Padding(padding:const EdgeInsets.all(3),child:Material(color:surface,
                borderRadius:BorderRadius.circular(12),clipBehavior:Clip.antiAlias,
                child:AspectRatio(aspectRatio:.75,child:_libraryDeletedLabel(kind,name))))),
          ]),
          bottomSheet(ctx,'Seascape',[tile('Restore',Icons.restore,selected:true),tile('Delete',Icons.delete_outline)]),
        ],actions:[action('Empty trash')]);
      case ('saved',0):
        return screen(ctx,'OpenReflection',[shelf(ctx,_desktop?1:0)]);
      case ('saved',1):
        return screen(ctx,'Send photo',[artwork(ctx),tile('Save to Favourites',Icons.favorite_border),
          tile('Export PNG',Icons.download_outlined)],actions:[icon(Icons.more_vert)]);
      case ('saved',2):
        if(_desktop)return screen(ctx,'Library',[
          libraryTabs(2,allProjects:true),librarySearch(),
          _libraryBrowseSummary(ctx,'3 ${tr('photos')}','Recent'),thumbnails(ctx),
        ],actions:[icon(Icons.checklist,tooltip:'Select projects'),icon(Icons.more_vert,tooltip:'Project options')]);
        return screen(ctx,'Seascape',[artwork(ctx,height:132),
          _libraryProofActions(editable:true,edit:_noop,send:_noop)],
          actions:[_libraryProofReset(_noop)]);
      case ('saved',3):
        return screen(ctx,'Send photo',[artwork(ctx,height:82),
          Align(alignment:AlignmentDirectional.centerEnd,child:Material(color:surface,
            elevation:3,borderRadius:_cardRadius,child:Column(mainAxisSize:MainAxisSize.min,
              crossAxisAlignment:CrossAxisAlignment.start,children:[
                for(final label in ['Save to Favourites','Export PNG','Batch export'])
                  PopupMenuItem<String>(value:label,child:Text(tr(label))),
              ]))),
          if(!_desktop)...[
            const SizedBox(height:12),
            // The progress example appears after both Android document pickers.
            Material(key:const ValueKey('help-batch-progress'),color:Theme.of(ctx).colorScheme.surfaceContainerHigh,
              borderRadius:_cardRadius,child:Padding(padding:const EdgeInsets.all(12),
                child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                  Text(tr('Batch export'),style:Theme.of(ctx).textTheme.titleMedium),
                  const SizedBox(height:8),
                  Text('${tr("Could not open photo")} 2 / 3'),
                  const SizedBox(height:12),
                  const LinearProgressIndicator(value:1/3),
                  const SizedBox(height:8),
                  phoneActions(secondary:'Cancel',primary:'Retry'),
                ]))),
          ],],actions:[icon(Icons.more_vert)]);
      case ('saved',4):
        return screen(ctx,'Library',[
          libraryTabs(1,allProjects:true),
          Row(children:[
            Expanded(child:search('Search photos and albums')),
            icon(Icons.tune,tooltip:'Sort and filter'),
            icon(Icons.grid_view_outlined,tooltip:'Grid view'),
          ]),
          _libraryBrowseSummary(ctx,'3 ${tr('photos')}','Recent'),
          // Use the live perspective browser with offline sample artwork,
          // not a generic image of a carousel or a second Library state.
          SizedBox(height:268,child:_FavouriteGallery(
            ids:const ['help-first','help-centre','help-last'],focusedId:'help-centre',
            animate:true,onFocus:(_){},artwork:(i,_,active,__,___)=>Material(
              color:surface,borderRadius:BorderRadius.circular(12),clipBehavior:Clip.antiAlias,
              child:Stack(fit:StackFit.expand,children:[
                CustomPaint(painter:_HelpArt(['art','soft','bright'][i],Theme.of(ctx).colorScheme)),
                if(active)Positioned(right:0,top:0,child:IconButton(
                  tooltip:tr('Unfavourite'),onPressed:_noop,
                  icon:const _LibraryFavouriteMark(pending:false,starred:true,animate:false))),
              ]))),
          ),
        ],actions:[icon(Icons.checklist,tooltip:'Select projects'),icon(Icons.more_vert,tooltip:'Project options')]);
      case ('saved',5):
        return screen(ctx,'Library',[
          libraryTabs(1,allProjects:true),
          Row(children:[
            Expanded(child:search('Search photos and albums')),
            icon(Icons.tune,tooltip:'Sort and filter'),
            icon(Icons.grid_view_outlined,tooltip:'Grid view'),
          ]),
          _libraryBrowseSummary(ctx,'6 ${tr('photos')}','Recent'),
          SizedBox(height:340,child:_MuseumGallery(
            ids:const ['room-a','room-b','room-c','room-d','room-e','room-f'],
            focusedId:'room-a',animate:true,onFocus:(_){},onCoverFlow:_noop,
            actions:(_,enabled)=>[IconButton(tooltip:tr('Unfavourite'),onPressed:enabled?_noop:null,
              icon:const _LibraryFavouriteMark(pending:false,starred:true,animate:false))],
            artwork:(i,_,active,__)=>Material(color:surface,
              borderRadius:BorderRadius.circular(3),clipBehavior:Clip.antiAlias,
              child:Stack(fit:StackFit.expand,children:[
                CustomPaint(painter:_HelpArt(['art','soft','bright','dark','soft','art'][i],Theme.of(ctx).colorScheme)),
              ]))),
          ),
        ],actions:[icon(Icons.checklist,tooltip:'Select projects'),icon(Icons.more_vert,tooltip:'Project options')]);
      case ('saved',6):
        // The actual Museum detail route, with offline artwork only.
        return SizedBox(height:310,child:_LibraryPreview.museum(tr('Saved photo'),
          thumbnail:Center(child:AspectRatio(aspectRatio:.75,
            child:CustomPaint(painter:_HelpArt('dark',Theme.of(ctx).colorScheme)))),
          loadProof:null,options:(_)async=>null,conserveMotion:true));
      case ('looks',0):
        return options(ctx,'Profile',[tile('Saved looks',Icons.bookmarks_outlined)]);
      case ('looks',1):
        return SizedBox(height:268,child:_lookNameDialog(ctx,title:'Save current look',
          onChanged:(_){},onCancel:_noop,onSave:_noop,readOnly:true));
      case ('looks',2):
        // The saved catalogue can use its native list view. Show real
        // recipe cards with invented look names and offline sample art.
        return bottomSheet(ctx,'',[
          Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
            Expanded(child:title(ctx,'Looks')),icon(Icons.view_list_outlined,tooltip:'Thumbnail size'),
          ])),
          TextButton.icon(onPressed:_noop,icon:const _StudioIcon(Icons.add_circle_outline),label:Text(tr('Save current look'))),
          Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Text(tr('Tap to apply · Hold to enlarge'),
            style:Theme.of(ctx).textTheme.bodySmall)),
          for(final (label,art,selected) in [('Warm','soft',true),('Cool','bright',false)])
            Padding(padding:const EdgeInsets.fromLTRB(12,8,12,4),child:_CatalogueListCard(
              name:tr(label),note:'',selected:selected,recommended:false,trailing:const [],
              preview:CustomPaint(painter:_HelpArt(art,Theme.of(ctx).colorScheme)),
              onTap:_noop,onLongPress:_noop)),
        ]);
      case ('looks',3):
        return settings(ctx,'Saved looks','Presets',[tile('Import .orlook',Icons.file_open_outlined),
          tile('Export .orlook',Icons.ios_share)]);
      case ('collage',3):
        // Real Scatter arrangement and the contextual toolbar action.
        // No synthetic photo or gesture input crosses into the live draft.
        final sample=_Collage()..style=10..seed=2;
        return screen(ctx,'Collage',[
          Align(alignment:Alignment.center,child:SizedBox(width:132,height:176,
            child:CustomPaint(key:const ValueKey('help-collage-shuffle-board'),
              painter:_BoardPainter(sample),child:const SizedBox.expand()))),
          _collageToolDock(ctx,tab:0,onTab:(_){},tools:Center(
            child:_collageLayoutChoice(ctx,sample,10,selected:true,duration:Duration.zero))),
          button('Open in editor',glyph:Icons.arrow_forward),
        ],actions:[icon(Icons.shuffle,tooltip:'Shuffle'),
          icon(Icons.add_photo_alternate_outlined,tooltip:'Add photos')]);
      case ('collage',4):
        return windowsSavePreview(ctx,ready:false,artKind:'collage-output');
      case ('collage',0):
        return screen(ctx,'Collage',[photo(ctx,'collage',height:140,width:120),
          button('Choose 2–12 photos',glyph:Icons.collections_outlined),
          button('Library',glyph:Icons.photo_library_outlined,primary:false)]);
      case ('collage',1):
      case ('collage',2):
        final arranging=index==1;
        return screen(ctx,'Collage',[photo(ctx,arranging?'collage':'collage-photo',height:105,width:102),
          _collageToolDock(ctx,tab:arranging?0:1,onTab:(_){},
            tools:arranging?
              ListView.separated(scrollDirection:Axis.horizontal,
                padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),
                itemCount:3,separatorBuilder:(_,__)=>const SizedBox(width:5),
                itemBuilder:(_,i)=>_collageLayoutChoice(ctx,_Collage(),i,
                  selected:i==0,duration:Duration.zero)):
              _collageCropControls(position:2,count:4,zoom:1.6,
                previous:_noop,next:_noop,replace:_noop,remove:_noop,
                onZoom:(_){},reset:_noop)),
          button('Open in editor',glyph:Icons.arrow_forward)],
          actions:[icon(Icons.add_photo_alternate_outlined,tooltip:'Add photos')]);
      case ('collage-boards',0):
        return screen(ctx,'Save collage',[
          TextFormField(initialValue:tr('Collage'),readOnly:true,maxLength:80,
            decoration:InputDecoration(labelText:tr('Name'))),
          Wrap(alignment:WrapAlignment.end,spacing:8,children:[action('Cancel'),button('Save')]),
        ],back:false);
      case ('collage-boards',1):
        return screen(ctx,'Saved collages',[
          for(final n in [1,2])ListTile(contentPadding:EdgeInsets.zero,
            title:Text('${tr('Collage')} $n'),
            subtitle:_desktop?Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
              const Text('2026-12-28 18:30',textDirection:TextDirection.ltr),
              Wrap(spacing:_WinSpace.related,runSpacing:_WinSpace.micro,
                crossAxisAlignment:WrapCrossAlignment.center,children:[
                  OutlinedButton(onPressed:_noop,child:Text(tr('Open'))),
                  icon(Icons.delete_outline,tooltip:'Delete'),
                ]),
            ]):const Text('2026-12-28 18:30'),
            onTap:_noop,trailing:_desktop?null:icon(Icons.delete_outline,tooltip:'Delete')),
          action('Cancel'),
        ],back:false);
      case ('collage-boards',2):
        return screen(ctx,'Back up workspace',[
          Text(tr('This unencrypted ZIP contains private images, projects and settings. Store it securely.')),
          for(final group in _workspaceArchiveLabels.keys)
            CheckboxListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4),dense:true,
              title:Text(tr(_workspaceArchiveLabels[group]!)),value:group=='collages',onChanged:(_){}),
          Wrap(alignment:WrapAlignment.end,spacing:8,runSpacing:4,children:[action('Cancel'),button('Continue')]),
        ],back:false);
      case ('reading',0):
        return settings(ctx,'Reading','Books',[tile('Open book',Icons.menu_book_outlined,detail:'EPUB, CBZ or PDF'),
          tile('Continue reading',Icons.bookmark_border)]);
      case ('reading',1):
        return screen(ctx,'EPUB',[
          Stack(alignment:AlignmentDirectional.topStart,children:[
            SizedBox(width:104,child:photo(ctx,'page',height:132,width:104)),
            Align(alignment:AlignmentDirectional.topEnd,child:Material(
              key:const ValueKey('help-reader-menu'),color:surface,elevation:3,
              borderRadius:_cardRadius,child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:220),
                child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,
                  children:_readerMenuItems('EPUB',mono:true,manga:false))))),
          ]),
          _readerPageNavigation(position:3,count:40,previous:_noop,jump:_noop,next:_noop),
          button('Review page'),
        ],actions:[icon(Icons.more_vert)]);
      case ('reading',2):
        return screen(ctx,'EPUB',[photo(ctx,'page',height:132,width:104),
          _readerPageNavigation(position:3,count:40,previous:_noop,jump:_noop,next:_noop),
          button('Review page')],actions:[icon(Icons.more_vert)]);
      case ('table_styles',0):
        return paletteRows(ctx,['Warm Portrait','Skin Correction','Skipper Warm'],'Color table');
      case ('table_styles',1):
        return paletteRows(ctx,['Natural Vivid','Illustration Vivid','Soft Pastel'],'Color table');
      case ('table_styles',2):
        return paletteRows(ctx,['Night Lift','Neon Contrast','Adaptive Blend'],'Color table');
      case ('table_styles',3):
        return bottomSheet(ctx,'Derivative base',[
          Padding(padding:const EdgeInsets.all(8),
            child:Text(tr('Creative colour tables inherit the selected base LUT.'))),
          for(final choice in ['Automatic','Skipper','Ideal','Skipper Refined'])
            RadioListTile<String>(value:choice,groupValue:'Skipper Refined',
              contentPadding:EdgeInsets.zero,
              title:Text(choice=='Automatic'?tr(choice):catalogDisplayName('Color',choice)),
              subtitle:choice=='Automatic'?Text(trFormat('Based on {table}',{'table':catalogDisplayName('Color','Skipper')})):null,
              onChanged:(_){}),
        ]);
      case ('calibration',0):
        return paletteRows(ctx,['Skipper Legacy','My Calibration','Uncalibrated'],'Color table');
      case ('calibration',1):
        return settings(ctx,'Camera calibration','Guided calibration',[
          tile('Start calibration wizard',Icons.auto_awesome_outlined,detail:'Guided transfer, capture and saving.')]);
      case ('wizard',0):
        return screen(ctx,'Camera calibration',[
          const _CalibrationStageHeader(hardware:'skipper',position:2,count:4,
            label:'Transfer sheet 1',animate:false),
          Text(tr('Send the calibration chart to the frame.')),
          const SizedBox(height:8),
          _calibrationAction('Chart is already displayed',Icons.check,_noop),
          const SizedBox(height:8),
          _SettingsActions([_calibrationAction('Review calibration chart',Icons.grid_on,_noop,primary:true)]),
        ],actions:[icon(Icons.restart_alt,tooltip:'Restart calibration')]);
      case ('wizard',1):
        return screen(ctx,'Camera calibration',[
          const _CalibrationStageHeader(hardware:'skipper',position:3,count:4,
            label:'Capture sheet 1',animate:false),
          Text(tr('Wait until the frame has fully refreshed. Keep all four rings visible and avoid glare.')),
          const SizedBox(height:12),
          _calibrationAction('Choose chart photo',Icons.photo_library_outlined,_noop),
          _calibrationAction('Transfer chart again',Icons.nfc,_noop),
          const SizedBox(height:8),
          _SettingsActions([_calibrationAction('Photograph chart',Icons.photo_camera_outlined,_noop,primary:true)]),
        ],actions:[icon(Icons.restart_alt,tooltip:'Restart calibration')]);
      case ('wizard',2):
        return screen(ctx,'Check colours',[
          photo(ctx,'chart-measured',height:120,width:90,originalPainter:true),
          const SizedBox(height:8),
          Text(tr('All 60 patches measured'),textAlign:TextAlign.center),
          _calibrationSwatches(const [0xff303030,0xffe0dfd2,0xffd3b447,0xffa94845,0xff4a6582,0xff54704b]),
          _CalibrationQuality(Int32List.fromList([100,92,89,94]),Int32List.fromList(List.filled(60,90))),
          button('Apply calibration'),
        ]);
      case ('lut',0):
        return settings(ctx,'Camera calibration','Calibration status',[
          tile('My Calibration',Icons.check_circle_outline),tile('Use My Calibration on this photo',Icons.photo_outlined)]);
      case ('lut',1):
        return settings(ctx,'Camera calibration','Calibration profiles',[tile('Export active LUT (.bin)',Icons.file_download_outlined)]);
      case ('lut',2):
        return settings(ctx,'Colour tables','Imported LUT',[tile('Import .bin LUT',Icons.file_open_outlined,detail:'EI41 v1 · 64³')]);
      case ('settings',0):
        return bottomSheet(ctx,'Theme',[
          for(final mode in _desktop?const ['Light','Dark','OLED']:[..._appearances,'System'])ListTile(
            leading:Container(width:42,height:42,decoration:BoxDecoration(
              borderRadius:BorderRadius.circular(12),border:Border.all(color:_hairline),
              color:mode=='Light'?const Color(0xfff6f4fa):mode=='OLED'?Colors.black:const Color(0xff302c3b)),
              child:_StudioIcon(mode=='Light'?Icons.light_mode_outlined:mode=='Dark'?Icons.dark_mode_outlined:Icons.contrast,
                color:mode=='Light'?const Color(0xff63329e):accent)),
            title:Text(tr(mode)),selected:appearance.value==mode,
            subtitle:mode=='OLED'?Text(tr('Pure black backgrounds')):null,
            trailing:appearance.value==mode?_StudioIcon(Icons.check_rounded,color:_accentInk):null,onTap:_noop),
        ]);
      case ('settings',1):
        return settings(ctx,'Appearance','Display',[tile('Theme',Icons.palette_outlined,detail:appearance.value),
          if(_desktop)tile('Windows appearance',Icons.desktop_windows_outlined,detail:'${tr(_desktopVisual.style)} · ${tr(_desktopVisual.density)}'),
          if(!_desktop)...[
            toggle('Use wallpaper colours',Icons.color_lens_outlined,value:false),
            toggle('Disable editing haptics',Icons.vibration,value:false),
            toggle('Prefer Android Photo Picker',Icons.photo_library_outlined,value:false,
              detail:'Turn off to use Files. Older devices always use Files.'),
          ],
          toggle('High contrast',Icons.contrast,detail:'Increase contrast for text and controls.')]);
      case ('settings',2):
        return settings(ctx,'Editor & rendering','Rendering budget',
          _renderBudgetRows('Balanced',(_){}));
      case ('settings',3):
        return settings(ctx,'Editor & rendering','Animations',[
          SwitchListTile(title:Text(tr('Startup animation')),value:true,onChanged:(_){}),
          ..._animationModeRows('Adaptive',(_){}),
        ],description:_animationModeDescription);
      case ('settings',4):
        if(!_desktop)return settings(ctx,'Appearance','Control placement',[
          for(final choice in const {'default':'Default','left':'Left-handed controls','right':'Right-handed controls'}.entries)
            RadioListTile<String>(title:Text(tr(choice.value)),value:choice.key,groupValue:'default',onChanged:(_){}),
        ]);
        return settings(ctx,'Editor & rendering','Desktop CPU utilisation',[
          ListTile(leading:const _StudioIcon(Icons.memory),title:Text(tr('Effective render thread limit')),
            subtitle:Text(tr(_desktopCpuLabels[4]!))),
          for(final count in _desktopCpuChoices)RadioListTile<int>(
            title:Text(tr(_desktopCpuLabels[count]!)),value:count,groupValue:0,onChanged:(_){}),
        ]);
      case ('settings',5):
        return settings(ctx,'Editor & rendering','Image cache budget',[
          _DesktopCacheSelector(disk:true,value:32,onChanged:(_){}),
          _DesktopCacheSelector(disk:false,value:_desktopDefaultMemoryMiB,onChanged:(_){}),
        ]);
      case ('frameprefs',0):
        return settings(ctx,'Frame & transfer','Frame',[tile('Frame hardware',Icons.devices_outlined,
          detail:'Skipper')]);
      case ('frameprefs',1):
        return settings(ctx,'Frame & transfer','Transfer',[toggle('Confirm before sending',Icons.check_circle_outline,
          detail:'Review the image before sending it to the frame.')]);
      case ('frameprefs',2):
        return settings(ctx,'Frame & transfer','Transfer',[
          toggle('Fast Bluetooth transfer',Icons.bluetooth,value:true,detail:'Use the faster transfer mode when available.'),
          toggle('Adaptive pacing (experimental)',Icons.speed,value:false,
            detail:'Try fewer Bluetooth acknowledgements on stable links. Turn off if sending stalls.'),
        ]);
      case ('frameprefs',3):
        return settings(ctx,'Frame & transfer','Transfer',[
          tile('NFC tap vibration',Icons.vibration,detail:'Medium vibration'),
          for(final level in ['Off','Gentle vibration','Medium vibration','Strong vibration'])
            RadioListTile<String>(title:Text(tr(level)),value:level,groupValue:'Medium vibration',
              contentPadding:EdgeInsets.zero,onChanged:(_){}),
        ]);
      case ('updates',0):
        return screen(ctx,'Software updates',[button('Check for updates',glyph:Icons.system_update_outlined),
          toggle('Automatic update checks',Icons.update)]);
      case ('updates',1):
        return screen(ctx,'Software updates',[button('Download update',glyph:Icons.file_download_outlined),
          const LinearProgressIndicator(value:.6)]);
      case ('updates',2):
        return screen(ctx,'Software updates',[button('Install update',glyph:Icons.install_mobile_outlined)]);
      case ('updates',3):
        return screen(ctx,'Software updates',[tile('Set up private release access',Icons.lock_outline),
          tile('Remove GitHub access',Icons.link_off)]);
      case ('troubleshoot',1):
        return transferProgress(ctx,retry:true);
      case ('troubleshoot',2):
        return editor(ctx,'Looks',[tile('Skipper Balanced',Icons.auto_awesome_outlined),
          tile('Skipper Legacy',Icons.palette_outlined)]);
      default:
        return photo(ctx,panel.art);
    }
  }

  @override Widget build(BuildContext context){
    // Examples are deliberately noninteractive, even for keyboard and screen
    // readers; the real caption and detailed guide remain accessible. Clamp
    // only the illustration's scale so the actual UI crop remains recognizable.
    final scale=math.min(1.15,MediaQuery.textScalerOf(context).scale(16)/16);
    // Give the Windows Auto grid and comparison the extra presentation space
    // they have in the real workspace, while retaining the same Help material.
    final width=_desktop&&guide=='auto'?((index==1||index==7)?560.0:index==3?460.0:360.0):
      _desktop&&guide=='windows-updates'&&index!=3?560.0:360.0;
    return ExcludeSemantics(child:ExcludeFocus(excluding:true,child:IgnorePointer(child:
      ConstrainedBox(constraints:BoxConstraints(maxWidth:width),
        child:MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(scale)),
          child:Builder(builder:(ctx)=>RepaintBoundary(
            key:preservesPainter(panel.art)?ValueKey('help-ui-$guide-$index'):ValueKey('help-art-${panel.art}'),
            child:Material(
              key:ValueKey('help-example-$guide-$index'),color:Theme.of(ctx).scaffoldBackgroundColor,
              shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:BorderSide(color:_hairline)),
              clipBehavior:Clip.antiAlias,
              child:content(ctx),
            ),
          ))),
      ))));
  }
}

class _HelpDiagnosticSample extends CustomPainter {
  final bool shadow;
  const _HelpDiagnosticSample(this.shadow);
  @override void paint(Canvas c,Size size){
    final rect=Offset.zero&size;
    if(shadow){
      c.drawRect(rect,Paint()..color=const Color(0x7835c979));
      final p=Path()..moveTo(0,size.height*.66)..lineTo(size.width*.35,size.height*.46)
        ..lineTo(size.width*.63,size.height*.73)..lineTo(size.width,size.height*.55)
        ..lineTo(size.width,size.height)..lineTo(0,size.height)..close();
      c.drawPath(p,Paint()..color=const Color(0xb03286ff));
      c.drawPath(Path()..moveTo(0,size.height*.66)..lineTo(size.width*.35,size.height*.46)
        ..lineTo(size.width*.63,size.height*.73)..lineTo(size.width,size.height*.55),
        Paint()..color=const Color(0xffffce36)..style=PaintingStyle.stroke..strokeWidth=4);
    }else{
      const colours=[Color(0x8823855e),Color(0x88e9c43a),Color(0x88ed832e),Color(0x88c42e46)];
      final w=size.width/5,h=size.height/6;
      for(int y=0;y<6;y++)for(int x=0;x<5;x++){
        final band=x==3&&y<2?3:y==2&&x>1?2:(x+y)%3==0?1:0;
        c.drawRect(Rect.fromLTWH(x*w,y*h,w+.1,h+.1),Paint()..color=colours[band]);
      }
    }
  }
  @override bool shouldRepaint(covariant _HelpDiagnosticSample old)=>old.shadow!=shadow;
}


// Exact black/white native screen periods from GeometryCheck's neutral
// sample (RGB 176, mono, size 16, strength 100%). Not a hand-drawn motif.
// Crop a shared 48×112 period and paint integer nearest-neighbour pixels.
class _HelpPatternSample extends CustomPainter{
  final bool blossom;
  const _HelpPatternSample(this.blossom);
  static const star=[0x0000,0x0180,0x0180,0x0180,0x0380,0xffff,0x3ffc,0x1ff8,
    0x0ff0,0x07e0,0x07e0,0x0e70,0x0c30,0x0810,0x0000,0x0000];
  static const sakura=[0x781e,0xfc3f,0xf81f,0xc003,0xc003,0x8001,0x0000,0x0000,
    0x0180,0x03c0,0x03c0,0x1db8,0x3ffc,0x1e78,0x0c30,0x07e0,
    0x0ff0,0x0e70,0x0e70,0x0000,0x0000,0x0000,0x0000,0x700e,
    0x700e,0xf00f,0xe007,0x300c];
  @override void paint(Canvas c,Size size){
    final scale=size.width/48,rows=blossom?sakura:star;
    final ink=Paint()..color=Colors.black..isAntiAlias=false;
    c.drawRect(Offset.zero&size,Paint()..color=Colors.white);
    for(int y=0;y<112;y++)for(int x=0;x<48;x++){
      if((rows[y%rows.length]&(1<<(15-x%16)))!=0)
        c.drawRect(Rect.fromLTWH(x*scale,y*scale,scale,scale),ink);
    }
  }
  @override bool shouldRepaint(covariant _HelpPatternSample old)=>old.blossom!=blossom;
}
