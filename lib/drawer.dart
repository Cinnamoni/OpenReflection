part of 'main.dart';

double railHeight(BuildContext context)=>math.max(highContrast?88.0:80.0,
    48+MediaQuery.textScalerOf(context).scale(14)*2.3);
double hintHeight(BuildContext context)=>12+MediaQuery.textScalerOf(context).scale(15)*2.6;

String settingTip(String key)=>switch(key){
      'Frame'=>'Fit keeps the whole image. Fill crops the edges. Drag to reframe.',
      'Profile'=>'Start with Default. Try Anime for line art or People for portraits.',
      'Color'=>'Start with Standard. Compare skin tones and reds before sending.',
      'Dither'=>'Start with Automatic. Zoom in to judge grain in smooth areas.',
      'Strength'=>'Lower the strength to reduce visible dots. Check gradients for banding.',
      'Smoothing'=>'Smooth flat areas while keeping outlines. Check fine lines as you increase it.',
      'Adaptive sharpening'=>'Increase gradually until outlines look crisp. Check for bright halos.',
      'Brightness'=>'Raise to reveal shadows. Check that highlights retain detail.',
      'Contrast'=>'Increase to separate dark and light tones.',
      'Saturation'=>'Raise for richer colours. Check skin tones and reds.',
      _=>'Tap the number to enter a value. Double-tap it to reset.',
    };

extension _EditorDrawer on _StudioState {
  String get explanation{
    if(tab=='Ideas')return tr('Try a starting look. The star marks the recommended one.');
    if(tab=='Frame')return tr(values['fill']==1?
      'Fill crops the edges. Drag to reframe or pinch to zoom.':
      'Fit shows the whole image. Drag to position it.');
    if(tab=='Adjust')return tr(settingTip(adjust));
    final name=options(tab)[values[tab]!.toInt()] as String;
    final note=_optionNote(tab,name);
    if(note.isNotEmpty)return note;
    if(tab=='Texture')return tr('Choose a surface pattern. Adjust its intensity with Texture mix.');
    if(tab=='Filter')return tr('Change the overall colour and tone before dithering.');
    return tr(settingTip(tab));
  }

  Widget inlineHint()=>SizedBox(height:hintHeight(context),child:Padding(
    padding:const EdgeInsets.symmetric(horizontal:_inset),
    child:Align(alignment:Alignment.centerLeft,child:Text(explanation,
      key:const ValueKey('settingHint'),maxLines:2,overflow:TextOverflow.ellipsis,
      style:TextStyle(fontSize:15,height:1.25,color:highContrast?Colors.white:_secondaryText)))));

  void snapDrawer(int level){
    final next=level.clamp(0,2).toInt();
    if(next!=drawerLevel&&!MediaQuery.disableAnimationsOf(context))HapticFeedback.selectionClick();
    setState((){drawerLevel=next;drawerDrag=null;});
  }

  Widget drawerHeader()=>
Row(mainAxisAlignment:MainAxisAlignment.center,children:[
              TextButton.icon(style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:4)),onPressed:ready?pin:null,icon:const Icon(Icons.compare_outlined),label:Text(tr(reference==null?'Pin A':'Clear A'))),
              const SizedBox(width:4),Flexible(child:Text(tr('E Ink preview'),maxLines:2,overflow:TextOverflow.ellipsis)),Switch(value:values['paper']==1,
                onChanged:(on)=>change({'paper':on?1:0})),
              PopupMenuButton<int>(tooltip:tr('Loupe magnification'),icon:Icon(Icons.zoom_in_outlined,color:inspectMode?accent:null),
                initialValue:inspectMode?magnification:0,onSelected:(value)=>setState((){
                  inspectMode=value!=0;
                  if(inspectMode)magnification=value;
                }),
                itemBuilder:(_)=>[
                  PopupMenuItem<int>(value:0,child:Text(tr('Hold for original'))),
                  for(final n in [2,4,8])PopupMenuItem<int>(value:n,child:Text('$n×')),
                ]),
              IconButton(tooltip:tr(folded?'Show controls':'Hide controls'),
                onPressed:()=>snapDrawer(folded?1:0),
                icon:Icon(folded?Icons.keyboard_arrow_up:Icons.keyboard_arrow_down)),
            ]);

  Widget expandedTools()=>Padding(padding:const EdgeInsets.all(_inset),child:Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(explanation,style:Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height:_gap),
      Wrap(spacing:_gap,runSpacing:_gap,children:[
        for(final key in commands(section))
          if(sliders.containsKey(key)&&reason(key)==null)
            ActionChip(label:Text('${sectionName(key)} · ${values[key]!.round()}'),
              onPressed:()=>setState((){
                sliderSection=section;adjust=key;tab='Adjust';
              })),
        ActionChip(avatar:const Icon(Icons.restart_alt_outlined),label:Text(tr('Reset section')),
          onPressed:modified(section)?()=>resetSection(section):null),
      ]),
    ]));

  Widget editorCanvas()=>LayoutBuilder(builder:(ctx,box){
    final available=box.maxHeight;
    final status=math.max(48.0,MediaQuery.textScalerOf(ctx).scale(14)*2.5);
    const header=74.0;
    final body=status+controlHeight(ctx)+railHeight(ctx)+hintHeight(ctx)+4;
    final compact=math.min(header+body,math.max(header,available*.64));
    final expanded=math.min(available,compact+math.min(200.0,available*.29));
    final stops=[header,compact,expanded];
    final extent=(drawerDrag??stops[drawerLevel]).clamp(header,math.max(header,expanded)).toDouble();
    final moving=drawerDrag!=null;
    final visible=!folded||moving;
    // The preview viewport is independent of drawer position and selected tool.
    return Stack(children:[
      Positioned(left:0,right:0,top:0,bottom:compact,child:Column(children:[
        Expanded(child:preview()),
        if(failed)TextButton(onPressed:render,child:Text(tr('Retry preview'))),
        SizedBox(height:6,child:analysing?TweenAnimationBuilder<double>(
          duration:_motion(ctx,150),curve:Curves.easeOutCubic,tween:Tween(begin:0.0,end:progress),
          builder:(_,fraction,child)=>LinearProgressIndicator(
            value:autoWidth==0?null:fraction,semanticsLabel:tr('Auto progress'))):
          busy||picking?const LinearProgressIndicator():null),
      ])),
      Align(alignment:Alignment.bottomCenter,child:AnimatedContainer(
        duration:moving?Duration.zero:_motion(ctx,190),curve:Curves.easeOutCubic,
        height:extent,clipBehavior:Clip.antiAlias,
        decoration:BoxDecoration(color:highContrast?Colors.black:null,
          gradient:highContrast?null:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
            colors:[Color(0xed302c3b),Color(0xf51c1a23),Color(0xf5111016)]),
          borderRadius:const BorderRadius.vertical(top:Radius.circular(26)),
          border:Border.all(color:highContrast?Colors.white:_hairline),
          boxShadow:const [BoxShadow(color:Colors.black38,blurRadius:18,offset:Offset(0,-4))]),
        child:BackdropFilter(filter:ui.ImageFilter.blur(sigmaX:highContrast?0:14,sigmaY:highContrast?0:14),
          child:Column(children:[
          Semantics(container:true,explicitChildNodes:true,label:tr('Editing drawer'),
            value:tr(['Collapsed','Compact','Expanded'][drawerLevel]),
            increasedValue:drawerLevel<2?tr(['Compact','Expanded'][drawerLevel]):null,
            decreasedValue:drawerLevel>0?tr(['Collapsed','Compact'][drawerLevel-1]):null,
            onIncrease:drawerLevel<2?()=>snapDrawer(drawerLevel+1):null,
            onDecrease:drawerLevel>0?()=>snapDrawer(drawerLevel-1):null,
            child:GestureDetector(key:const ValueKey('drawerHandle'),behavior:HitTestBehavior.opaque,
              onVerticalDragStart:(_)=>setState(()=>drawerDrag=extent),
              onVerticalDragUpdate:(d)=>setState((){
                drawerDrag=((drawerDrag??extent)-d.delta.dy).clamp(header,expanded).toDouble();
              }),
              onVerticalDragCancel:()=>snapDrawer(drawerLevel),
              onVerticalDragEnd:(d){
                final delta=(drawerDrag??extent)-stops[drawerLevel];
                final speed=-(d.primaryVelocity??0);
                final direction=speed.abs()>420?speed.sign:delta.abs()>28?delta.sign:0;
                snapDrawer(drawerLevel+direction.toInt());
              },
              child:SizedBox(height:header-2,child:Column(children:[
                GestureDetector(behavior:HitTestBehavior.opaque,
                  onTap:()=>snapDrawer(drawerLevel==2?1:drawerLevel+1),
                  child:SizedBox(height:20,width:double.infinity,child:Center(child:Container(
                    width:42,height:5,decoration:BoxDecoration(color:highContrast?Colors.white:Colors.white54,
                      borderRadius:BorderRadius.circular(4)))))),
                Expanded(child:drawerHeader()),
              ])))),
          if(visible)Expanded(child:SingleChildScrollView(primary:false,child:Column(children:[
            if(analysing)autoStatus()
            else if(autoResults!=null)autoBanner(autoResults!)
            else summary(),
            tray(),
            if(drawerLevel==2||moving&&extent>compact)expandedTools(),
          ]))),
        ])))),
    ]);
  });
}
