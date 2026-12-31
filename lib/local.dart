part of 'main.dart';

typedef _SelectiveRevision=({int generation,_Edit settings});

class _Selective extends StatefulWidget{
  final _Edit settings;
  final Uint8List initial;
  final int generation;
  final _SelectiveRevision? Function() current;
  const _Selective(this.settings,this.initial,this.generation,this.current);
  @override State<_Selective> createState()=>_SelectiveState();
}

class _SelectiveState extends State<_Selective>{
  static const _defaults={'@count':0,'@tool':0,'@brightness':12,'@contrast':0,
    '@saturation':0,'@radius':100,'@feather':70};
  late final _Edit edit={..._defaults,...widget.settings};
  late int editorGeneration=widget.generation;
  final touched=<String>{};
  bool maskChanged=false;
  bool maskField(String key)=>key=='@count'||key=='@tool'||RegExp(r'^@(x|y|break)\d+$').hasMatch(key);
  void apply(){
    // A tap can reach the previously enabled button before the pending
    // proof state is painted. Never commit a mask the user has not seen.
    if(drawing||loading||failed)return;
    final current=widget.current();
    if(current==null){notice(context,tr('Wait for the preview'));return;}
    if(current.generation==editorGeneration){
      // The inspector fills in local defaults for its controls. Opening it
      // or reverting a slider is not an editor change: do not add a phantom
      // Undo entry or discard the user's pending Redo history.
      if(mapEquals(edit,{..._defaults,...current.settings})){
        Navigator.pop(context);return;
      }
      Navigator.pop(context,(generation:editorGeneration,settings:edit));return;
    }
    // Coordinates belong to the crop on which the user painted. Never
    // silently transplant them onto differently framed artwork.
    if(const ['x','y','zoom','flip','rotation','fill','Border'].any((key)=>edit[key]!=current.settings[key])){
      notice(context,tr('The photo changed. Choose an option again.'));return;
    }
    // Auto may also adjust an existing mask's effects. Preserve explicitly
    // edited axes and drawn geometry, but take untouched fields from the
    // current edit, then require a new proof and explicit approval.
    final next=<String,num>{..._defaults,...current.settings};
    if(maskChanged){
      next.removeWhere((key,_)=>maskField(key));
      next.addEntries(edit.entries.where((e)=>maskField(e.key)));
    }
    for(final key in touched){next[key]=edit[key]!;}
    setState((){edit.clear();edit.addAll(next);editorGeneration=current.generation;});
    refresh();
    notice(context,tr('The photo changed. Choose an option again.'));
  }
  late Uint8List photo=widget.initial;
  String property='brightness';
  Timer? timer;
  int ticket=0;
  bool strokeActive=false,drawing=false,loading=false,failed=false;
  Offset? gradientStart;
  int get count=>edit['@count']!.toInt();
  int get tool=>edit['@tool']!.toInt();
  @override void dispose(){
    timer?.cancel();
    // The route is already leaving. A detached native host must not
    // turn its best-effort cleanup into an unhandled editor error.
    bridge.invokeMethod<void>('closeOptions').catchError((_){});super.dispose();
  }
  void refresh(){
    final id=++ticket;timer?.cancel();
    setState((){loading=true;failed=false;});
    timer=Timer(const Duration(milliseconds:110),()async{
      Uint8List? bytes;
      try{
        bytes=await bridge.invokeMethod<Uint8List>('optionPreview',{...edit,'previewWidth':600,'previewChannel':'selective'});
      }catch(_){/* The current request exposes an explicit retry below. */}
      if(!mounted||ticket!=id)return;
      setState((){
        loading=false;failed=bytes==null||bytes.isEmpty;
        if(!failed)photo=bytes!;
      });
    });
  }
  void clear(){
    maskChanged=true;
    edit.removeWhere((k,v)=>RegExp(r'^@(x|y|break)\d+$').hasMatch(k));
    edit['@count']=0;
  }
  // Clearing or changing tools may happen while the recognizer still
  // owns a pointer. Ignore the rest of that stroke until a new pan begins.
  void cancelStroke(){strokeActive=false;gradientStart=null;drawing=false;}
  void beginStroke(Offset p,double scale){
    strokeActive=true;
    if(tool==0){point(p,scale,true);return;}
    // Linear and radial masks need two different points. Until a real drag
    // begins, a tap/cancel must leave both the existing mask and its proof intact.
    gradientStart=p;
  }
  void updateStroke(Offset p,double scale){
    if(!strokeActive)return;
    final start=gradientStart;
    if(start!=null){
      if(framePoint(start,scale)==framePoint(p,scale))return;
      gradientStart=null;
      point(start,scale,true);
    }
    point(p,scale,false);
  }
  void finishStroke(){
    if(!strokeActive)return;
    strokeActive=false;gradientStart=null;
    if(tool!=0&&!drawing)return;
    setState(()=>drawing=false);
    refresh();
  }
  Offset framePoint(Offset p,double scale)=>Offset(
    (p.dx/scale).round().clamp(0,1200).toDouble(),
    (p.dy/scale).round().clamp(0,1600).toDouble());
  void point(Offset p,double scale,bool start){
    if(start){
      // A new stroke makes the previous preview request obsolete immediately,
      // not only once the finger is lifted.
      ticket++;timer?.cancel();loading=false;failed=false;
      if(tool!=0)clear();
    }
    final k=tool==0?count:start?0:1;
    if(k>=1024)return;
    final position=framePoint(p,scale);
    final x=position.dx.toInt(),y=position.dy.toInt();
    if(!start&&tool==0&&k>0&&(x-edit['@x${k-1}']!).abs()+(y-edit['@y${k-1}']!).abs()<8)return;
    setState((){
      maskChanged=true;
      edit['@x$k']=x;edit['@y$k']=y;edit['@break$k']=start?1:0;edit['@count']=k+1;drawing=true;
    });
  }
  @override Widget build(BuildContext context){
    final key='@$property';
    return _toolKeys(Scaffold(appBar:AppBar(
      toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,
      centerTitle:_desktop?false:null,title:Text(tr('Selective')),actions:[
      IconButton(tooltip:tr('Clear mask'),icon:const _StudioIcon(Icons.layers_clear),onPressed:(){setState((){cancelStroke();clear();});refresh();}),
      TextButton(onPressed:drawing||loading||failed?null:apply,child:Text(tr('Apply')))]),
      body:SafeArea(child:LayoutBuilder(builder:(context,viewport){
        final canvas=Expanded(child:Center(child:AspectRatio(aspectRatio:.75,child:LayoutBuilder(builder:(_,box){
          final scale=box.maxWidth/1200;
          return GestureDetector(onPanDown:(e)=>beginStroke(e.localPosition,scale),
            onPanUpdate:(e)=>updateStroke(e.localPosition,scale),
            onPanEnd:(_)=>finishStroke(),
            onPanCancel:finishStroke,
            child:ClipRect(child:CustomPaint(foregroundPainter:drawing?_MaskOverlay(edit):null,
              child:Image.memory(photo,fit:BoxFit.fill,gaplessPlayback:true))));
        }))));
        // Keep the proof's coordinate system fixed across pending and
        // failed refreshes, including when the next stroke supersedes one.
        final progress=SizedBox(height:3,child:loading?const LinearProgressIndicator(minHeight:3):null);
        final status=_SelectiveStatus(tool:tool,failed:failed,onRetry:refresh);
        final adjustFirst=!_desktop&&MediaQuery.textScalerOf(context).scale(16)>20;
        final adjustment=_SelectiveAdjustment(tool:tool,property:property,value:edit[key]!,
            onProperty:(s)=>setState(()=>property=s),
            onValue:(v){setState((){edit[key]=v.round();touched.add(key);});refresh();});
        final controls=Column(
          crossAxisAlignment:_desktop?CrossAxisAlignment.stretch:CrossAxisAlignment.center,children:[
          if(_desktop)...[
            Text(tr('Tools'),style:Theme.of(context).textTheme.titleSmall),
            const SizedBox(height:_WinSpace.related),
          ],
          if(adjustFirst)adjustment,
          _SelectiveTools(tool:tool,onSelected:(i){
            if(tool!=i){setState((){cancelStroke();clear();edit['@tool']=i;property='brightness';});refresh();}
          }),
          if(_desktop)...[
            const SizedBox(height:_WinSpace.panel),
            const Divider(height:1),
            const SizedBox(height:_WinSpace.panel),
            Text(tr('Adjustments'),style:Theme.of(context).textTheme.titleSmall),
            const SizedBox(height:_WinSpace.related),
          ],
          if(!adjustFirst)adjustment,
        ]);
        final controlContent=_desktop?Padding(
          key:const ValueKey('windows-selective-controls'),padding:_WinSpace.panelInsets,child:controls):controls;
        // On a short viewport or at enlarged text, reserve one bounded
        // control dock rather than letting the instruction strip and
        // controls independently consume the drawing surface. The status
        // stays above the independently scrollable tools and can itself
        // scroll if an exceptionally long translation exceeds its space.
        Widget dock(double height)=>SizedBox(height:height,child:Column(children:[
          progress,
          ConstrainedBox(constraints:BoxConstraints(maxHeight:adjustFirst?height*.32:math.max(0.0,height-83)),
            child:SingleChildScrollView(primary:false,child:status)),
          Expanded(child:SingleChildScrollView(primary:false,child:controlContent)),
        ]));
        final wide=(_desktop&&viewport.maxWidth>=720)||
          viewport.maxWidth>=480&&viewport.maxWidth>viewport.maxHeight*1.35;
        final compact=MediaQuery.textScalerOf(context).scale(16)>20&&viewport.maxHeight<700;
        return Flex(direction:wide?Axis.horizontal:Axis.vertical,children:[
          canvas,
          if(wide)SizedBox(key:_desktop?const ValueKey('windows-selective-dock'):null,
            width:math.min(320.0,viewport.maxWidth*.46),
            child:DecoratedBox(decoration:BoxDecoration(
              color:_desktop?Theme.of(context).colorScheme.surface:null,
              border:BorderDirectional(start:BorderSide(color:_desktop?
                Theme.of(context).colorScheme.outlineVariant:_hairline))),
              child:dock(viewport.maxHeight)))
          else if(compact)dock(viewport.maxHeight*.55)
          else...[
            progress,status,
            ConstrainedBox(constraints:BoxConstraints(maxHeight:viewport.maxHeight*.45),
              child:SingleChildScrollView(primary:false,child:controlContent)),
          ],
        ]);
      }))),{
        const SingleActivator(LogicalKeyboardKey.enter):(){if(!drawing&&!loading&&!failed)apply();},
        for(final d in [-5,5])SingleActivator(d<0?LogicalKeyboardKey.bracketLeft:LogicalKeyboardKey.bracketRight):(){
          if(tool==0&&!drawing){setState((){edit['@radius']=(edit['@radius']!+d).clamp(10,320);touched.add('@radius');});refresh();}
        },
        for(int i=0;i<3;i++)SingleActivator([LogicalKeyboardKey.digit1,LogicalKeyboardKey.digit2,LogicalKeyboardKey.digit3][i]):(){
          if(!drawing&&tool!=i){setState((){cancelStroke();clear();edit['@tool']=i;property='brightness';});refresh();}
        },
      });
  }
}

// The visible status is either the instruction or the retry action. Measure
// both with the actual localized text and system text scale, without leaving
// a hidden Retry button in the widget, focus or accessibility tree.
class _SelectiveStatus extends StatelessWidget{
  final int tool;
  final bool failed;
  final VoidCallback onRetry;
  const _SelectiveStatus({required this.tool,required this.failed,required this.onRetry});
  @override Widget build(BuildContext context)=>Padding(
    padding:const EdgeInsets.symmetric(horizontal:8),child:LayoutBuilder(builder:(context,box){
      final instructions=['Paint on the photo · Soft brush','Drag from full effect toward zero'];
      final style=DefaultTextStyle.of(context).style;
      final buttonStyle=Theme.of(context).textButtonTheme.style?.textStyle?.resolve({})??
        Theme.of(context).textTheme.labelLarge??style;
      double height(String label,TextStyle textStyle,double width){
        final painter=TextPainter(text:TextSpan(text:tr(label),style:textStyle),
          textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context))..layout(maxWidth:math.max(1,width));
        final result=painter.height.ceilToDouble();painter.dispose();return result;
      }
      final half=box.maxWidth/2;
      double retryHeight(double width)=>math.max(_target,height('Retry preview',buttonStyle,width-16)+16);
      final rowHeight=math.max(height('Preview unavailable',style,half),retryHeight(half));
      final stackedHeight=height('Preview unavailable',style,box.maxWidth)+retryHeight(box.maxWidth);
      final stack=stackedHeight<rowHeight;
      final statusHeight=math.max(stack?stackedHeight:rowHeight,
        instructions.map((label)=>height(label,style,box.maxWidth)).reduce(math.max));
      final error=Text(tr('Preview unavailable'),textAlign:TextAlign.center);
      final retry=TextButton(style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:8,vertical:8)),
        onPressed:onRetry,child:Text(tr('Retry preview'),textAlign:TextAlign.center));
      return SizedBox(height:statusHeight,child:Center(child:failed?(stack?
        Column(mainAxisSize:MainAxisSize.min,children:[error,retry]):
        Row(children:[Expanded(child:error),Expanded(child:retry)])):
        Text(tr(instructions[tool==0?0:1]),textAlign:TextAlign.center)));
    }));
}

class _SelectiveTools extends StatelessWidget{
  final int tool;
  final ValueChanged<int> onSelected;
  const _SelectiveTools({required this.tool,required this.onSelected});
  @override Widget build(BuildContext context)=>Wrap(
    spacing:_desktop?_WinSpace.related:6,runSpacing:_desktop?_WinSpace.related:0,children:[
    for(int i=0;i<3;i++)ChoiceChip(showCheckmark:false,label:Text(tr(['Brush','Linear','Radial'][i])),
      selected:tool==i,onSelected:(_)=>onSelected(i)),
  ]);
}

// The real property control and its Help example have identical ranges and
// keep the value readout wide enough for negative and three-digit values.
class _SelectiveAdjustment extends StatelessWidget{
  final int tool;
  final String property;
  final num value;
  final ValueChanged<String> onProperty;
  final ValueChanged<double> onValue;
  const _SelectiveAdjustment({required this.tool,required this.property,required this.value,
    required this.onProperty,required this.onValue});
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,box){
    final low=property=='radius'?10.0:property=='feather'?1.0:-60.0;
    final high=property=='radius'?320.0:property=='feather'?100.0:60.0;
    final label='${tr(property)} ▾',number='$value';
    const properties=['brightness','contrast','saturation','feather','radius'];
    double width(String value){
      final painter=TextPainter(text:TextSpan(text:value,style:DefaultTextStyle.of(context).style),
        textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context),
        maxLines:1)..layout();
      final result=painter.width;painter.dispose();return result;
    }
    final selectorWidth=properties.map((p)=>width('${tr(p)} ▾')).reduce(math.max)+24;
    final numberWidth=math.max(44.0,[-60,320,value].map((v)=>width('$v')).reduce(math.max)+8);
    final compact=selectorWidth+numberWidth+120>box.maxWidth;
    final selector=PopupMenuButton<String>(initialValue:property,onSelected:onProperty,
      itemBuilder:(_)=>[for(final k in properties)if(tool==0||k!='radius')
        PopupMenuItem(value:k,child:Text(tr(k)))],
      child:Padding(padding:const EdgeInsets.all(12),child:Text(label)));
    final slider=Slider(value:value.toDouble(),min:low,max:high,onChanged:onValue);
    final readout=SizedBox(width:numberWidth,child:Padding(
      padding:const EdgeInsets.symmetric(horizontal:4),child:Text(number,textAlign:TextAlign.end,
        textDirection:_desktop?TextDirection.ltr:null,
        style:_desktop?Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontFeatures:const [ui.FontFeature.tabularFigures()]):null)));
    // Stack only when the widest available labels would crowd the slider.
    return compact?Column(children:[
      Row(children:[Expanded(child:selector),readout]),slider,
    ]):Row(children:[SizedBox(width:selectorWidth,child:selector),Expanded(child:slider),readout]);
  });
}

class _MaskOverlay extends CustomPainter{
  final _Edit edit;
  _MaskOverlay(this.edit);
  @override void paint(Canvas canvas,Size size){
    final s=size.width/1200;
    final paint=Paint()..color=accent.withOpacity(.45)..strokeCap=StrokeCap.round
      ..strokeWidth=(edit['@tool']==0?edit['@radius']!*s*2:3.0)..style=PaintingStyle.stroke;
    Offset? prev;
    for(int k=0;k<edit['@count']!;k++){
      final p=Offset(edit['@x$k']!*s,edit['@y$k']!*s);
      if(edit['@break$k']==1)prev=p;
      canvas.drawLine(prev??p,p,paint);
      if(edit['@tool']==2&&prev!=null)canvas.drawCircle(prev,(p-prev).distance,paint);
      prev=p;
    }
  }
  @override bool shouldRepaint(_MaskOverlay old)=>true;
}
