// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Each side is independently selectable. Texture requests are isolated from
/// the approved editor raster, and only the chosen table ID is returned.
class ColourComparison extends StatefulWidget {
  final List<String> names;
  final Map<String,num> settings;
  final bool conserveMotion;
  const ColourComparison({super.key,required this.names,required this.settings,this.conserveMotion=false});
  @override State<ColourComparison> createState()=>_ColourComparisonState();
}
class _ColourComparisonState extends State<ColourComparison>{
  final textures=_ProofTextures();
  final viewport=_ProofViewport();
  late int a,b;
  late Future<List<_ProofFrame?>> pair;
  final slots=<String,({int id,Future<_ProofFrame?> future})>{};
  List<int> get available=>[for(int i=0;i<widget.names.length;i++)if(widget.names[i].isNotEmpty)i];
  @override void initState(){
    super.initState();
    final standard=widget.names.indexOf('Standard'),skipper=widget.names.indexOf('Skipper');
    final current=widget.settings['Color']!.toInt();
    a=standard>=0?standard:skipper>=0?skipper:available.first;
    final cel=widget.names.indexOf('Cel Colour');
    b=available.contains(current)&&current!=a?current:cel>=0&&cel!=a?cel:available.firstWhere((id)=>id!=a,orElse:()=>a);
    refresh();
  }
  @override void dispose(){textures.close();super.dispose();}
  Future<_ProofFrame?> proof(String slot,int id){
    final existing=slots[slot];
    if(existing!=null&&existing.id==id)return existing.future;
    final future=textures.request('inkProof',slot,{...widget.settings,'Color':id});
    slots[slot]=(id:id,future:future);
    return future;
  }
  void refresh(){pair=Future.wait([proof('a',a),proof('b',b)]);}
  Widget tableLabel(int id,bool stacked){
    final name=catalogDisplayName('Color',widget.names[id]);
    return Tooltip(message:name,excludeFromSemantics:true,
      child:Text(name,maxLines:stacked?null:1,
        overflow:stacked?TextOverflow.clip:TextOverflow.ellipsis));
  }
  Widget selector(bool first,{bool stacked=false})=>_desktop?LayoutBuilder(builder:(_,box)=>Tooltip(
    message:catalogDisplayName('Color',widget.names[first?a:b]),excludeFromSemantics:true,
    child:DropdownMenu<int>(
    key:ValueKey(first?'colour-a':'colour-b'),width:box.maxWidth,initialSelection:first?a:b,
    label:Text(first?'A':'B'),enableFilter:true,requestFocusOnTap:true,menuHeight:300,
    dropdownMenuEntries:[for(final id in available)DropdownMenuEntry<int>(
      value:id,label:catalogDisplayName('Color',widget.names[id]))],
    onSelected:(id){if(id!=null)setState((){if(first){a=id;}else{b=id;}refresh();});}))):
    DropdownButtonFormField<int>(
    key:ValueKey(first?'colour-a':'colour-b'),isExpanded:true,value:first?a:b,
    isDense:!stacked,itemHeight:stacked?null:kMinInteractiveDimension,
    decoration:InputDecoration(labelText:first?'A':'B',border:const OutlineInputBorder(),isDense:true),
    items:[for(final id in available)DropdownMenuItem(value:id,child:tableLabel(id,stacked))],
    onChanged:(id){if(id!=null)setState((){if(first){a=id;}else{b=id;}refresh();});});
  bool stackSelectors(BuildContext context,double width){
    if(!_desktop&&MediaQuery.textScalerOf(context).scale(16)<=20.8)return false;
    final style=Theme.of(context).textTheme.titleMedium!;
    final painter=TextPainter(textDirection:Directionality.of(context),
      textScaler:MediaQuery.textScalerOf(context),maxLines:1);
    // Measure the complete catalogue, not the currently selected IDs. A
    // different table or an in-flight proof never changes header geometry.
    double longest=0;
    for(final id in available){
      painter.text=TextSpan(text:catalogDisplayName('Color',widget.names[id]),style:style);
      painter.layout();
      longest=math.max(longest,painter.width);
    }
    painter.dispose();
    // Reserve the outline's insets and the dropdown affordance first.
    return 2*(longest+(_desktop?80:56))+_WinSpace.related>width;
  }
  Widget header(bool loading){
    final fields=Padding(padding:EdgeInsets.fromLTRB(12,4,12,_desktop?8:2),
      child:LayoutBuilder(builder:(context,box){
        if(stackSelectors(context,box.maxWidth))return Column(
          crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            selector(true,stacked:true),const SizedBox(height:8),selector(false,stacked:true),
          ]);
        return Row(children:[Expanded(child:selector(true)),const SizedBox(width:8),
          Expanded(child:selector(false))]);
      }));
    return Stack(children:[
      // The enlarged Android selector list can exceed a short viewport.
      // Scroll the fields independently and reserve the progress band
      // outside that scroll, so loading stays visible above the proof.
      if(_desktop)fields else Padding(padding:const EdgeInsets.only(bottom:6),
        child:SingleChildScrollView(primary:false,child:fields)),
      if(loading)const Positioned(left:12,right:12,bottom:2,height:4,
        child:LinearProgressIndicator()),
    ]);
  }
  @override Widget build(BuildContext context){
    final displayedPair=pair,first=a,second=b;
    return FutureBuilder<List<_ProofFrame?>>(
    future:displayedPair,builder:(ctx,snapshot){
      final frames=snapshot.data;
      final loading=snapshot.connectionState!=ConnectionState.done;
      if(frames!=null&&frames.every((f)=>f!=null)){
        return _ProofPair.frames(frames[0]!,frames[1]!,catalogDisplayName('Color',widget.names[first]),catalogDisplayName('Color',widget.names[second]),
          allowSwap:false,showLabels:false,selectionEnabled:!loading,header:header(loading),
          headerOwnScroll:!_desktop,viewport:viewport,conserveMotion:widget.conserveMotion,
          onSelect:(i){
            // The prior proof stays visible while a replacement loads,
            // but neither its stale action nor an unfinished pair may commit.
            if(!mounted||loading||!identical(pair,displayedPair)||ModalRoute.isCurrentOf(context)!=true)return;
            Navigator.pop(context,i==0?first:second);
          });
      }
      return Scaffold(appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,
        title:Text(tr('Compare colours'))),body:SafeArea(child:LayoutBuilder(builder:(context,box)=>Column(children:[
        if(_desktop)ConstrainedBox(constraints:BoxConstraints(maxHeight:box.maxHeight*.30),
          child:SingleChildScrollView(primary:false,child:header(loading)))
        else header(loading),
        Expanded(child:Center(child:loading?const CircularProgressIndicator():
          TextButton.icon(onPressed:()=>setState((){slots.clear();refresh();}),
            icon:const _StudioIcon(Icons.refresh),label:Text(tr('Retry preview'))))),
      ]))));
    });
  }
}

class ShadowInspector extends StatefulWidget{
  final Map<String,num> settings;
  final bool lightweight;
  const ShadowInspector({super.key,required this.settings,this.lightweight=false});
  @override State<ShadowInspector> createState()=>_ShadowInspectorState();
}
class _ShadowInspectorState extends State<ShadowInspector>{
  final textures=_ProofTextures();
  late double cutoff;
  bool overlay=true,endpoints=false;
  late Future<_ProofFrame?> image;
  Timer? debounce;
  @override void initState(){super.initState();cutoff=widget.settings['Shadow cutoff']!.toDouble();refresh();}
  @override void dispose(){debounce?.cancel();textures.close();super.dispose();}
  void refresh(){
    debounce?.cancel();
    image=textures.request('shadowProof','audition',
      {...widget.settings,'Shadow cutoff':cutoff.round(),'shadowEndpoints':endpoints,'shadowOverlay':overlay});
  }
  void schedule(double value){
    debounce?.cancel();
    setState(()=>cutoff=value);
    debounce=Timer(const Duration(milliseconds:90),(){if(mounted)setState(refresh);});
  }
  Widget proof()=>Expanded(child:FutureBuilder<_ProofFrame?>(future:image,builder:(_,snapshot){
    // A changed cutoff is already visible during the debounce. Treat
    // the previous proof (or failure) as stale until its replacement.
    final loading=(debounce?.isActive??false)||snapshot.connectionState!=ConnectionState.done;
    if(snapshot.data!=null)return Stack(fit:StackFit.expand,children:[
      Center(child:AspectRatio(aspectRatio:.75,child:InteractiveViewer(maxScale:8,child:snapshot.data!.image()))),
      if(loading)const Align(alignment:Alignment.topCenter,child:LinearProgressIndicator()),
    ]);
    return Center(child:loading?const CircularProgressIndicator():
      TextButton.icon(onPressed:()=>setState(refresh),icon:const _StudioIcon(Icons.refresh),label:Text(tr('Retry preview'))));
  }));
  Widget controls()=>_ShadowControls(cutoff:cutoff,overlay:overlay,endpoints:endpoints,
    animate:!widget.lightweight,onCutoff:schedule,
    onOverlay:(v)=>setState((){debounce?.cancel();overlay=v;refresh();}),
    onEndpoints:(v)=>setState((){debounce?.cancel();endpoints=v==true;refresh();}));
  Widget done()=>FilledButton(onPressed:()=>Navigator.pop(context),child:Text(tr('Done')));
  Widget desktopBody()=>LayoutBuilder(builder:(context,viewport){
    final docked=viewport.maxWidth>=720;
    final theme=Theme.of(context);
    // Keep the proof and scroll elements in the same positions in the
    // widget tree while the inspector moves between the side and bottom.
    return Flex(direction:docked?Axis.horizontal:Axis.vertical,
      crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        proof(),
        ConstrainedBox(key:const ValueKey('windows-shadow-controls'),
          constraints:docked?BoxConstraints.tightFor(width:math.min(352.0,viewport.maxWidth*.45)):
            BoxConstraints(maxHeight:viewport.maxHeight*.55),
          child:DecoratedBox(decoration:BoxDecoration(color:theme.colorScheme.surface,
            border:BorderDirectional(
              start:docked?BorderSide(color:theme.colorScheme.outlineVariant):BorderSide.none,
              top:docked?BorderSide.none:BorderSide(color:theme.colorScheme.outlineVariant))),
            child:Column(mainAxisSize:docked?MainAxisSize.max:MainAxisSize.min,children:[
              Flexible(child:SingleChildScrollView(key:const ValueKey('windows-shadow-scroll'),
                primary:false,padding:_WinSpace.panelInsets,child:controls())),
              const Divider(height:1),
              Padding(padding:_WinSpace.panelInsets,
                child:Align(alignment:AlignmentDirectional.centerEnd,child:done())),
            ]))),
      ]);
  });
  @override Widget build(BuildContext context)=>_toolKeys(Scaffold(
    appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,
      centerTitle:_desktop?false:null,title:Text(tr('Shadow inspection'))),
    body:SafeArea(child:_desktop?desktopBody():Column(children:[
      proof(),
      ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(context).height*.43),
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          Flexible(child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(16,8,16,4),child:controls())),
          Padding(padding:const EdgeInsets.fromLTRB(16,0,16,12),
            child:SizedBox(width:double.infinity,child:done())),
        ])),
    ]))),{
      const SingleActivator(LogicalKeyboardKey.keyO):()=>setState((){debounce?.cancel();overlay=!overlay;refresh();}),
      const SingleActivator(LogicalKeyboardKey.arrowLeft):()=>schedule(math.max(16.0,cutoff-1)),
      const SingleActivator(LogicalKeyboardKey.arrowRight):()=>schedule(math.min(128.0,cutoff+1)),
    });
}

// Keep the complete diagnostic key in the same compact footprint. Unavailable
// markings have hollow swatches rather than disappearing and changing the
// fitted artwork. The endpoint preference remains visible but inactive when
// the overlay is off. The Help illustration uses these same controls.
class _ShadowControls extends StatelessWidget{
  final double cutoff;
  final bool overlay,endpoints,animate;
  final ValueChanged<double> onCutoff;
  final ValueChanged<bool> onOverlay;
  final ValueChanged<bool?> onEndpoints;
  const _ShadowControls({required this.cutoff,required this.overlay,required this.endpoints,
    required this.animate,required this.onCutoff,required this.onOverlay,required this.onEndpoints});
  Widget legend(BuildContext context,Color colour,String label,bool active)=>Row(children:[
    AnimatedContainer(key:ValueKey('shadow-legend-$label'),
      duration:animate?_motion(context,_Motion.fast):Duration.zero,curve:_Motion.settle,
      width:12,height:12,decoration:BoxDecoration(
        color:active?colour:Colors.transparent,shape:BoxShape.circle,
        border:Border.all(color:active?colour:_secondaryText.withAlpha(150)))),
    SizedBox(width:_desktop?_WinSpace.related:5),Expanded(child:Text(tr(label),style:_desktop?
      Theme.of(context).textTheme.bodySmall?.copyWith(color:highContrast?Theme.of(context).colorScheme.onSurface:
        Theme.of(context).colorScheme.onSurfaceVariant):TextStyle(color:_secondaryText))),
  ]);
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    if(_desktop)Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,
      spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[
        Text(tr('Shadow cutoff'),style:Theme.of(context).textTheme.titleSmall),
        Text('${cutoff.round()} / 255',textDirection:TextDirection.ltr,
          style:Theme.of(context).textTheme.bodyMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()])),
      ])
    else Row(children:[Expanded(child:Text(tr('Shadow cutoff'))),Text('${cutoff.round()} / 255')]),
    Slider(value:cutoff,min:16,max:128,divisions:112,onChanged:onCutoff),
    SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(tr('Show diagnostic overlay')),value:overlay,
      onChanged:onOverlay),
    if(_desktop)...[const Divider(height:1),const SizedBox(height:_WinSpace.related)],
    LayoutBuilder(builder:(context,box){
      final twoColumns=box.maxWidth>=300&&MediaQuery.textScalerOf(context).scale(14)<=19;
      final gap=_desktop?_WinSpace.related:12.0;
      final width=twoColumns?(box.maxWidth-gap)/2:box.maxWidth;
      return Wrap(spacing:gap,runSpacing:_desktop?_WinSpace.related:6,children:[
        for(final (colour,label,active) in [
          (const Color(0xff3286ff),'Shadow fallback',overlay),
          (const Color(0xffffce36),'Just above cutoff',overlay),
          (const Color(0xff35c979),catalogDisplayName('Dither','Adaptive'),overlay),
          (const Color(0xffef4444),'Black/white endpoints',overlay&&endpoints),
        ])SizedBox(width:width,child:legend(context,colour,label,active)),
      ]);
    }),
    if(_desktop)const SizedBox(height:_WinSpace.related),
    CheckboxListTile(contentPadding:EdgeInsets.zero,title:Text(tr('Mark black/white endpoints')),value:endpoints,
      onChanged:overlay?onEndpoints:null),
  ]);
}
