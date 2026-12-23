// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

class _HelpText {
  final String en;
  const _HelpText(this.en);
  String get current=>tr(en);
  Iterable<String> get searchable=>translationsOf(en);
}
class _HelpPanel {
  final _HelpText label;
  final IconData icon;
  final String art;
  const _HelpPanel(this.label,this.icon,this.art);
}
class _HelpStep {
  final _HelpText title,body;
  const _HelpStep(this.title,this.body);
}
// All installed languages remain searchable; normalise each immutable guide once.
final _helpSearchIndex=<String,String>{};
class _HelpGuide {
  final String id;
  final _HelpText title,summary,tip;
  final IconData icon;
  final List<_HelpPanel> panels;
  final List<_HelpStep> steps;
  final bool warning;
  const _HelpGuide(this.id,this.title,this.summary,this.icon,this.panels,this.steps,this.tip,
    {this.warning=false});
  bool matches(String query){
    final text=_helpSearchIndex.putIfAbsent(id,()=>normalizedLanguageSearch([
      ...title.searchable,...summary.searchable,...tip.searchable,
      for(final step in steps)...[...step.title.searchable,...step.body.searchable],
      for(final panel in panels)...panel.label.searchable,
    ].join(' ')));
    return normalizedLanguageSearch(query).split(RegExp(r'\s+')).every(text.contains);
  }
}
class _HelpGroup {
  final _HelpText title;
  final List<_HelpGuide> guides;
  const _HelpGroup(this.title,this.guides);
}

/// An offline article with native illustrations, real text, and reader
/// navigation within its category. No webview, assets or permissions needed.
class _HelpDocumentPage extends StatefulWidget{
  final _HelpGroup group;
  final int initial;
  const _HelpDocumentPage(this.group,this.initial);
  @override State<_HelpDocumentPage> createState()=>_HelpDocumentPageState();
}
class _HelpDocumentPageState extends State<_HelpDocumentPage>{
  late int position=widget.initial;
  final scroll=ScrollController(keepScrollOffset:false);
  @override void dispose(){scroll.dispose();super.dispose();}
  void go(int index){
    if(index<0||index>=widget.group.guides.length)return;
    setState(()=>position=index);
  }
  @override Widget build(BuildContext context){
    final guide=widget.group.guides[position],theme=Theme.of(context),text=theme.textTheme;
    final section=widget.group.title.current;
    return Scaffold(
      appBar:AppBar(title:Text(tr('Help'),maxLines:1,overflow:TextOverflow.ellipsis)),
      body:SafeArea(child:LayoutBuilder(builder:(ctx,box){
        final maxWidth=math.min(700.0,box.maxWidth);
        return KeyedSubtree(key:ValueKey(guide.id),child:ListView(key:const ValueKey('help-document-scroll'),controller:scroll,
          padding:EdgeInsets.fromLTRB(math.max(16.0,(box.maxWidth-maxWidth)/2+16),12,
            math.max(16.0,(box.maxWidth-maxWidth)/2+16),24),
          children:[
            Semantics(header:true,child:Text('$section · ${position+1}/${widget.group.guides.length}',
              style:text.bodySmall?.copyWith(color:theme.colorScheme.primary,fontWeight:FontWeight.w600))),
            const SizedBox(height:12),
            Semantics(header:true,child:Text(guide.title.current,key:ValueKey('help-title-${guide.id}'),
              style:text.headlineSmall)),
            const SizedBox(height:8),Text(guide.summary.current,style:text.bodyLarge),
            const SizedBox(height:18),
            _HelpVisual(guide.panels),
            const SizedBox(height:24),
            Semantics(header:true,child:Text(tr('Step by step'),style:text.titleLarge)),
            const SizedBox(height:12),
            for(int i=0;i<guide.steps.length;i++)...[
              _HelpStepRow(index:i+1,step:guide.steps[i]),
              if(i!=guide.steps.length-1)const SizedBox(height:18),
            ],
            const SizedBox(height:24),
            Container(padding:const EdgeInsets.all(14),
              decoration:BoxDecoration(color:surface,borderRadius:_panelRadius,
                border:Border.all(color:guide.warning?theme.colorScheme.error:_hairline)),
              child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Icon(guide.warning?Icons.info_outline:Icons.lightbulb_outline,
                  color:guide.warning?theme.colorScheme.error:theme.colorScheme.primary,size:23),
                const SizedBox(width:12),
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Semantics(header:true,child:Text(tr(guide.warning?'Important':'Good to know'),style:text.titleSmall)),
                  const SizedBox(height:5),Text(guide.tip.current,style:text.bodyMedium),
                ])),
              ])),
            const SizedBox(height:20),
            const Divider(),
            if(position+1<widget.group.guides.length)...[
              Text(tr('Next guide'),style:text.bodySmall),
              const SizedBox(height:4),
              ListTile(key:const ValueKey('help-next-guide'),contentPadding:EdgeInsets.zero,
                leading:Icon(widget.group.guides[position+1].icon,color:theme.colorScheme.primary),
                title:Text(widget.group.guides[position+1].title.current),
                trailing:const Icon(Icons.chevron_right),onTap:()=>go(position+1)),
            ],
            Wrap(spacing:8,runSpacing:4,children:[
              if(position>0)TextButton.icon(key:const ValueKey('help-previous-guide'),onPressed:()=>go(position-1),
                icon:const Icon(Icons.chevron_left),label:Text(tr('Previous guide'))),
              TextButton.icon(key:const ValueKey('help-contents'),onPressed:()=>Navigator.pop(context),
                icon:const Icon(Icons.list_alt_outlined),label:Text(tr('All help guides'))),
            ]),
          ]));
      })),
    );
  }
}

class _HelpStepRow extends StatelessWidget{
  final int index;
  final _HelpStep step;
  const _HelpStepRow({required this.index,required this.step});
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    return Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      ExcludeSemantics(child:Container(width:30,height:30,alignment:Alignment.center,
        decoration:BoxDecoration(color:_lilacWash,borderRadius:BorderRadius.circular(16),
          border:Border.all(color:_hairline)),
        child:Text('$index',textScaler:TextScaler.noScaling,
          style:theme.textTheme.titleSmall?.copyWith(color:_accentInk)))),
      const SizedBox(width:12),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Semantics(header:true,label:'$index. ${step.title.current}',excludeSemantics:true,
          child:Text(step.title.current,style:theme.textTheme.titleMedium)),
        const SizedBox(height:5),
        Text(step.body.current,style:theme.textTheme.bodyMedium?.copyWith(height:1.5)),
      ])),
    ]);
  }
}

/// Illustration cards adapt to narrow screens and text scaling. Their labels
/// are ordinary readable widgets rather than text painted into images.
class _HelpVisual extends StatelessWidget{
  final List<_HelpPanel> panels;
  const _HelpVisual(this.panels);
  @override Widget build(BuildContext context){
    final text=Theme.of(context).textTheme;
    return Column(key:const ValueKey('help-visual'),crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      LayoutBuilder(builder:(ctx,box){
        final scale=MediaQuery.textScalerOf(ctx).scale(14)/14;
        final columns=scale>1.45||box.maxWidth<240?1:
          panels.length==3&&box.maxWidth>=315&&scale<=1.15?3:2;
        const gap=8.0;
        final width=(box.maxWidth-gap*(columns-1))/columns;
        Widget card(_HelpPanel panel)=>Container(padding:const EdgeInsets.all(9),
          decoration:BoxDecoration(color:surface,borderRadius:_panelRadius,border:Border.all(color:_hairline)),
          child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            ExcludeSemantics(child:SizedBox(height:columns==1?118:108,
              child:panel.art=='icon'?Center(child:Icon(panel.icon,color:_accentInk,size:44)):
                CustomPaint(key:panel.art=='mosaic'?const ValueKey('help-art-mosaic'):null,
                  painter:_HelpArt(panel.art,Theme.of(context).colorScheme)))),
            const SizedBox(height:8),
            Text(panel.label.current,textAlign:TextAlign.center,style:text.titleSmall),
          ]));
        return Column(children:[
          for(int start=0;start<panels.length;start+=columns)...[
            if(start>0)const SizedBox(height:gap),
            if(columns==1)SizedBox(width:width,child:card(panels[start]))
            else IntrinsicHeight(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              for(int col=0;col<columns;col++)...[
                if(col>0)const SizedBox(width:gap),
                SizedBox(width:width,child:start+col<panels.length?card(panels[start+col]):null),
              ],
            ])),
          ],
        ]);
      }),
      const SizedBox(height:7),
      Text(tr('Illustrations are examples, not actual panel output.'),style:text.bodySmall),
    ]);
  }
}

/// Small, resolution-independent drawings. These are explanatory illustrations,
/// never colour-calibration targets or simulated panel measurements.
class _HelpArt extends CustomPainter{
  final String kind;
  final ColorScheme colors;
  const _HelpArt(this.kind,this.colors);
  Paint fill(Color c)=>Paint()..color=c;
  Paint line(Color c,[double w=1.5])=>Paint()..color=c..strokeWidth=w
    ..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
  RRect rounded(Rect rect,[double r=5])=>RRect.fromRectAndRadius(rect,Radius.circular(r));
  void plate(Canvas c,Rect r){
    c.drawRRect(rounded(r),fill(colors.surfaceContainerHighest));
    c.drawRRect(rounded(r),line(colors.outlineVariant));
  }
  void art(Canvas c,Rect r,{int variant=0}){
    // A synthetic mountain landscape, with deliberately simple colour regions.
    final palettes=[
      [const Color(0xff7298bc),const Color(0xfff9cf9a),const Color(0xff465d7d),const Color(0xff32736d)],
      [const Color(0xffac99c1),const Color(0xffffd8bd),const Color(0xff696288),const Color(0xff789b98)],
      [const Color(0xff8491f1),const Color(0xffffd18b),const Color(0xff4a4777),const Color(0xff2b8c74)],
      [const Color(0xff4d6280),const Color(0xffc69f73),const Color(0xff35465c),const Color(0xff285052)],
    ];
    final p=palettes[variant.clamp(0,3).toInt()];
    c.save();c.clipRRect(rounded(r,2));
    c.translate(r.left,r.top);c.scale(r.width/100,r.height/100);
    c.drawRect(const Rect.fromLTWH(0,0,100,100),Paint()..shader=
      LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[p[0],p[1]]).createShader(const Rect.fromLTWH(0,0,100,100)));
    c.drawCircle(const Offset(72,23),12,fill(p[1]));
    c.drawPath(Path()..moveTo(0,62)..lineTo(25,24)..lineTo(51,58)..lineTo(74,33)..lineTo(100,59)
      ..lineTo(100,100)..lineTo(0,100)..close(),fill(p[2]));
    c.drawPath(Path()..moveTo(0,80)..lineTo(31,51)..lineTo(62,75)..lineTo(90,52)..lineTo(100,68)
      ..lineTo(100,100)..lineTo(0,100)..close(),fill(p[3]));
    c.drawPath(Path()..moveTo(36,100)..lineTo(49,79)..lineTo(64,100)..close(),fill(p[1]));
    c.restore();
  }
  Rect portrait(Size size,{double fraction=.94}){
    final h=size.height*fraction,w=math.min(size.width*fraction,h*.75);
    return Rect.fromCenter(center:Offset(size.width/2,size.height/2),width:w,height:h);
  }
  void frame(Canvas c,Rect r,{String mode='normal',int variant=0}){
    c.drawRRect(rounded(r.inflate(2)),fill(colors.onSurface));
    c.save();c.clipRRect(rounded(r,3));c.drawRect(r,fill(Colors.black87));
    if(mode=='fit'){
      art(c,Rect.fromCenter(center:r.center,width:r.width,height:r.width/1.45),variant:variant);
    }else if(mode=='fill'){
      art(c,Rect.fromCenter(center:r.center,width:r.height*1.45,height:r.height),variant:variant);
    }else{art(c,r,variant:variant);}
    c.restore();
  }
  static const pigments=[Color(0xff151515),Color(0xfff6f4e9),Color(0xffd83b35),
    Color(0xffe5c63d),Color(0xff378752),Color(0xff3765ad)];
  void chart(Canvas c,Rect r){
    c.drawRRect(rounded(r,3),fill(const Color(0xfff6f4e9)));
    final pad=r.shortestSide*.16,area=r.deflate(pad);
    for(int y=0;y<5;y++)for(int x=0;x<6;x++){
      final w=area.width/6,h=area.height/5;
      final a=pigments[(x+y)%6],b=pigments[(x+2*y+1)%6];
      final patch=Rect.fromLTWH(area.left+x*w,area.top+y*h,w-1,h-1);
      c.drawRect(patch,fill(Color.lerp(a,b,y==0?0:.35)!));
    }
    final radius=math.max(2.0,pad*.29);
    for(final offset in [r.topLeft,r.topRight,r.bottomLeft,r.bottomRight]){
      final center=Offset(offset.dx<r.center.dx?offset.dx+pad*.5:offset.dx-pad*.5,
        offset.dy<r.center.dy?offset.dy+pad*.5:offset.dy-pad*.5);
      c.drawCircle(center,radius,fill(Colors.black));
      c.drawCircle(center,radius*.46,fill(Colors.white));
    }
    c.drawRRect(rounded(r,3),line(colors.outlineVariant,1));
  }
  void gallery(Canvas c,Rect r,{bool collage=false}){
    plate(c,r);
    final area=r.deflate(5);
    final columns=collage?2:3,rows=collage?2:2;
    final gap=3.0,w=(area.width-gap*(columns-1))/columns,h=(area.height-gap*(rows-1))/rows;
    for(int y=0;y<rows;y++)for(int x=0;x<columns;x++){
      art(c,Rect.fromLTWH(area.left+x*(w+gap),area.top+y*(h+gap),w,h),variant:(x+y*columns)%4);
    }
  }
  void dots(Canvas c,Rect r){
    plate(c,r);final area=r.deflate(4),n=16,w=area.width/n,h=area.height/n;
    const bayer=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5];
    for(int y=0;y<n;y++)for(int x=0;x<n;x++){
      final t=x/(n-1);
      final threshold=kind=='ordered'?(bayer[(y%4)*4+x%4]+.5)/16:
        ((x*37+y*67+x*y*11)%97+.5)/97;
      final white=kind=='solid'?t>=.5:t>=threshold;
      c.drawRect(Rect.fromLTWH(area.left+x*w,area.top+y*h,w+.15,h+.15),
        fill(white?pigments[1]:pigments[0]));
    }
  }
  @override void paint(Canvas c,Size size){
    final bounds=Rect.fromLTWH(2,2,size.width-4,size.height-4);
    switch(kind){
      case 'fit':case 'fill':
        frame(c,portrait(size),mode:kind);break;
      case 'art':case 'soft':case 'bright':case 'dark':
        frame(c,portrait(size),variant:kind=='soft'?1:kind=='bright'?2:kind=='dark'?3:0);break;
      case 'compare':
        final r=portrait(size);
        frame(c,r);
        c.save();c.clipRect(Rect.fromLTRB(r.center.dx,r.top,r.right,r.bottom));
        art(c,r,variant:2);c.restore();
        c.drawLine(Offset(r.center.dx,r.top),Offset(r.center.dx,r.bottom),line(Colors.white,2));
        c.drawCircle(r.center,6,fill(Colors.white));
        c.drawLine(r.center-const Offset(3,0),r.center+const Offset(3,0),line(Colors.black,1.4));break;
      case 'gallery':case 'collage':
        gallery(c,bounds,collage:kind=='collage');break;
      case 'solid':case 'ordered':case 'diffused':dots(c,bounds);break;
      case 'inks':
        plate(c,bounds);final area=bounds.deflate(5);
        final cols=2,w=area.width/cols,h=area.height/3;
        for(int i=0;i<pigments.length;i++){
          final rect=Rect.fromLTWH(area.left+(i%cols)*w+2,area.top+(i~/cols)*h+2,w-4,h-4);
          c.drawRRect(rounded(rect,3),fill(pigments[i]));c.drawRRect(rounded(rect,3),line(colors.outlineVariant,1));
        }
        break;
      case 'palette':
        final r=bounds.deflate(2),left=Rect.fromLTWH(r.left,r.top,r.width*.43,r.height);
        art(c,left,variant:2);
        final right=Rect.fromLTRB(r.left+r.width*.55,r.top,r.right,r.bottom);
        for(int y=0;y<12;y++)for(int x=0;x<6;x++){
          final w=right.width/6,h=right.height/12;
          c.drawRect(Rect.fromLTWH(right.left+x*w,right.top+y*h,w+.2,h+.2),
            fill(pigments[y<4?(x+y)%2==0?5:1:y<8?(x+y)%3==0?3:4:(x+y)%2==0?0:4]));
        }
        c.drawLine(Offset(left.right+2,r.center.dy),Offset(right.left-2,r.center.dy),line(colors.primary,2));break;
      case 'chart':case 'camera':
        final r=portrait(size,fraction:kind=='camera' ? .72 : .94);chart(c,r);
        if(kind=='camera'){
          final outer=r.inflate(6),p=line(colors.primary,2.5);
          for(final corner in [outer.topLeft,outer.topRight,outer.bottomLeft,outer.bottomRight]){
            final dx=corner.dx<outer.center.dx?10.0:-10.0,dy=corner.dy<outer.center.dy?10.0:-10.0;
            c.drawLine(corner,corner+Offset(dx,0),p);c.drawLine(corner,corner+Offset(0,dy),p);
          }
        }
        break;
      case 'mosaic':
        // Static, generic example using the real ten-by-ten layout.
        // Never render a private image or require an active transfer.
        final r=portrait(size,fraction:.90);
        c.drawRRect(rounded(r.inflate(2)),fill(colors.onSurface));
        c.drawRect(r,fill(MosaicTilePainter.paper));
        final gap=math.min(.55,r.width/50);
        for(int i=0;i<100;i++){
          final cell=MosaicPlan.cells[i],tile=MosaicPlan.tile(r,cell).deflate(gap);
          if(i<42)c.drawRect(tile,fill(MosaicTilePainter.inks[cell]));
          else c.drawRect(tile,line(const Color(0xff463853),.4));
        }
        // Two illustrative incoming butterflies. The real motion is
        // intentionally not played in the Help illustrations.
        for(final entry in [(r.centerLeft-const Offset(10,10),.7),
                            (r.centerRight+const Offset(10,20),-.6)]){
          c.save();c.translate(entry.$1.dx,entry.$1.dy);c.rotate(entry.$2);
          for(final sign in [-1.0,1.0]){
            c.drawPath(Path()..moveTo(0,0)..quadraticBezierTo(sign*3,-10,sign*8,-6)
              ..quadraticBezierTo(sign*11,1,0,0)..close(),fill(const Color(0xffc9a6fb)));
            c.drawPath(Path()..moveTo(0,0)..quadraticBezierTo(sign*10,2,sign*6,7)
              ..quadraticBezierTo(sign*1,8,0,0)..close(),fill(const Color(0xff9575cd)));
          }
          c.drawLine(const Offset(0,-5),const Offset(0,5),line(const Color(0xffeadbff),1.2));
          c.restore();
        }
        break;
      case 'tap':case 'transfer':
        final h=math.min(bounds.height*.86,bounds.width*1.02),w=h*.75;
        final r=Rect.fromLTWH(bounds.right-w,bounds.center.dy-h/2,w,h);
        frame(c,r);
        final ph=math.min(h*.64,bounds.width*.55),pw=ph*.56;
        final phone=Rect.fromLTWH(bounds.left,kind=='tap'?r.top+5:r.center.dy-ph/2,pw,ph);
        c.drawRRect(rounded(phone,5),fill(colors.onSurface));
        c.drawRRect(rounded(phone.deflate(3),3),fill(colors.surfaceContainerHighest));
        c.drawCircle(Offset(phone.center.dx,phone.bottom-5),1.5,fill(colors.outline));
        if(kind=='tap'){
          final point=Offset(r.left+4,r.top+4);
          for(int i=1;i<=3;i++)c.drawCircle(point,3.0+i*3,line(colors.primary.withOpacity(.7),1.2));
        }else{
          c.drawRRect(rounded(r.inflate(3),4),line(colors.primary,3));
          final y=r.center.dy;
          c.drawLine(Offset(phone.right+1,y),Offset(r.left-2,y),line(colors.primary,2));
          if(r.left-phone.right>7){
            c.drawLine(Offset(r.left-7,y-4),Offset(r.left-2,y),line(colors.primary,2));
            c.drawLine(Offset(r.left-7,y+4),Offset(r.left-2,y),line(colors.primary,2));
          }
        }
        break;
      case 'page':
        final r=portrait(size);c.drawRRect(rounded(r,3),fill(const Color(0xfff6f4e9)));
        final a=r.deflate(7);
        for(int i=0;i<13;i++){
          final y=a.top+4+i*a.height/14;
          c.drawLine(Offset(a.left,y),Offset(i%5==4?a.right-8:a.right,y),line(const Color(0xff484746),i==0?2.3:1.4));
        }
        c.drawRRect(rounded(r,3),line(colors.outlineVariant));break;
    }
  }
  @override bool shouldRepaint(covariant _HelpArt old)=>old.kind!=kind||old.colors!=colors;
}
