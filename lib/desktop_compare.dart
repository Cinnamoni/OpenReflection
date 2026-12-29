// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

// Comparison coordinates are expressed as fractions of the native crop.
// Both panes use the same centre and physical-pixel magnification.
class _DesktopCompareGeometry {
  final Size viewport;
  final double dpr;
  final double? magnification;
  final Offset center;
  const _DesktopCompareGeometry(this.viewport,this.dpr,this.magnification,this.center);
  double get scale=>magnification??math.min(viewport.width*dpr/1200,viewport.height*dpr/1600);
  Size get imageSize=>Size(1200*scale/dpr,1600*scale/dpr);
  double _bound(double value,double available,double extent){
    if(extent<=available||extent<=0)return .5;
    final margin=available/(2*extent);
    return value.clamp(margin,1-margin).toDouble();
  }
  Offset get boundedCenter=>Offset(
    _bound(center.dx,viewport.width,imageSize.width),
    _bound(center.dy,viewport.height,imageSize.height));
  Rect get rect{
    final c=boundedCenter,s=imageSize;
    return Rect.fromLTWH(viewport.width/2-c.dx*s.width,viewport.height/2-c.dy*s.height,s.width,s.height);
  }
  Offset pointAt(Offset p){
    final r=rect;
    return Offset((p.dx-r.left)/r.width,(p.dy-r.top)/r.height);
  }
  Offset centerFor(Offset point,Offset position){
    final s=imageSize;
    return Offset(point.dx-(position.dx-viewport.width/2)/s.width,
      point.dy-(position.dy-viewport.height/2)/s.height);
  }
}

enum _DesktopCompareMode {sideBySide,stacked,splitLeftRight,splitTopBottom}

class _DesktopOriginalCompare extends StatefulWidget {
  final Uint8List original,rendered;
  const _DesktopOriginalCompare(this.original,this.rendered);
  @override State<_DesktopOriginalCompare> createState()=>_DesktopOriginalCompareState();
}

class _DesktopOriginalCompareState extends State<_DesktopOriginalCompare> {
  static const presets=[10,25,50,75,100,150,200,300,400];
  static const modeLabels=['Side by side','Stacked','Split left / right','Split top / bottom'];
  final modes=_DesktopCompareMode.values;
  _DesktopCompareMode mode=_DesktopCompareMode.sideBySide;
  double? magnification;
  Offset center=const Offset(.5,.5);
  double divider=.5,gestureScale=1;
  Offset gestureAnchor=Offset.zero,tap=Offset.zero;
  bool get splitMode=>mode==_DesktopCompareMode.splitLeftRight||mode==_DesktopCompareMode.splitTopBottom;
  bool get vertical=>mode==_DesktopCompareMode.stacked||mode==_DesktopCompareMode.splitTopBottom;

  void setZoom(double? value)=>setState((){
    magnification=value;
    if(value==null)center=const Offset(.5,.5);
  });
  void zoomAt(_DesktopCompareGeometry geometry,double next,Offset position,Offset anchor){
    final updated=_DesktopCompareGeometry(geometry.viewport,geometry.dpr,next,geometry.boundedCenter);
    final wanted=updated.centerFor(anchor,position);
    setState((){
      magnification=next;
      center=_DesktopCompareGeometry(geometry.viewport,geometry.dpr,next,wanted).boundedCenter;
    });
  }
  Widget image(Uint8List bytes,String key,Rect rect)=>Positioned.fromRect(
    rect:rect,child:Image.memory(bytes,key:ValueKey(key),fit:BoxFit.fill,
      filterQuality:FilterQuality.none,
      errorBuilder:(_,__,___)=>Center(child:Text(tr('Preview unavailable')))));
  Widget label(String value)=>IgnorePointer(child:DecoratedBox(
    decoration:BoxDecoration(color:Colors.black87,borderRadius:BorderRadius.circular(5)),
    child:Padding(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),
      child:Text(tr(value),style:const TextStyle(color:Colors.white)))));
  Widget pane({required bool original,required bool overlay})=>LayoutBuilder(builder:(context,box){
    final size=box.biggest;
    if(size.width<=0||size.height<=0)return const SizedBox.shrink();
    final geometry=_DesktopCompareGeometry(size,MediaQuery.devicePixelRatioOf(context),magnification,center);
    final rect=geometry.rect;
    Widget art=Stack(fit:StackFit.expand,children:[
      ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerLowest),
      if(!overlay)image(original?widget.original:widget.rendered,
        original?'compare-original-image':'compare-rendered-image',rect)
      else ...[
        image(widget.rendered,'compare-rendered-image',rect),
        ClipRect(clipper:_DesktopCompareClip(divider,vertical),child:Stack(fit:StackFit.expand,children:[
          image(widget.original,'compare-original-image',rect),
        ])),
      ],
    ]);
    return ClipRect(child:Stack(fit:StackFit.expand,children:[
      Listener(
        onPointerSignal:(event){
          if(event is! PointerScrollEvent||event.scrollDelta.dy==0)return;
          GestureBinding.instance.pointerSignalResolver.register(event,(_){
            final next=(geometry.scale*math.exp(-event.scrollDelta.dy*.0018)).clamp(.1,4.0).toDouble();
            zoomAt(geometry,next,event.localPosition,geometry.pointAt(event.localPosition));
          });
        },
        child:GestureDetector(
          key:ValueKey(original?'compare-original-pane':'compare-rendered-pane'),
          behavior:HitTestBehavior.opaque,
          onDoubleTapDown:(d)=>tap=d.localPosition,
          onDoubleTap:(){
            if(magnification==1){setZoom(null);return;}
            zoomAt(geometry,1,tap,geometry.pointAt(tap));
          },
          onScaleStart:(s){
            gestureAnchor=geometry.pointAt(s.localFocalPoint);gestureScale=geometry.scale;
          },
          onScaleUpdate:(s){
            if(magnification==null&&s.scale==1)return;
            final next=(gestureScale*s.scale).clamp(.1,4.0).toDouble();
            zoomAt(geometry,next,s.localFocalPoint,gestureAnchor);
          },
          child:art)),
      Positioned(top:8,left:8,child:label(original?'Original':'Rendered')),
      if(overlay)...[
        Positioned(top:vertical?null:8,bottom:vertical?8:null,right:8,child:label('Rendered')),
        Positioned(left:vertical?0:divider*size.width-12,right:vertical?0:null,
          top:vertical?divider*size.height-12:0,bottom:vertical?null:0,
          width:vertical?null:24,height:vertical?24:null,
          child:GestureDetector(behavior:HitTestBehavior.opaque,
            onHorizontalDragUpdate:vertical?null:(d)=>setState(()=>divider=(divider+d.delta.dx/size.width).clamp(.02,.98).toDouble()),
            onVerticalDragUpdate:vertical?(d)=>setState(()=>divider=(divider+d.delta.dy/size.height).clamp(.02,.98).toDouble()):null,
            child:Stack(alignment:Alignment.center,children:[
              Container(width:vertical?null:2,height:vertical?2:null,color:Colors.white),
              CircleAvatar(radius:12,backgroundColor:Theme.of(context).colorScheme.primary,
                child:Icon(vertical?Icons.swap_vert:Icons.swap_horiz,size:16,
                  color:Theme.of(context).colorScheme.onPrimary)),
            ]))),
      ],
    ]));
  });

  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(tr('Compare'))),
    body:SafeArea(child:Column(children:[
      Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:4),
        child:Wrap(alignment:WrapAlignment.center,crossAxisAlignment:WrapCrossAlignment.center,
          spacing:8,runSpacing:4,children:[
          PopupMenuButton<_DesktopCompareMode>(key:const ValueKey('compare-mode'),
            tooltip:'Comparison layout',initialValue:mode,
            onSelected:(value)=>setState((){mode=value;divider=.5;}),
            itemBuilder:(_)=>[for(final value in modes)
              PopupMenuItem(value:value,child:Text(modeLabels[value.index]))],
            child:Padding(padding:const EdgeInsets.all(8),
              child:Row(mainAxisSize:MainAxisSize.min,children:[
                const Icon(Icons.view_column_outlined),const SizedBox(width:8),
                Text(modeLabels[mode.index]),const Icon(Icons.arrow_drop_down)]))),
          PopupMenuButton<int>(key:const ValueKey('compare-zoom'),
            tooltip:'Zoom presets',onSelected:(value)=>setZoom(value==0?null:value/100),
            itemBuilder:(_)=>[const PopupMenuItem(value:0,child:Text('Fit')),
              for(final percent in presets)PopupMenuItem(value:percent,child:Text('$percent%'))],
            child:Padding(padding:const EdgeInsets.all(8),child:Row(mainAxisSize:MainAxisSize.min,children:[
              Text(magnification==null?'Fit':'${(magnification!*100).round()}%'),const Icon(Icons.arrow_drop_down)]))),
          TextButton(key:const ValueKey('compare-fit'),onPressed:()=>setZoom(null),child:const Text('Fit')),
          TextButton(key:const ValueKey('compare-100'),onPressed:()=>setZoom(1),child:const Text('100%')),
        ])),
      Expanded(child:Padding(padding:const EdgeInsets.all(8),child:splitMode?
        pane(original:true,overlay:true):Flex(direction:vertical?Axis.vertical:Axis.horizontal,children:[
          Expanded(child:pane(original:true,overlay:false)),
          const SizedBox(width:8,height:8),
          Expanded(child:pane(original:false,overlay:false)),
        ]))),
      Padding(padding:const EdgeInsets.fromLTRB(12,2,12,8),
        child:Text('Scroll to zoom · Drag either view to pan · Double-click for 100%',
          textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall)),
    ])));
}

class _DesktopCompareClip extends CustomClipper<Rect> {
  final double fraction;
  final bool vertical;
  const _DesktopCompareClip(this.fraction,this.vertical);
  @override Rect getClip(Size size)=>Rect.fromLTWH(0,0,
    vertical?size.width:size.width*fraction,vertical?size.height*fraction:size.height);
  @override bool shouldReclip(covariant _DesktopCompareClip oldClipper)=>
    fraction!=oldClipper.fraction||vertical!=oldClipper.vertical;
}
