part of 'main.dart';

const _styles=['Grid','Columns','Cover','Offset','Mosaic','Cascade','Triptych','Film','Pinned','Hanging','Scatter'];
const _papers=['Porcelain','Ink','Sand','Lilac','Sage','Cork'];
const _colors=[0xfffaf9f5,0xff20212a,0xffe6dbc7,0xffdfd4ee,0xffc5d4ca,0xffb88961];
const _page=Size(1200,1600);
const _zero=Offset.zero;
Offset _turn(Offset p,double a)=>Offset(p.dx*math.cos(a)-p.dy*math.sin(a),p.dx*math.sin(a)+p.dy*math.cos(a));

class CollagePrint {
  final Rect frame;
  final double angle;
  final int style;
  CollagePrint(this.frame,this.style,[this.angle=0]);
  double get edge=>style>=7?frame.shortestSide*.062:0;
  Rect get photo=>Rect.fromLTRB(frame.left+edge,frame.top+edge,
    frame.right-edge,frame.bottom-edge*(style>=8?2.75:1));
  Offset local(Offset point)=>frame.center+_turn(point-frame.center,-angle);
}

// All layouts use 1200 × 1600 coordinates. The seed changes only the board
// arrangement. Dragging or changing paper cannot shuffle a user's pictures.
List<CollagePrint> collagePlan(int count,int style,double margin,double gap,int seed,{Size canvas=_page}){
  final cells=<Rect>[];
  final page=(Offset.zero&canvas).deflate(margin);
  void strips(Rect area,int n,{bool vertical=false,bool varied=false}){
    final units=[for(int i=0;i<n;i++)varied?(i.isEven?1.22:.88):1.0];
    final total=units.fold<double>(0,(a,b)=>a+b);
    final length=((vertical?area.height:area.width)-gap*(n-1))/total;
    double start=vertical?area.top:area.left;
    for(final unit in units){
      final span=unit*length;
      cells.add(vertical?Rect.fromLTWH(area.left,start,area.width,span):
        Rect.fromLTWH(start,area.top,span,area.height));
      start+=span+gap;
    }
  }
  void grid(Rect area,int n,{bool columns=false,bool stagger=false,int? rows}){
    final length=columns?area.width:area.height;
    final cross=columns?area.height:area.width;
    final lines=(rows??math.sqrt(n*length/cross).round()).clamp(1,n).toInt();
    final span=(length-gap*(lines-1))/lines;
    for(int i=0;i<lines;i++){
      final k=n~/lines+(i<n%lines?1:0);
      final pos=i*(span+gap);
      final lane=columns?Rect.fromLTWH(area.left+pos,area.top,span,area.height):
        Rect.fromLTWH(area.left,area.top+pos,area.width,span);
      final begin=cells.length;
      strips(lane,k,vertical:columns,varied:stagger);
      if(stagger&&i.isOdd){
        for(int j=begin;j<cells.length;j++){
          final r=cells[j];
          cells[j]=columns?r.shift(Offset(0,2*(area.center.dy-r.center.dy))):
            r.shift(Offset(2*(area.center.dx-r.center.dx),0));
        }
      }
    }
  }
  switch(style){
    case 0:grid(page,count);break;
    case 1:grid(page,count,columns:true,rows:count<=5?2:3);break;
    case 2:
      final top=(page.height-gap)*(count==2? 0.61:count<6? 0.53:.39);
      cells.add(Rect.fromLTWH(page.left,page.top,page.width,top));
      grid(Rect.fromLTRB(page.left,page.top+top+gap,page.right,page.bottom),count-1);
      break;
    case 3:
      final left=(page.width-gap)*(count>6? 0.45:.60);
      final first=count<5?1:count<9?2:3;
      strips(Rect.fromLTWH(page.left,page.top,left,page.height),first,vertical:true);
      grid(Rect.fromLTRB(page.left+left+gap,page.top,page.right,page.bottom),count-first);
      break;
    case 4:
      void split(Rect r,int n,int depth){
        if(n==1){cells.add(r);return;}
        final lead=n==3?1:(n/2).floor();
        final ratio=n==3? 0.54:depth.isEven? 0.56:.43;
        if(r.width>r.height){
          final d=r.left+(r.width-gap)*ratio;
          split(Rect.fromLTRB(r.left,r.top,d,r.bottom),lead,depth+1);
          split(Rect.fromLTRB(d+gap,r.top,r.right,r.bottom),n-lead,depth+1);
        }else{
          final d=r.top+(r.height-gap)*ratio;
          split(Rect.fromLTRB(r.left,r.top,r.right,d),lead,depth+1);
          split(Rect.fromLTRB(r.left,d+gap,r.right,r.bottom),n-lead,depth+1);
        }
      }
      split(page,count,0);break;
    case 5:grid(page,count,columns:true,stagger:true,rows:count==2?1:count<8?2:3);break;
    case 6:
      if(count<3){strips(page,count,vertical:true);break;}
      final top=(page.height-2*gap)*.29;
      final n=count~/3;
      strips(Rect.fromLTWH(page.left,page.top,page.width,top),n);
      grid(Rect.fromLTRB(page.left,page.top+top+gap,page.right,page.bottom-top-gap),count-2*n,rows:count<8?1:2);
      strips(Rect.fromLTWH(page.left,page.bottom-top,page.width,top),n);
      break;
    case 7:grid(page,count,rows:count<=3?count:count<7?3:4);break;
    default:grid(page,count);break;
  }
  final rng=math.Random(719+seed*391+style);
  double random()=>rng.nextDouble()*2-1;
  return [for(final r in cells)() {
    if(style<8)return CollagePrint(r,style);
    final scatter=style==10,hanging=style==9;
    final angle=random()*(scatter? 0.21:hanging? 0.065:.105);
    final padding=hanging?34.0:12.0;
    final span=math.min(r.width,(r.height-padding)*.90);
    final width=span*(scatter?1.05+random()*.075:.90);
    final center=r.center+Offset(random()*(scatter? 0.14:.035)*span,
      hanging?14:random()*(scatter? 0.105:.045)*span);
    final allowed=math.min((canvas.width-24)/(math.cos(angle)+math.sin(angle).abs()/.9),
      (canvas.height-24)/(math.cos(angle)/.9+math.sin(angle).abs()));
    final w=math.min(width,allowed),h=w/.90;
    final x=(math.cos(angle)*w+math.sin(angle).abs()*h)/2+10;
    final y=(math.cos(angle)*h+math.sin(angle).abs()*w)/2+10;
    return CollagePrint(Rect.fromCenter(center:Offset(center.dx.clamp(x,canvas.width-x).toDouble(),
      center.dy.clamp(y,canvas.height-y).toDouble()),width:w,height:h),style,angle);
  }()];
}

// A mask represents the photos already placed. At most 4096 masks per
// template. Ties retain the user's original ordering.
({int style,List<int> order,double visible}) smartCollage(List<Size> photos,
    {Size canvas=_page,double margin=42,double gap=20,List<double>? zoom}){
  final n=photos.length;
  if(n<2||n>12)throw ArgumentError.value(n);
  final end=(1<<n)-1;
  var best=(style:0,order:<int>[],visible:-1.0);
  for(int style=0;style<8;style++){
    final frames=collagePlan(n,style,margin,gap,0,canvas:canvas);
    final scores=[for(final frame in frames)[for(int p=0;p<n;p++)(){
      final ratio=photos[p].aspectRatio/frame.photo.size.aspectRatio;
      final z=zoom?[p]??1;
      return math.min(ratio,1/ratio)/(z*z);
    }()]];
    final dp=List.filled(end+1,0.0),choice=List.filled(end,-1);
    for(int mask=end-1;mask>=0;mask--){
      int row=0;
      for(int bits=mask;bits!=0;bits&=bits-1){row++;}
      for(int p=0;p<n;p++){
        final bit=1<<p;
        if((mask&bit)!=0)continue;
        final score=scores[row][p]+dp[mask|bit];
        if(choice[mask]<0||score>dp[mask]+1e-9){
          dp[mask]=score;choice[mask]=p;
        }
      }
    }
    if(dp[0]/n>best.visible+1e-9){
      final order=<int>[];
      for(int mask=0;mask!=end;mask|=1<<choice[mask]){order.add(choice[mask]);}
      best=(style:style,order:order,visible:dp[0]/n);
    }
  }
  return best;
}

// Move every coincident edge together. Keep the original gutter and
// prevent a junction from sliding past an unrelated tile.
class CollageDivider{
  final List<Rect> source;
  final bool vertical;
  final double position,gap;
  final Offset handle;
  CollageDivider(this.source,this.vertical,this.position,this.gap,this.handle);
  double start(Rect r)=>vertical?r.left:r.top;
  double end(Rect r)=>vertical?r.right:r.bottom;
  bool before(Rect r)=>(end(r)+gap/2-position).abs()<.01;
  bool after(Rect r)=>(start(r)-gap/2-position).abs()<.01;
  double get low=>source.where(before).map((r)=>start(r)+gap/2+math.min(96.0,end(r)-start(r))).reduce(math.max);
  double get high=>source.where(after).map((r)=>end(r)-gap/2-math.min(96.0,end(r)-start(r))).reduce(math.min);
  List<Rect> move(double value,Size canvas){
    final centre=vertical?canvas.width/2:canvas.height/2;
    if((value-centre).abs()<12)value=centre;
    final d=value.clamp(low,high)-position;
    return [for(final r in source)Rect.fromLTRB(
      r.left+(vertical&&after(r)?d:0),r.top+(!vertical&&after(r)?d:0),
      r.right+(vertical&&before(r)?d:0),r.bottom+(!vertical&&before(r)?d:0))];
  }
}

List<CollageDivider> collageDividers(List<Rect> rects,double gap){
  final out=<CollageDivider>[];
  for(final v in [true,false]){
    for(final r in rects){
      final pos=(v?r.right:r.bottom)+gap/2;
      if(out.any((d)=>d.vertical==v&&(d.position-pos).abs()<.01))continue;
      final edge=CollageDivider(rects,v,pos,gap,v?Offset(pos,r.center.dy):Offset(r.center.dx,pos));
      if(!rects.any(edge.after)||edge.high-edge.low<1)continue;
      // Only expose complete seams, never a T junction with unmatched edges.
      bool safe=true;
      for(final a in rects.where((r)=>edge.before(r)||edge.after(r))){
        for(final b in rects){
          if(a==b)continue;
          final overlap=v?math.min(a.bottom,b.bottom)-math.max(a.top,b.top):
            math.min(a.right,b.right)-math.max(a.left,b.left);
          if(overlap<=.01)continue;
          if(edge.before(a)&&edge.start(b)>edge.end(a)-.01&&!edge.after(b)&&edge.start(b)<edge.high+gap/2-.01)safe=false;
          if(edge.after(a)&&edge.end(b)<edge.start(a)+.01&&!edge.before(b)&&edge.end(b)>edge.low-gap/2+.01)safe=false;
        }
      }
      if(safe)out.add(edge);
    }
  }
  return out;
}

Future<_Photo> _snapshotPhoto(ui.Image thumb,Uint8List bytes,[Size? size])async{
  try{
    final source=await CollageSource.snapshot(bytes);
    return _Photo(null,size??Size(thumb.width.toDouble(),thumb.height.toDouble()),thumb,proof:source);
  }catch(_){thumb.dispose();rethrow;}
}

class _Photo {
  final int? id;
  final CollageSource? proof;
  final Size size;
  final ui.Image thumb;
  double zoom=1;
  Offset focus=const Offset(.5,.5);
  _Photo(this.id,this.size,this.thumb,{this.proof});
  String caption='';
  double border=0;
  int borderColour=0xffffffff;
  double? corners;
  bool? shadow;
  double brightness=0,contrast=0,saturation=0;
  int turns=0;
  bool mirror=false;
  Size get oriented=>turns.isOdd?size.flipped:size;
  Offset sourceDelta(Offset d)=>_turn(Offset(mirror?-d.dx:d.dx,d.dy),-turns*math.pi/2);
  ColorFilter? get filter{
    if(brightness==0&&contrast==0&&saturation==0)return null;
    final gain=1+contrast,amount=gain*(1+saturation),offset=brightness*128+128*(1-gain);
    final a=(gain-amount)*.2126,b=(gain-amount)*.7152,c=(gain-amount)*.0722;
    return ColorFilter.matrix([a+amount,b,c,0,offset,a,b+amount,c,0,offset,a,b,c+amount,0,offset,0,0,0,1,0]);
  }
  _Photo copy()=>_Photo(id,size,thumb,proof:proof)..zoom=zoom..focus=focus
    ..caption=caption..border=border..borderColour=borderColour..corners=corners..shadow=shadow
    ..brightness=brightness..contrast=contrast..saturation=saturation..turns=turns..mirror=mirror;
  double scale(Rect rect)=>math.max(rect.width/oriented.width,rect.height/oriented.height)*zoom;
  // Normalized crop centre follows the photo across template and order changes.
  Rect crop(Rect rect){
    final s=scale(rect);
    final w=math.min(1.0,(turns.isOdd?rect.height:rect.width)/(size.width*s));
    final h=math.min(1.0,(turns.isOdd?rect.width:rect.height)/(size.height*s));
    return Rect.fromLTWH((focus.dx-w/2).clamp(0.0,1-w).toDouble(),
      (focus.dy-h/2).clamp(0.0,1-h).toDouble(),w,h);
  }
  void reset(){zoom=1;focus=const Offset(.5,.5);}
}

// History shares a document identity across edits. Opening a different
// board starts a new identity, while Save as retargets the current one.
class _CollageIdentity { String? id,name; }
class _Collage {
  _CollageIdentity document=_CollageIdentity();
  String? get savedId=>document.id;
  String? get savedName=>document.name;
  set savedId(String? value)=>document.id=value;
  set savedName(String? value)=>document.name=value;
  final photos=<_Photo>[];
  int style=0,paper=0,seed=0;
  double margin=42,gap=20,radius=12;
  int get count=>photos.isEmpty?5:photos.length;
  String title='',date='',location='';
  double fontSize=36;
  bool blur=false;
  int? background;
  int backdrop=0;
  bool landscape=false;
  Size get canvas=>landscape?const Size(1600,1200):_page;
  List<Rect>? custom;
  List<CollagePrint> plan(int layout)=>layout==style&&custom?.length==count?
    [for(final rect in custom!)CollagePrint(rect,layout)]:collagePlan(count,layout,margin,gap,seed,canvas:canvas);
  List<CollagePrint> get frames=>plan(style);
  void copyFrom(_Collage other){
    document=other.document;
    title=other.title;date=other.date;location=other.location;fontSize=other.fontSize;
    blur=other.blur;background=other.background;backdrop=other.backdrop;
    custom=other.custom;style=other.style;paper=other.paper;seed=other.seed;landscape=other.landscape;
    margin=other.margin;gap=other.gap;radius=other.radius;
    photos..clear()..addAll(other.photos.map((p)=>p.copy()));
  }
}

class _BoardPainter extends CustomPainter{
  final _Collage model;
  final int selected;
  final int? sample;
  final List<ui.Image>? full;
  _BoardPainter(this.model,{this.selected=-1,this.sample,this.full});
  @override bool shouldRepaint(_BoardPainter old)=>true;
  @override void paint(Canvas c,Size size){
    final style=sample??model.style;
    final frames=model.plan(style),canvas=model.canvas;
    final miniature=sample!=null;
    final pen=Paint()..isAntiAlias=true;
    void fill(Rect r,Color color)=>c.drawRect(r,pen..color=color);
    c.save();
    c.scale(size.width/canvas.width,size.height/canvas.height);
    c.clipRect(_zero&canvas);
    fill(_zero&canvas,Color(model.background??_colors[model.paper]));
    void label(String text,Rect area,double size,{bool bottom=false}){
      if(text.trim().isEmpty||area.width<12||area.height<12)return;
      final font=math.min(size,area.height*.22);
      final painter=TextPainter(text:TextSpan(text:text.trim(),style:TextStyle(
        fontSize:font,fontWeight:FontWeight.bold,color:const Color(0xff000000))),
        textDirection:RegExp(r'[\u0590-\u08ff]').hasMatch(text)?TextDirection.rtl:TextDirection.ltr,
        textAlign:TextAlign.center,maxLines:1,ellipsis:'…')..layout(maxWidth:area.width-10);
      final height=painter.height+font*.36;
      final band=Rect.fromLTWH(area.left,bottom?area.bottom-height:area.top,area.width,height);
      fill(band,const Color(0xffffffff));
      painter.paint(c,band.center-Offset(painter.width/2,painter.height/2));
      painter.dispose();
    }
    if(model.blur&&model.photos.isNotEmpty){
      final image=model.photos[model.backdrop.clamp(0,model.photos.length-1)].thumb;
      final size=Size(image.width.toDouble(),image.height.toDouble());
      final src=Alignment.center.inscribe(applyBoxFit(BoxFit.cover,size,canvas).source,_zero&size);
      c.drawImageRect(image,src,_zero&canvas,Paint()..imageFilter=ui.ImageFilter.blur(
        sigmaX:24,sigmaY:24,tileMode:TileMode.clamp));
    }

    if(model.paper==5&&!miniature&&model.background==null&&!model.blur){
      final rng=math.Random(437);
      for(int i=0;i<6200;i++){
        c.drawCircle(Offset(rng.nextDouble()*canvas.width,rng.nextDouble()*canvas.height),1+rng.nextDouble()*2,
          pen..color=i.isEven?const Color(0x30fff3d0):const Color(0x30563221));
      }
    }
    if(style==9){
      for(final top in model.plan(0).map((r)=>r.frame.top).toSet()){
        final y=top+8;
        c.drawPath(Path()..moveTo(0,y)..quadraticBezierTo(canvas.width/2,y+36,canvas.width,y),
          Paint()..color=const Color(0xff705139)..style=PaintingStyle.stroke..strokeWidth=6);
      }
    }
    for(int i=0;i<frames.length;i++){
      final tile=frames[i],r=tile.frame,inner=tile.photo;
      c.save();c.translate(r.center.dx,r.center.dy);c.rotate(tile.angle);c.translate(-r.center.dx,-r.center.dy);
      final decor=model.photos.isEmpty?null:model.photos[i];
      final corner=Radius.circular(math.min(decor?.corners??model.radius,style>=7?tile.edge*.38:inner.shortestSide*.30));
      final card=RRect.fromRectAndRadius(r,corner);
      if(!miniature&&(decor?.shadow??style>=7))c.drawRRect(card.shift(const Offset(3,8)),Paint()
          ..color=const Color(0x58000000)..maskFilter=const MaskFilter.blur(BlurStyle.normal,7));
      if(style>=7){
        c.drawRRect(card,pen..color=style==7?const Color(0xff17171b):const Color(0xfffffdf6));
        if(style==7){
          final d=tile.edge*.54;
          for(double x=r.left+tile.edge;x<r.right-tile.edge;x+=d*2.3){
            for(final y in [r.top+tile.edge*.5,r.bottom-tile.edge*.5]){
              fill(Rect.fromCenter(center:Offset(x,y),width:d,height:d*.78),const Color(0xffece7df));
            }
          }
        }
      }
      final clip=RRect.fromRectAndRadius(inner,corner);
      c.save();c.clipRRect(clip);
      if(model.photos.isEmpty){
        final shades=[0xff645189,0xffe3b693,0xffc9b2ea,0xff344961,0xff87b4b2];
        fill(inner,Color(shades[i%5]));
        c.drawCircle(inner.topLeft+Offset(inner.width*.68,inner.height*.32),inner.shortestSide*.135,
          pen..color=const Color(0xaafff8dd));
        c.drawPath(Path()..moveTo(inner.left,inner.bottom)..lineTo(inner.left+inner.width*.30,inner.top+inner.height*.46)
          ..lineTo(inner.right,inner.bottom)..close(),pen..color=const Color(0x5530294f));
      }else{
        final photo=model.photos[i],image=full?[i]??photo.thumb;
        final crop=full==null||photo.proof!=null?photo.crop(inner):const Rect.fromLTWH(0,0,1,1);
        final src=Rect.fromLTRB(crop.left*image.width,crop.top*image.height,crop.right*image.width,crop.bottom*image.height);
        c.translate(inner.center.dx,inner.center.dy);
        if(photo.mirror)c.scale(-1,1);
        c.rotate(photo.turns*math.pi/2);
        final dest=Rect.fromCenter(center:Offset.zero,width:photo.turns.isOdd?inner.height:inner.width,
          height:photo.turns.isOdd?inner.width:inner.height);
        c.drawImageRect(image,src,dest,Paint()..colorFilter=photo.filter
          ..filterQuality=miniature?FilterQuality.low:FilterQuality.medium);
      }
      c.restore();
      if(style==8){
        final pos=Offset(r.center.dx,r.top+tile.edge*.55);
        c.drawCircle(pos+const Offset(2,3),tile.edge*.45,pen..color=Colors.black38);
        c.drawCircle(pos,tile.edge*.43,pen..color=const Color(0xffbc453c));
        c.drawCircle(pos-Offset(tile.edge*.13,tile.edge*.13),tile.edge*.12,pen..color=Colors.white70);
      }else if(style==9){
        final lane=model.plan(0)[i].frame;
        final x=r.center.dx/canvas.width;
        final cord=lane.top+8+72*x*(1-x);
        final start=tile.local(Offset(r.center.dx,cord-9));
        final peg=Rect.fromLTRB(start.dx-10,start.dy,start.dx+10,r.top+tile.edge*1.25);
        fill(peg,const Color(0xffad7748));
        fill(Rect.fromLTWH(start.dx-9,start.dy,7,peg.height),const Color(0xffe6b779));
        fill(Rect.fromLTWH(start.dx-10,peg.center.dy,20,5),const Color(0xff534b49));
      }else if(style==10){
        c.save();c.translate(r.center.dx,r.top);c.rotate(i.isOdd? 0.06:-.05);
        fill(Rect.fromCenter(center:_zero,width:r.width*.32,height:tile.edge*1.22),const Color(0xbce9dabc));
        c.restore();
      }
      if(decor!=null){
        c.save();c.clipRRect(clip);
        label(decor.caption,inner.deflate(decor.border),model.fontSize,bottom:true);
        if(decor.border>0)c.drawRRect(clip,Paint()..color=Color(decor.borderColour)
          ..style=PaintingStyle.stroke..strokeWidth=decor.border*2);
        c.restore();
      }
      if(i==selected&&!miniature&&full==null){
        for(final dark in [true,false])c.drawRRect(clip,Paint()..style=PaintingStyle.stroke
          ..color=dark?Colors.black54:accent..strokeWidth=dark?11:6);
      }
      c.restore();
    }
    label(model.title,_zero&canvas,model.fontSize*1.35);
    label([model.date,model.location].where((s)=>s.trim().isNotEmpty).join(' · '),_zero&canvas,model.fontSize,bottom:true);
    c.restore();
  }
}

// The same compact material choice is used by layout, paper and the
// read-only Help illustration. Only its decoration animates; the artwork,
// tap target and selected recipe change immediately.
class _CollageChoiceTile extends StatelessWidget{
  final String label;
  final double width;
  final bool selected;
  final Duration duration;
  final Widget preview;
  final VoidCallback? onTap;
  const _CollageChoiceTile({required this.label,required this.width,required this.selected,
    required this.duration,required this.preview,this.onTap});
  @override Widget build(BuildContext context)=>Semantics(selected:selected,button:onTap!=null,
    child:AnimatedContainer(width:width,duration:duration,curve:_Motion.settle,
      decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),
        color:selected?_lilacWash:_interactive,
        border:Border.all(color:selected?_accentInk:_hairline)),
      child:Material(type:MaterialType.transparency,borderRadius:BorderRadius.circular(13),
        clipBehavior:Clip.antiAlias,child:InkWell(onTap:onTap,
          child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
            preview,const SizedBox(height:5),
            Text(label,maxLines:1,style:TextStyle(color:selected?_accentInk:_secondaryText,fontSize:13)),
          ])))));
}

double _collageChoiceWidth(BuildContext context,String label,double minimum){
  final painter=TextPainter(text:TextSpan(text:label,
    style:DefaultTextStyle.of(context).style.copyWith(fontSize:13)),
    textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context),
    maxLines:1)..layout();
  final width=math.max(minimum,painter.width+16);
  painter.dispose();return width;
}

Widget _collageLayoutChoice(BuildContext context,_Collage model,int i,
    {required bool selected,required Duration duration,VoidCallback? onTap})=>
  _CollageChoiceTile(label:_styles[i],width:_collageChoiceWidth(context,_styles[i],84),
    selected:selected,duration:duration,onTap:onTap,
    preview:ClipRRect(borderRadius:BorderRadius.circular(4),child:CustomPaint(
      size:model.landscape?const Size(60,45):const Size(45,60),painter:_BoardPainter(model,sample:i))));

// Opt in only the collage's horizontal choice/control rails on Windows.
// Mouse drags follow the same scrolling as touch; the board's crop
// gestures, vertical scrolling and other app surfaces are unchanged.
Widget _collageRail(BuildContext context,Widget child)=>_desktop?
  ScrollConfiguration(behavior:ScrollConfiguration.of(context).copyWith(
    dragDevices:{...ScrollConfiguration.of(context).dragDevices,ui.PointerDeviceKind.mouse}),
    child:child):child;

Widget _collageToolRow(List<Widget> children,{MainAxisAlignment alignment=MainAxisAlignment.spaceBetween})=>
  LayoutBuilder(builder:(ctx,box)=>_collageRail(ctx,SingleChildScrollView(scrollDirection:Axis.horizontal,
    child:ConstrainedBox(constraints:BoxConstraints(minWidth:box.maxWidth),
      child:Row(mainAxisAlignment:alignment,children:children)))));

Widget _collageCropControls({required int position,required int count,required double zoom,
    required VoidCallback previous,required VoidCallback next,required VoidCallback replace,
    required VoidCallback? remove,required ValueChanged<double> onZoom,required VoidCallback reset})=>
  Column(mainAxisAlignment:MainAxisAlignment.center,children:[
    _collageToolRow([
      IconButton(tooltip:tr('Previous position'),onPressed:previous,icon:const _StudioIcon(Icons.arrow_back)),
      Text('$position / $count'),
      IconButton(tooltip:tr('Next position'),onPressed:next,icon:const _StudioIcon(Icons.arrow_forward)),
      IconButton(tooltip:tr('Replace photo'),onPressed:replace,icon:const _StudioIcon(Icons.swap_horiz)),
      IconButton(tooltip:tr('Remove photo'),onPressed:remove,icon:const _StudioIcon(Icons.remove_circle_outline)),
    ]),
    LayoutBuilder(builder:(context,box){
      final label=tr('Reset');
      final textStyle=Theme.of(context).textTheme.labelLarge!.merge(
        TextButtonTheme.of(context).style?.textStyle?.resolve({}));
      final painter=TextPainter(text:TextSpan(text:label,style:textStyle),
        textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context),
        maxLines:1)..layout();
      // Reserve room for an operable slider when translated Reset is wide.
      final compact=painter.width+32+120+33>box.maxWidth;
      painter.dispose();
      return Row(children:[
        const SizedBox(width:12),const _StudioIcon(Icons.zoom_in,size:21),
        Expanded(child:Slider(value:zoom,min:1,max:5,onChanged:onZoom)),
        if(compact)IconButton(tooltip:label,onPressed:reset,icon:const _StudioIcon(Icons.restart_alt_outlined))
        else TextButton(onPressed:reset,child:Text(label)),
      ]);
    }),
  ]);

// The native dock is also used as an inert example in Help, so its
// illustrated tab, position controls and compact Reset cannot drift.
Widget _collageToolDock(BuildContext context,{required Widget tools,required int tab,
    required ValueChanged<int> onTab,bool bounded=false,bool expandedChoices=false,bool animateControls=false}){
  final content=expandedChoices?tools:SizedBox(height:math.max(112,82+MediaQuery.textScalerOf(context).scale(13)*1.3),child:tools);
  // Share the editor's single-layer entrance: the active controls become
  // usable right away and the collage artwork and dock never cross-fade.
  final reveal=_EditorTrayReveal(tab:'collage-$tab',animate:animateControls,
    revealKey:const ValueKey('collage-options-reveal'),
    child:expandedChoices?tools:bounded?Center(child:SingleChildScrollView(key:ValueKey(tab),child:content)):content);
  return Material(color:surface,borderRadius:BorderRadius.circular(_desktop?8:24),
  clipBehavior:Clip.antiAlias,child:Column(children:[
    // In short wide windows, the active controls can scroll vertically;
    // the tab rail stays in reach and never covers the composition.
    if(bounded)Expanded(child:reveal) else reveal,
    Divider(height:1,color:_hairline),
    LayoutBuilder(builder:(ctx,box)=>_collageRail(ctx,SingleChildScrollView(scrollDirection:Axis.horizontal,
      child:Row(children:[
        for(int i=0;i<4;i++)Semantics(button:true,selected:i==tab,child:InkWell(
          onTap:()=>onTab(i),child:ConstrainedBox(constraints:BoxConstraints(minWidth:box.maxWidth/4,minHeight:62),
            child:Padding(padding:const EdgeInsets.symmetric(horizontal:6,vertical:8),
              child:Column(mainAxisAlignment:MainAxisAlignment.center,mainAxisSize:MainAxisSize.min,children:[
                _StudioIcon([Icons.dashboard_outlined,Icons.crop,Icons.space_bar,Icons.palette_outlined][i],
                  color:i==tab?_accentInk:_secondaryText,size:21),
                const SizedBox(height:3),Text(tr(['Layout','Photo','Spacing','Paper'][i]),
                  style:TextStyle(color:i==tab?_accentInk:_secondaryText,fontSize:13)),
              ]))),
        )),
      ]),
    ))),
  ]));
}

class LayoutEditor extends StatefulWidget{
  final Map catalog;
  final List? initialPhotos;
  final bool conserveMotion;
  final String? projectKey;
  final CollageStore? store;
  const LayoutEditor({super.key,this.projectKey,this.catalog=const {},this.initialPhotos,this.conserveMotion=false,this.store});
  @override State<LayoutEditor> createState()=>_LayoutEditorState();
}

// A session draft keeps the user's individual crops when returning from Edit.
final _draftCollage=_Collage();
final _deletedBoards=<String>{};

int collageDecodeWidth(int w,int h,double requestedWidth,int budget){
  final limit=math.sqrt(math.max(1,budget)*w/h).floor();
  return math.max(1,math.min(w,math.min(limit,requestedWidth.ceil())));
}

Future<ui.Image> _decodeCollageSource(Uint8List data,double scale,double? width,int budget)async{
  final buffer=await ui.ImmutableBuffer.fromUint8List(data);
  try{
    final info=await ui.ImageDescriptor.encoded(buffer);
    try{
      final target=collageDecodeWidth(info.width,info.height,width==null?info.width.toDouble():width*scale*1.15,budget);
      final codec=await info.instantiateCodec(targetWidth:target);
      try{return (await codec.getNextFrame()).image;}finally{codec.dispose();}
    }finally{info.dispose();}
  }finally{buffer.dispose();}
}

Future<ui.Image> _decodePrint(Uint8List data)async{
  final codec=await ui.instantiateImageCodec(data);
  try{return (await codec.getNextFrame()).image;}finally{codec.dispose();}
}

_LayoutEditorState? _activeCollage;
typedef _BoardStep=({_Collage board,int index});

class _SeamHandle extends StatefulWidget{
  final CollageDivider edge;
  final double scale;
  final VoidCallback onStart;
  final ValueChanged<double> onMove;
  const _SeamHandle({required this.edge,required this.scale,required this.onStart,required this.onMove});
  @override State<_SeamHandle> createState()=>_SeamHandleState();
}
class _SeamHandleState extends State<_SeamHandle>{
  late Offset origin;
  late double start;
  void step(double delta){widget.onStart();widget.onMove(widget.edge.position+delta);}
  @override Widget build(BuildContext context){
    final v=widget.edge.vertical;
    return Semantics(label:tr('Resize sections'),onIncrease:()=>step(24),onDecrease:()=>step(-24),
      child:CallbackShortcuts(bindings:{
        SingleActivator(v?LogicalKeyboardKey.arrowLeft:LogicalKeyboardKey.arrowUp):()=>step(-24),
        SingleActivator(v?LogicalKeyboardKey.arrowRight:LogicalKeyboardKey.arrowDown):()=>step(24),
      },child:Focus(child:MouseRegion(cursor:v?SystemMouseCursors.resizeLeftRight:SystemMouseCursors.resizeUpDown,
        child:GestureDetector(behavior:HitTestBehavior.opaque,
          onPanStart:(d){origin=d.globalPosition;start=widget.edge.position;widget.onStart();},
          onPanUpdate:(d){
            final delta=d.globalPosition-origin;
            widget.onMove(start+(v?delta.dx:delta.dy)*widget.scale);
          },child:SizedBox.square(dimension:48,child:Center(child:CircleAvatar(radius:16,
            child:_StudioIcon(v?Icons.swap_horiz:Icons.swap_vert)))))))));
  }
}

class _LayoutEditorState extends State<LayoutEditor>{
  final model=_draftCollage;
  int selected=0,tab=0,tool=0;
  bool busy=false;
  ModalRoute<dynamic>? toolsRoute;
  String status='';
  _Photo? get current=>model.photos.isEmpty?null:model.photos[selected];
  Offset startFocus=_zero,startPoint=_zero;
  double startZoom=1;
  int touched=-1;
  _Photo? cropPhoto;
  CollagePrint? cropFrame;
  void endCropGesture(){cancelMove();touched=-1;cropPhoto=null;cropFrame=null;}
  void update(VoidCallback fn){if(mounted)setState(fn);}
  final past=<_BoardStep>[],future=<_BoardStep>[];
  final retained=<ui.Image>{};
  final sources=<CollageSource>{};
  Iterable<_Photo> get live sync*{
    yield* model.photos;
    for(final step in [...past,...future]){yield* step.board.photos;}
  }
  _BoardStep snapshot()=>(board:_Collage()..copyFrom(model),index:selected);
  void collect(){
    final used=live.map((p)=>p.thumb).toSet();
    final next=live.map((p)=>p.proof).whereType<CollageSource>().toSet();
    for(final source in sources.difference(next)){unawaited(source.dispose());}
    sources..clear()..addAll(next);
    final expired=retained.difference(used);
    retained..clear()..addAll(used);
    if(expired.isNotEmpty){
      WidgetsBinding.instance.addPostFrameCallback((_){for(final image in expired){image.dispose();}});
    }
  }
  String? continuous;
  final clock=Stopwatch()..start();
  int lastEdit=-1000;
  void remember([String? group]){
    final now=clock.elapsedMilliseconds;
    if(group==null||continuous!=group||now-lastEdit>450){
      past.add(snapshot());
      future.clear();
      while(past.length>40||live.map((p)=>p.thumb).toSet().length>24){past.removeAt(0);}
      collect();
    }
    continuous=group;lastEdit=now;
  }
  void history(bool redo){
    final from=redo?future:past,to=redo?past:future;
    if(busy||from.isEmpty)return;
    endCropGesture();
    update((){
      continuous=null;
      to.add(snapshot());
      final step=from.removeLast();
      model.copyFrom(step.board);selected=step.index;
    });
  }
  void edit(VoidCallback fn,[String? group]){
    if(!busy)update((){remember(group);fn();});
  }
  Future<void> dropFiles(Object? args)async{
    if(busy||!mounted||ModalRoute.isCurrentOf(context)!=true)return;
    try{
      final paths=WindowsFileActions.checkedPhotoPaths(args,max:12-model.photos.length);
      if(current==null&&paths.length<2){notice(context,tr('Choose 2–12 photos'));return;}
      await pick(current==null?'New':'Add',paths:paths);
    }catch(e){if(mounted)notice(context,e);}
  }
  @override void dispose(){
    if(_activeCollage==this)_activeCollage=null;
    // The shared draft survives this route. Only release discarded history.
    past.clear();future.clear();collect();
    unawaited(prune());
    super.dispose();
  }
  Future<void> prune()async{
    // Pruning only releases unused native sources. Their retention is
    // harmless to the accepted draft, and the next edit sends the current
    // complete ID set again. A cleanup error must not lock the editor or
    // escape an unawaited Remove action.
    try{
      await bridge.invokeMethod<void>('collageKeep',{for(final photo in live)if(photo.id!=null)photo.id!}.toList());
    }on PlatformException{
      debugPrint('Collage source cleanup deferred');
    }on MissingPluginException{
      debugPrint('Collage source cleanup unavailable');
    }
  }
  @override void initState(){
    super.initState();
    _activeCollage=this;
    collect();
    if(widget.projectKey!=null)unawaited(restoreCollage(widget.projectKey!));
    else if(widget.initialPhotos!=null)unawaited(pick('New',shared:widget.initialPhotos));
  }
  Future<void> pick(String mode,{List<String>? paths,List? shared,Future<dynamic>? menuExit})async{
    if(busy)return;
    final library=mode.startsWith('Library/');
    if(library)mode=mode.substring('Library/'.length);
    endCropGesture();
    update((){busy=true;status=tr('Opening photos…');});
    final fresh=<_Photo>[];
    bool pruneNeeded=false;
    try{
      if(menuExit!=null){
        // Native file selection is a successor to this popup, not another
        // surface layered over its exit. Do not launch a stale chooser.
        await menuExit;
        final life=WidgetsBinding.instance.lifecycleState;
        if(!mounted||ModalRoute.isCurrentOf(context)!=true||
            !(life==null||life==AppLifecycleState.resumed||life==AppLifecycleState.detached))return;
      }
      if(library){
        // A previous import error must not cover the picker’s bottom action on retry.
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        final limit=mode=='Replace'?1:mode=='Add'?12-model.photos.length:12;
        final rows=await openPage<List<_RowData>>(context,_CollageLibrary(
          mode=='Replace'?'Replace photo':mode=='Add'?'Add photos':'Create collage',
          mode=='New'?2:1,limit,board:model),conserveMotion:widget.conserveMotion,waitForExit:true);
        if(!mounted||rows==null||rows.isEmpty)return;
        // Snapshot approved Library images. No native collage IDs are
        // allocated and subsequent Library edits cannot change this draft.
        for(final row in rows){
          update(()=>status=trFormat('Preparing photo {current} of {total}',
            {'current':fresh.length+1,'total':rows.length}));
          final record=await _prepareLibraryRecord(row,
            {...editorDefaults(widget.catalog['defaultColor']??0)},widget.catalog);
          final bytes=await bridge.invokeMethod<Uint8List>('libraryProof',record);
          if(!mounted)return;
          if(bytes==null||bytes.isEmpty)throw StateError(tr('Preview unavailable'));
          final codec=await ui.instantiateImageCodec(bytes,targetWidth:480,allowUpscaling:false);
          try{
            final thumb=(await codec.getNextFrame()).image;
            fresh.add(await _snapshotPhoto(thumb,bytes));
          }finally{codec.dispose();}
          if(!mounted)return;
        }
        pruneNeeded=mode!='Add';
      }else{
        pruneNeeded=true;
        final items=shared??await (paths==null?bridge.invokeMethod<List>('photos',mode!='Replace'):bridge.invokeMethod<List>('photosPaths',paths));
        if(items==null||items.isEmpty||!mounted)return;
        final n=items.length+(mode=='Add'?model.photos.length:0);
        if(mode=='Replace'?n!=1:n<2||n>12)throw Exception(mode=='Replace'?'Choose one photo':'Use 2–12 photos in total');
        for(final item in items){
          final thumb=await _decodePrint(item['png']);
          fresh.add(_Photo(item['id'],Size(item['w'].toDouble(),item['h'].toDouble()),thumb));
        }
      }
      if(!mounted)return;
      if(current!=null)remember();
      update((){
        if(mode=='Replace'){
          model.photos[selected]=fresh.first;
        }else{
          if(mode!='Add'){model.photos.clear();model.backdrop=0;model.document=_CollageIdentity();}
          selected=model.photos.length;model.photos.addAll(fresh);
        }
        if(mode!='Replace')model.custom=null;
        fresh.clear();
      });
      while(past.isNotEmpty&&live.map((p)=>p.thumb).toSet().length>24){past.removeAt(0);}
      collect();
    }catch(e){if(mounted)notice(context,e);}
    finally{
      for(final p in fresh){p.thumb.dispose();await p.proof?.dispose();}
      try{if(pruneNeeded)await prune();}finally{update(()=>busy=false);}
    }
  }
  void remove(){
    if(busy)return;
    endCropGesture();
    remember();model.custom=null;
    if(model.backdrop==selected)model.blur=false;
    if(model.backdrop>selected)model.backdrop--;
    model.photos.removeAt(selected);
    update(()=>selected=math.min(selected,model.photos.length-1));
    collect();
    unawaited(prune());
  }
  void reorder(int direction){
    if(busy)return;
    endCropGesture();
    edit((){
      final back=model.photos[model.backdrop.clamp(0,model.count-1)];
      final next=(selected+direction)%model.count;
      final p=model.photos.removeAt(selected);model.photos.insert(next,p);selected=next;model.backdrop=model.photos.indexOf(back);
    });
  }
  bool get validSources{
    if(!Platform.isWindows)return true;
    final missing=model.photos.indexWhere((p)=>p.id!=null&&!DesktopWorker.instance.hasPhoto(p.id!));
    if(missing<0)return true;
    update(()=>selected=missing);
    notice(context,tr('Select the highlighted photo again after renderer recovery.'));
    return false;
  }
  Future<void> saveCollage({Future<dynamic>? menuExit,bool asCopy=false})async{
    if(busy||current==null||!validSources)return;
    if(menuExit!=null)await menuExit;
    final life=WidgetsBinding.instance.lifecycleState;
    if(!mounted||busy||current==null||ModalRoute.isCurrentOf(context)!=true||
        !(life==null||life==AppLifecycleState.resumed||life==AppLifecycleState.detached))return;
    final initial="${tr('Collage')} · ${DateTime.now().toString().substring(0,16)}";
    final replace=asCopy||_deletedBoards.contains(model.savedId)?null:model.savedId;
    var name=replace==null?initial:model.savedName??initial;
    final controller=_desktop?TextEditingController(text:name):null;
    if(controller!=null)controller.selection=TextSelection(baseOffset:0,extentOffset:name.length);
    bool? accepted;
    try{
      accepted=await _motionActionDialog<bool>(context,(ctx){
        final title=tr(asCopy?'Save as':'Save collage');
        if(_desktop)return DesktopFormDialog(title:title,width:420,
          content:TextFormField(key:const ValueKey('windows-collage-save-name'),
            controller:controller,autofocus:true,maxLength:80,
            decoration:InputDecoration(labelText:tr('Name')),
            onChanged:(v)=>name=v,onFieldSubmitted:(v){name=v;Navigator.pop(ctx,true);}),
          actions:[
            TextButton(key:const ValueKey('windows-collage-save-cancel'),
              onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            FilledButton(key:const ValueKey('windows-collage-save-confirm'),
              onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Save'))),
          ]);
        return AlertDialog(title:Text(title),scrollable:true,
          content:TextFormField(initialValue:name,maxLength:80,decoration:InputDecoration(labelText:tr('Name')),
            onChanged:(v)=>name=v),
          actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Save')))]);
      },conserveMotion:widget.conserveMotion);
    }finally{controller?.dispose();}
    if(!mounted||accepted!=true||busy||current==null||ModalRoute.isCurrentOf(context)!=true)return;
    endCropGesture();
    update((){busy=true;status=tr('Saving…');});
    try{
      final saved=await (widget.store??CollageStore.local()).save({
        'name':name.trim().isEmpty?initial:name.trim(),
        'title':model.title,'date':model.date,'location':model.location,'fontSize':model.fontSize,
        'background':model.background,'blur':model.blur,'backdrop':model.backdrop,
        'styleId':_styles[model.style],'paperId':_papers[model.paper],'seed':model.seed,'landscape':model.landscape,
        'margin':model.margin,'gap':model.gap,'radius':model.radius,
        'sections':model.custom?.map((r)=>[r.left,r.top,r.right,r.bottom]).toList(),
        'photos':[for(final p in model.photos){
          'caption':p.caption,'border':p.border,'borderColour':p.borderColour,'corners':p.corners,'shadow':p.shadow,
          'brightness':p.brightness,'contrast':p.contrast,'saturation':p.saturation,'turns':p.turns,'mirror':p.mirror,
          'width':p.size.width,'height':p.size.height,'x':p.focus.dx,'y':p.focus.dy,'zoom':p.zoom,
        }],
      },model.count,(i)async{
        final p=model.photos[i];
        if(p.proof!=null)return p.proof!.read();
        return (await bridge.invokeMethod<Uint8List>('collageCrop',{
          'id':p.id,'scale':1.0,'left':0.0,'top':0.0,'right':1.0,'bottom':1.0,
        }))!;
      },replace:replace,known:[for(final p in model.photos)p.proof?.key],
        remember:(i,key){model.photos[i].proof?.key=key;});
      model.savedId=saved;model.savedName=name.trim().isEmpty?initial:name.trim();
      if(mounted)notice(context,tr('Saved'));
    }catch(_){if(mounted)notice(context,tr('Could not save project'));}
    finally{update(()=>busy=false);}
  }
  Future<void> chooseSavedCollage({Future<dynamic>? menuExit})async{
    if(busy)return;
    if(menuExit!=null)await menuExit;
    final life=WidgetsBinding.instance.lifecycleState;
    if(!mounted||busy||ModalRoute.isCurrentOf(context)!=true||
        !(life==null||life==AppLifecycleState.resumed||life==AppLifecycleState.detached))return;
    final key=await showSavedCollages(context,conserveMotion:widget.conserveMotion,store:widget.store);
    if(mounted&&!busy&&key!=null&&ModalRoute.isCurrentOf(context)==true)await restoreCollage(key);
  }
  Future<void> restoreCollage(String id)async{
    if(busy)return;
    endCropGesture();
    update((){busy=true;status=tr('Opening photos…');});
    final board=_Collage();
    bool accepted=false;
    try{
      final store=widget.store??CollageStore.local(),data=await store.read(id);
      double number(dynamic value,double min,double max){
        final n=(value as num).toDouble();
        if(!n.isFinite||n<min||n>max)throw const FormatException();
        return n;
      }
      _deletedBoards.remove(id);board.savedId=id;board.savedName=data['name'] as String?;
      board.title=data['title']??'';board.date=data['date']??'';board.location=data['location']??'';
      board.fontSize=number(data['fontSize']??36,24,64);
      board.background=data['background'];board.blur=data['blur']==true;board.backdrop=data['backdrop']??0;
      board.style=collageChoice(data,'style',_styles);
      board.paper=collageChoice(data,'paper',_papers);
      board.seed=data['seed'] as int;
      board.landscape=data['landscape'] as bool;
      board.margin=number(data['margin'],0,100);
      board.gap=number(data['gap'],0,58);
      board.radius=number(data['radius'],0,80);
      final sections=data['sections'] as List?;
      if(sections!=null){
        if(sections.length!=data['count'])throw const FormatException();
        board.custom=[for(final r in sections)Rect.fromLTRB(number(r[0],0,board.canvas.width),
          number(r[1],0,board.canvas.height),number(r[2],0,board.canvas.width),number(r[3],0,board.canvas.height))];
        if(board.custom!.any((r)=>r.isEmpty))throw const FormatException();
      }
      for(int i=0;i<data['count'];i++){
        final row=data['photos'][i];
        final bytes=await store.image(id,i,manifest:data);
        final size=Size(number(row['width'],1,1000000),number(row['height'],1,1000000));
        final focus=Offset(number(row['x'],0,1),number(row['y'],0,1));
        final zoom=number(row['zoom'],1,5);
        final codec=await ui.instantiateImageCodec(bytes,targetWidth:480,allowUpscaling:false);
        try{
          final restored=await _snapshotPhoto((await codec.getNextFrame()).image,bytes,size);
          if(data['version']==3)restored.proof?.key=data['images'][i] as String;
          board.photos.add(restored);
          restored
            ..focus=focus..zoom=zoom
            ..caption=row['caption']??''..border=number(row['border']??0,0,24)
            ..borderColour=row['borderColour']??0xffffffff..shadow=row['shadow']
            ..corners=row['corners']==null?null:number(row['corners'],0,80)
            ..brightness=number(row['brightness']??0,-1,1)..contrast=number(row['contrast']??0,-1,1)
            ..saturation=number(row['saturation']??0,-1,1)..turns=number(row['turns']??0,0,3).toInt()
            ..mirror=row['mirror']==true;
        }finally{codec.dispose();}
        if(!mounted)return;
      }
      update((){
        if(current!=null)remember();
        model.copyFrom(board);selected=0;tab=0;resizing=false;accepted=true;
        while(past.isNotEmpty&&live.map((p)=>p.thumb).toSet().length>24){past.removeAt(0);}
        collect();
      });
      await prune();
    }catch(_){if(mounted)notice(context,tr('Could not open project'));}
    finally{
      if(!accepted){for(final p in board.photos){p.thumb.dispose();await p.proof?.dispose();}}
      update(()=>busy=false);
    }
  }
  Future<void> finish()async{
    if(busy||current==null||!validSources)return;
    endCropGesture();
    update((){busy=true;status=tr('Preparing collage…');});
    final full=<ui.Image>[];
    int usedPixels=0;
    try{
      final frames=model.frames;
      for(int i=0;i<frames.length;i++){
        final p=model.photos[i],rect=frames[i].photo,src=p.crop(rect);
        update(()=>status=trFormat('Preparing photo {current} of {total}',{'current':i+1,'total':frames.length}));
        final budget=math.max(1,(16000000-usedPixels)~/(frames.length-i));
        final bytes=p.proof!=null?await p.proof!.read():await bridge.invokeMethod<Uint8List>('collageCrop',{
          'id':p.id,'scale':p.scale(rect),'left':src.left,'right':src.right,'top':src.top,'bottom':src.bottom,
        });
        if(!mounted)return;
        final image=p.proof==null?
            await _decodeCollageSource(bytes!,1,null,budget):
            await _decodeCollageSource(bytes!,p.scale(rect),p.size.width,budget);
        full.add(image);
        usedPixels+=image.width*image.height;
      }
      final recorder=ui.PictureRecorder();
      // Both native hosts expect panel coordinates, even for a sideways frame.
      final panel=Canvas(recorder);
      if(model.landscape){panel.translate(_page.width,0);panel.rotate(math.pi/2);}
      _BoardPainter(model,full:full).paint(panel,model.canvas);
      final picture=recorder.endRecording();
      try{
        final image=await picture.toImage(_page.width.toInt(),_page.height.toInt());
        try{
          final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
          // Both hosts acknowledge replacing the working source. A failed
          // or missing acknowledgement must leave the editable collage in
          // place, rather than open whichever native photo was last active.
          if(await bridge.invokeMethod<bool>('design',bytes!.buffer.asUint8List())!=true){
            if(mounted)notice(context,tr('Could not open photo'));
            return;
          }
        }finally{image.dispose();}
      }finally{picture.dispose();}
      if(mounted)Navigator.pop(context,true);
    }catch(e){if(mounted)notice(context,e);}
    finally{for(final p in full)p.dispose();update(()=>busy=false);}
  }
  int hit(Offset p){
    final frames=model.frames;
    for(int i=frames.length-1;i>=0;i--){
      if(frames[i].frame.contains(frames[i].local(p)))return i;
    }
    return -1;
  }
  Future<void> creative()async{
    if(current==null||busy)return;
    endCropGesture();
    final board=_Collage()..copyFrom(model);
    final index=selected,p=board.photos[selected];
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(
      builder:(ctx,refresh){
        Widget field(String label,String initial,ValueChanged<String> change)=>Padding(
          padding:const EdgeInsets.only(bottom:8),child:TextFormField(initialValue:initial,
            maxLength:64,decoration:InputDecoration(labelText:tr(label),counterText:''),
            onChanged:(v)=>refresh(()=>change(v))));
        Widget slider(String label,double value,double max,ValueChanged<double> change){
          final number='${value.round()+(label=='Text size'?24:0)}';
          if(!_desktop)return Column(children:[
            Text('${tr(label)} · $number'),
            Slider(value:value,max:max,onChanged:(v)=>refresh(()=>change(v))),
          ]);
          final theme=Theme.of(ctx);
          return Padding(padding:const EdgeInsets.symmetric(vertical:_WinSpace.micro),
            child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Expanded(child:Text(tr(label),key:ValueKey('windows-collage-creative-label-$label'),
                  style:theme.textTheme.bodyMedium)),
                const SizedBox(width:_WinSpace.related),
                Text(number,key:ValueKey('windows-collage-creative-value-$label'),textDirection:TextDirection.ltr,
                  style:theme.textTheme.labelMedium?.copyWith(
                    fontFeatures:const [ui.FontFeature.tabularFigures()])),
              ]),
              Slider(key:ValueKey('windows-collage-creative-slider-$label'),
                value:value,max:max,onChanged:(v)=>refresh(()=>change(v))),
            ]));
        }
        Widget colour(String label,int value,ValueChanged<int> change)=>ExpansionTile(
          title:Text(tr(label)),leading:CircleAvatar(backgroundColor:Color(value)),children:[
            Wrap(children:[for(final swatch in [0xff000000,0xffffffff,..._colors])
              IconButton(tooltip:'#${swatch.toRadixString(16).substring(2)}',
                onPressed:()=>refresh(()=>change(swatch)),
                icon:CircleAvatar(backgroundColor:Color(swatch),radius:12,
                  child:swatch==value?const _StudioIcon(Icons.check):null))]),
            for(int channel=0;channel<3;channel++)
              slider(['Red','Green','Blue'][channel],((value>>((2-channel)*8))&255).toDouble(),255,(v){
                final shift=(2-channel)*8;
                change((value&~(255<<shift))|(v.round()<<shift));
              }),
          ]);
        final fields=<Widget>[
          field('Title',board.title,(v)=>board.title=v),
          field('Date',board.date,(v)=>board.date=v),
          field('Location',board.location,(v)=>board.location=v),
          field('Caption',p.caption,(v)=>p.caption=v),
          slider('Text size',board.fontSize-24,40,(v)=>board.fontSize=v+24),
          colour('Background',board.background??_colors[board.paper],(v){board.background=v;board.blur=false;}),
          SwitchListTile(title:Text(tr('Blurred background')),value:board.blur,
            onChanged:(v)=>refresh((){board.blur=v;board.backdrop=index;})),
          const Divider(),
          Text("${tr('Photo')} ${index+1} / ${board.count}",style:Theme.of(ctx).textTheme.titleSmall),
          slider('Border',p.border,24,(v)=>p.border=v),
          colour('Border colour',p.borderColour,(v)=>p.borderColour=v),
          slider('Corners',p.corners??board.radius,80,(v)=>p.corners=v),
          SwitchListTile(title:Text(tr('Shadow')),value:p.shadow??board.style>=7,
            onChanged:(v)=>refresh(()=>p.shadow=v)),
          TextButton(onPressed:()=>refresh((){
            p.border=0;p.corners=null;p.shadow=null;board.background=null;board.blur=false;
          }),child:Text(tr('Reset'))),
        ];
        final controls=ListView(primary:false,padding:_WinSpace.panelInsets,children:fields);
        final preview=Center(child:AspectRatio(aspectRatio:board.canvas.aspectRatio,
          child:CustomPaint(painter:_BoardPainter(board))));
        if(_desktop){
          final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
          final heading=Padding(padding:_WinSpace.pageInsets,child:Semantics(header:true,
            child:Text(tr('Text and borders'),key:const ValueKey('windows-collage-creative-title'),
              style:Theme.of(ctx).textTheme.titleLarge)));
          final artwork=KeyedSubtree(key:const ValueKey('windows-collage-creative-preview'),child:preview);
          final actions=Padding(padding:_WinSpace.panelInsets,child:OverflowBar(
            alignment:MainAxisAlignment.end,spacing:_WinSpace.related,overflowSpacing:_WinSpace.related,
            children:[
              TextButton(key:const ValueKey('windows-collage-creative-cancel'),autofocus:true,
                onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
              FilledButton(key:const ValueKey('windows-collage-creative-apply'),
                onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Apply'))),
            ]));
          return Dialog(key:const ValueKey('windows-collage-creative-dialog'),
            insetPadding:_WinSpace.panelInsets,child:ConstrainedBox(
              constraints:const BoxConstraints(maxWidth:940,maxHeight:780),
              child:LayoutBuilder(builder:(_,box){
                // At enlarged text reserve enough width for a readable inspector.
                // In very short windows scroll the complete form, not a tiny pane.
                final short=box.maxHeight<330||box.maxHeight<190*scale;
                if(short)return SingleChildScrollView(child:Column(
                  crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                    heading,const Divider(height:1),
                    Padding(padding:_WinSpace.panelInsets,child:SizedBox(height:144,child:artwork)),
                    Padding(padding:_WinSpace.panelInsets,child:Column(
                      key:const ValueKey('windows-collage-creative-controls'),
                      crossAxisAlignment:CrossAxisAlignment.stretch,children:fields)),
                    const Divider(height:1),actions,
                  ]));
                final inspector=KeyedSubtree(key:const ValueKey('windows-collage-creative-controls'),child:controls);
                final wide=box.maxWidth>=math.max(700,340+340*scale);
                return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                  heading,const Divider(height:1),
                  Expanded(child:Padding(padding:_WinSpace.panelInsets,child:wide?
                    Row(children:[Expanded(child:artwork),const SizedBox(width:_WinSpace.related),Expanded(child:inspector)]):
                    Column(children:[Expanded(flex:2,child:artwork),const SizedBox(height:_WinSpace.related),
                      Expanded(flex:3,child:inspector)]))),
                  const Divider(height:1),actions,
                ]);
              })));
        }
        return Dialog(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:940,maxHeight:780),
          child:Column(children:[
            Expanded(child:LayoutBuilder(builder:(_,box)=>box.maxWidth>=700?
              Row(children:[Expanded(child:preview),Expanded(child:controls)]):
              Column(children:[Expanded(flex:2,child:preview),Expanded(flex:3,child:controls)]))),
            OverflowBar(children:[
              TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
              FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Apply'))),
            ]),
          ])));
      }));
    if(mounted&&accepted==true)edit(()=>model.copyFrom(board));
  }
  bool ink=false;
  Future<void> adjustments({Future<dynamic>? menuExit})async{
    if(current==null||busy)return;
    if(_desktop){
      await menuExit;
      if(!mounted||busy||current==null||ModalRoute.isCurrentOf(context)!=true)return;
      final life=WidgetsBinding.instance.lifecycleState;
      if(life!=null&&life!=AppLifecycleState.resumed&&life!=AppLifecycleState.detached)return;
    }
    endCropGesture();
    final original=current!,p=original.copy();
    Widget buildDialog(BuildContext context)=>StatefulBuilder(builder:(ctx,refresh){
      final theme=Theme.of(ctx).textTheme;
      Widget slider(String label,double value,ValueChanged<double> change){
        final control=Slider(key:_desktop?ValueKey('windows-collage-adjust-slider-$label'):null,
          min:-1,max:1,value:value,onChanged:(v)=>refresh(()=>change(v)));
        if(!_desktop)return Column(children:[
          Text('${tr(label)} · ${(value*100).round()}'),control,
        ]);
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,
            spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[
              Text(tr(label),key:ValueKey('windows-collage-adjust-label-$label'),style:theme.titleSmall),
              Text('${(value*100).round()}',key:ValueKey('windows-collage-adjust-value-$label'),
                textDirection:TextDirection.ltr,
                style:theme.labelMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()])),
            ]),
          control,
        ]);
      }
      final preview=_Collage()..copyFrom(model);
      preview.photos[selected]=p;
      final artwork=SizedBox(height:200,child:Center(child:AspectRatio(aspectRatio:preview.canvas.aspectRatio,
        child:CustomPaint(painter:_BoardPainter(preview,selected:selected)))));
      void rotate()=>refresh(()=>p.turns=(p.turns+1)%4);
      void mirror()=>refresh(()=>p.mirror=!p.mirror);
      void reset()=>refresh((){
        p.turns=0;p.mirror=false;p.brightness=p.contrast=p.saturation=0;
      });
      if(_desktop)return DesktopFormDialog(title:tr('Adjustments'),width:520,
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          artwork,const SizedBox(height:_WinSpace.related),
          Wrap(spacing:_WinSpace.related,runSpacing:_WinSpace.related,children:[
            OutlinedButton.icon(key:const ValueKey('windows-collage-adjust-rotate'),
              icon:const _StudioIcon(Icons.rotate_right),label:Text(tr('Rotate')),onPressed:rotate),
            OutlinedButton.icon(key:const ValueKey('windows-collage-adjust-mirror'),
              icon:const _StudioIcon(Icons.flip),label:Text(tr('Mirror')),onPressed:mirror),
            TextButton(key:const ValueKey('windows-collage-adjust-reset'),onPressed:reset,child:Text(tr('Reset'))),
          ]),
          const SizedBox(height:_WinSpace.panel),const Divider(height:1),
          const SizedBox(height:_WinSpace.related),
          slider('Brightness',p.brightness,(v)=>p.brightness=v),
          slider('Contrast',p.contrast,(v)=>p.contrast=v),
          slider('Saturation',p.saturation,(v)=>p.saturation=v),
        ]),actions:[
          TextButton(key:const ValueKey('windows-collage-adjust-cancel'),autofocus:true,
            onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(key:const ValueKey('windows-collage-adjust-apply'),
            onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Apply'))),
        ]);
      return AlertDialog(scrollable:true,title:Text(tr('Adjustments')),content:SizedBox(width:420,
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          artwork,
          Wrap(children:[
            IconButton(tooltip:tr('Rotate'),icon:const _StudioIcon(Icons.rotate_right),onPressed:rotate),
            IconButton(tooltip:tr('Mirror'),icon:const _StudioIcon(Icons.flip),onPressed:mirror),
            TextButton(onPressed:reset,child:Text(tr('Reset'))),
          ]),
          slider('Brightness',p.brightness,(v)=>p.brightness=v),
          slider('Contrast',p.contrast,(v)=>p.contrast=v),
          slider('Saturation',p.saturation,(v)=>p.saturation=v),
        ])),actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Apply'))),
        ]);
    });
    final accepted=await (_desktop?_motionActionDialog<bool>(context,buildDialog,
      conserveMotion:widget.conserveMotion):showDialog<bool>(context:context,builder:buildDialog));
    if(mounted&&accepted==true&&current==original)edit(()=>model.photos[selected]=p);
  }
  bool resizing=false;
  void smart(){
    final chosen=current;
    if(busy||chosen==null)return;
    final plan=smartCollage([for(final p in model.photos)p.oriented],canvas:model.canvas,
      margin:model.margin,gap:model.gap,zoom:[for(final p in model.photos)p.zoom]);
    final ordered=[for(final i in plan.order)model.photos[i]];
    edit((){
      model.custom=null;model.style=plan.style;
      final back=model.photos[model.backdrop.clamp(0,model.count-1)];
      model.photos..clear()..addAll(ordered);
      model.backdrop=ordered.indexOf(back);
      selected=ordered.indexOf(chosen);
      tab=0;
    });
  }
  Widget handles(double scale){
    final edges=collageDividers([for(final f in model.frames)f.frame],model.gap);
    return Stack(children:[for(final edge in edges)
      Positioned(left:edge.handle.dx/scale-24,top:edge.handle.dy/scale-24,
        child:_SeamHandle(edge:edge,scale:scale,
          onStart:(){if(!busy)remember();},
          onMove:(value){if(!busy&&resizing&&model.style<8&&model.count==edge.source.length){
            update(()=>model.custom=edge.move(value,model.canvas));
          }}))]);
  }
  int moving=-1,target=-1;
  void cancelMove(){moving=target=-1;}
  Widget board()=>Center(child:AspectRatio(aspectRatio:model.canvas.aspectRatio,child:LayoutBuilder(builder:(_,box){
    final scale=model.canvas.width/box.maxWidth;
    return _toolKeys(Listener(onPointerSignal:_desktop?(event){
      if(busy||current==null||event is! PointerScrollEvent||touched>=0)return;
      // Horizontal mouse wheels/trackpad swipes browse rather than zoom.
      // In particular dy==0 must not fall through to the zoom-out branch.
      if(event.scrollDelta.dy==0||event.scrollDelta.dx.abs()>event.scrollDelta.dy.abs())return;
      final i=hit(event.localPosition*scale);
      if(i<0)return;
      GestureBinding.instance.pointerSignalResolver.register(event,(_)=>edit((){
        selected=i;
        final photo=model.photos[i],rect=model.frames[i].photo;
        photo.zoom=(photo.zoom*(event.scrollDelta.dy<0?1.1:1/1.1)).clamp(1.0,5.0);
        photo.focus=photo.crop(rect).center;
      },'wheel$i'));
    }:null,child:GestureDetector(key:const Key('collage-board'),
      onLongPressStart:(d){
        if(busy||current==null)return;
        final source=hit(d.localPosition*scale);
        if(source>=0)update((){selected=moving=target=source;});
      },
      onLongPressMoveUpdate:(d){
        if(moving>=0)update(()=>target=hit(d.localPosition*scale));
      },
      onLongPressCancel:()=>update(cancelMove),
      onLongPressEnd:(d){
        final a=moving,b=hit(d.localPosition*scale);
        update(cancelMove);
        if(a<0||b<0||a==b||current==null||a>=model.photos.length)return;
        edit((){
          final photo=model.photos[a];model.photos[a]=model.photos[b];model.photos[b]=photo;selected=b;
          if(model.backdrop==a){model.backdrop=b;}else if(model.backdrop==b){model.backdrop=a;}
        });
      },
      onSecondaryTapUp:_desktop?(d)async{
        if(busy||current==null)return;
        final i=hit(d.localPosition*scale);
        if(i<0)return;
        final p=model.photos[i];
        final overlay=Overlay.of(context).context.findRenderObject()! as RenderBox;
        final point=overlay.globalToLocal(d.globalPosition);
        final reset=await showMenu<bool>(context:context,
          position:RelativeRect.fromRect(point&const Size(1,1),Offset.zero&overlay.size),
          items:[PopupMenuItem(value:true,child:Text(tr('Reset zoom')))]);
        if(mounted&&reset==true&&model.photos.contains(p))edit(p.reset);
      }:null,behavior:HitTestBehavior.opaque,
      onTapUp:(d){
        if(busy)return;
        if(current==null){pick('New');return;}
        final index=hit(d.localPosition*scale);
        if(index>=0)update((){selected=index;tab=1;});
      },
      onScaleStart:(d){
        endCropGesture();
        if(busy||current==null)return;
        touched=hit(d.localFocalPoint*scale);
        if(touched<0)return;
        update(()=>selected=touched);
        final frame=model.frames[touched];
        cropPhoto=current;cropFrame=frame;
        continuous=null;
        startZoom=current!.zoom;startFocus=current!.crop(frame.photo).center;
        startPoint=frame.local(d.localFocalPoint*scale)-frame.photo.center;
      },
      onScaleUpdate:(d){
        // A second pointer can change the collage while the original
        // recognizer remains active. Never crop a different photo or frame
        // using the old gesture anchor, or index a removed photo.
        if(busy||touched<0||touched>=model.photos.length||
            selected!=touched||!identical(current,cropPhoto)){
          endCropGesture();return;
        }
        final frame=model.frames[touched],p=cropPhoto!;
        if(frame.frame!=cropFrame!.frame||frame.angle!=cropFrame!.angle||
            frame.photo!=cropFrame!.photo){
          endCropGesture();return;
        }
        final point=frame.local(d.localFocalPoint*scale)-frame.photo.center;
        update((){
          if(continuous!='gesture')remember('gesture');
          p.zoom=(startZoom*d.scale).clamp(1.0,5.0).toDouble();
          final delta=p.sourceDelta(startPoint*(p.zoom/startZoom)-point)/p.scale(frame.photo);
          p.focus=startFocus+Offset(delta.dx/p.size.width,delta.dy/p.size.height);
          p.focus=p.crop(frame.photo).center;
        });
      },
      onScaleEnd:(_)=>endCropGesture(),
      child:ClipRect(child:Stack(fit:StackFit.expand,children:[
        CustomPaint(painter:_BoardPainter(model,selected:current==null?-1:target>=0?target:selected)),
        if(ink&&current!=null)_CollageInkView(model),
        if(resizing&&model.style<8&&current!=null)handles(scale),
      ])),
    )),_nudgeKeys((delta){
      final p=current;
      if(p==null||busy||touched>=0)return;
      final rect=model.frames[selected].photo;
      edit((){
        final shift=p.sourceDelta(delta);
        p.focus-=Offset(shift.dx/p.size.width,shift.dy/p.size.height);
        p.focus=p.crop(rect).center;
      });
    }));
  })));
  Duration get choiceMotion=>_visualMotionConserve(context,widget.conserveMotion)?Duration.zero:_motion(context,_Motion.fast);
  Widget stylePicker()=>_collageRail(context,ListView.separated(scrollDirection:Axis.horizontal,
    padding:_desktop?const EdgeInsets.symmetric(horizontal:_WinSpace.panel,vertical:_WinSpace.micro):const EdgeInsets.symmetric(horizontal:10,vertical:6),
    separatorBuilder:(_,i)=>SizedBox(width:_desktop?_gap:5),itemCount:_styles.length,
    itemBuilder:(_,i)=>_collageLayoutChoice(context,model,i,selected:model.style==i,
      duration:choiceMotion,onTap:()=>edit((){model.style=i;model.custom=null;}))));
  Widget spacing(){
    final val=[model.margin,model.gap,model.radius][tool];
    return Column(mainAxisAlignment:MainAxisAlignment.center,children:[
      _collageToolRow([
        for(int i=0;i<3;i++)TextButton(onPressed:()=>update(()=>tool=i),
          child:Text(['Margin','Gap','Corners'][i],style:TextStyle(color:tool==i?_accentInk:_secondaryText))),
      ],alignment:MainAxisAlignment.spaceEvenly),
      Row(children:[
        Expanded(child:Slider(value:val,max:[100.0,58.0,80.0][tool],onChanged:(x)=>edit((){
          if(tool!=2)model.custom=null;
          if(tool==0)model.margin=x;else if(tool==1)model.gap=x;else model.radius=x;
        },'spacing$tool'))),
        Padding(padding:const EdgeInsets.only(right:8),child:Text('${val.round()} px')),
      ]),
    ]);
  }
  Widget papers()=>_collageRail(context,ListView.separated(scrollDirection:Axis.horizontal,
    padding:_desktop?const EdgeInsets.symmetric(horizontal:_WinSpace.panel,vertical:_WinSpace.micro):const EdgeInsets.symmetric(horizontal:10,vertical:6),
    separatorBuilder:(_,i)=>SizedBox(width:_desktop?_gap:5),itemCount:_papers.length,
    itemBuilder:(_,i)=>paperChoice(i)));
  Widget paperChoice(int i)=>_CollageChoiceTile(label:_papers[i],
      width:_collageChoiceWidth(context,_papers[i],82),
      selected:model.paper==i,duration:choiceMotion,onTap:()=>edit((){model.paper=i;model.background=null;model.blur=false;}),
      preview:Container(width:42,height:42,decoration:BoxDecoration(shape:BoxShape.circle,color:Color(_colors[i]),
        border:Border.all(color:model.paper==i?_accentInk:_hairline,width:3)),child:model.paper==i?
          _StudioIcon(Icons.check,color:i==1?Colors.white:Colors.black):null));
  Widget choiceGrid(bool layouts){
    final labels=layouts?_styles:_papers;
    final extent=labels.fold<double>(84,(width,label)=>
      math.max(width,_collageChoiceWidth(context,label,84)));
    return LayoutBuilder(builder:(_,box){
      const gap=_WinSpace.related;
      final columns=math.max(1,((box.maxWidth-2*_WinSpace.panel+gap)/(extent+gap)).floor());
      return GridView.builder(key:PageStorageKey('collage-choices-$tab'),
        primary:false,padding:_WinSpace.panelInsets,
        gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:columns,
          crossAxisSpacing:gap,mainAxisSpacing:gap,
          mainAxisExtent:(layouts?84:66)+MediaQuery.textScalerOf(context).scale(13)*1.5),
        itemCount:labels.length,itemBuilder:(_,i)=>layouts?
          _collageLayoutChoice(context,model,i,selected:model.style==i,
            duration:choiceMotion,onTap:()=>edit((){model.style=i;model.custom=null;})):paperChoice(i));
    });
  }
  Widget cropTools(){
    final p=current;
    if(p==null)return Center(child:TextButton(onPressed:()=>pick('New'),child:Text(tr('Choose 2–12 photos'))));
    return _collageCropControls(position:selected+1,count:model.count,zoom:p.zoom,
      previous:()=>reorder(-1),next:()=>reorder(1),replace:()=>pick('Replace'),
      remove:model.count>2?remove:null,onZoom:(v)=>edit((){
        p.zoom=v;p.focus=p.crop(model.frames[selected].photo).center;
      },'zoom$selected'),reset:()=>edit(p.reset));
  }
  @override Widget build(BuildContext context){
    final empty=current==null;
    return CallbackShortcuts(bindings:{
      const SingleActivator(LogicalKeyboardKey.keyZ,control:true):()=>history(false),
      const SingleActivator(LogicalKeyboardKey.keyY,control:true):()=>history(true),
    },child:Focus(autofocus:true,child:PopScope(canPop:!busy,child:Scaffold(
      appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr('Collage')),actions:[
        PopupMenuButton<int>(tooltip:tr('Tools'),enabled:!busy,
          popUpAnimationStyle:widget.conserveMotion||!_decorativeMotionEnabled(context)?
            AnimationStyle.noAnimation:AnimationStyle(duration:const Duration(milliseconds:_Motion.fast)),
          onCanceled:()=>toolsRoute=null,
          onSelected:(value){
            final exit=toolsRoute?.completed;toolsRoute=null;
            switch(value){
              case 0:history(false);
              case 1:history(true);
              case 2:edit((){model.custom=null;model.landscape=!model.landscape;});
              case 3:smart();
              case 9:creative();
              case 7:adjustments(menuExit:exit);
              case 8:update(()=>ink=!ink);
              case 5:saveCollage(menuExit:exit);
                case 10:saveCollage(menuExit:exit,asCopy:true);
              case 6:chooseSavedCollage(menuExit:exit);
              case 4:update(()=>resizing=!resizing);
            }
          },itemBuilder:(_){toolsRoute=null;return [
            PopupMenuItem(value:9,enabled:!empty,child:Text(tr('Text and borders'))),
            PopupMenuItem(value:7,enabled:!empty,child:Text(tr('Adjustments'))),
            CheckedPopupMenuItem(value:8,enabled:!empty,checked:ink,child:Text(tr('E Ink preview'))),
            PopupMenuItem(value:5,enabled:!empty,child:Builder(builder:(ctx){
              toolsRoute=ModalRoute.of(ctx);return Text(tr('Save collage'));
            })),
            if(model.savedId!=null)PopupMenuItem(value:10,child:Builder(builder:(ctx){
                  toolsRoute=ModalRoute.of(ctx);return Text(tr('Save as'));
                })),
                PopupMenuItem(value:6,child:Builder(builder:(ctx){
              toolsRoute=ModalRoute.of(ctx);return Text(tr('Saved collages'));
            })),
            PopupMenuItem(value:3,enabled:!empty,child:Text(tr('Smart layout'))),
            CheckedPopupMenuItem(value:4,checked:resizing,enabled:resizing||(!empty&&model.style<8),child:Text(tr('Resize sections'))),
            PopupMenuItem(value:0,enabled:past.isNotEmpty,child:Text(tr('Undo'))),
            PopupMenuItem(value:1,enabled:future.isNotEmpty,child:Text(tr('Redo'))),
            PopupMenuItem(value:2,child:Text(tr(model.landscape?'Portrait':'Landscape'))),
          ];}),
        // Shuffle is a contextual arrangement action, not part of the
        // caption's text width. It must never resize the collage itself.
        if(model.style>=8)IconButton(tooltip:tr('Shuffle'),icon:const _StudioIcon(Icons.shuffle),
          onPressed:busy?null:()=>edit(()=>model.seed++)),
        if(empty)TextButton.icon(key:const ValueKey('collage-library'),
          onPressed:busy?null:()=>pick('Library/New'),
          icon:const _StudioIcon(Icons.photo_library_outlined),label:Text(tr('Library')))
        else _PhotoActionMenu(enabled:!busy,conserveMotion:widget.conserveMotion,
          icon:const _StudioIcon(Icons.photo_library_outlined),tooltip:tr('Library'),
          onSelected:(action,exit)=>pick('Library/$action',menuExit:exit),items:[
            if(model.count<12)('Add','Add photos'),
            ('Replace','Replace photo'),
            ('New','Replace all photos'),
          ]),
        if(!empty)_PhotoActionMenu(enabled:!busy,conserveMotion:widget.conserveMotion,
          icon:const _StudioIcon(Icons.add_photo_alternate_outlined),tooltip:tr('Add photos'),
          onSelected:(action,exit)=>pick(action,menuExit:exit),items:[
            if(model.count<12)('Add','Add photos'),
            ('New','Replace all photos'),
          ]),
      ]),
      // Pointer absorption alone leaves keyboard-focused buttons active.
      // Freeze all collage tools until the native preparation completes.
      body:SafeArea(child:ExcludeFocus(excluding:busy,child:Padding(padding:_desktop?const EdgeInsets.fromLTRB(12,4,12,12):const EdgeInsets.fromLTRB(12,4,12,10),
        child:LayoutBuilder(builder:(context,box){
          final workstation=_desktop&&box.maxWidth>=900;
          final wide=workstation||box.maxWidth>=500&&box.maxWidth>box.maxHeight*1.25;
          final hint=tr(empty?'Sample layout · Choose photos to begin':
            _desktop?'Drag to frame · Photo zoom slider':'Drag to frame · Pinch to zoom');
          final captionStyle=TextStyle(fontSize:13,color:_secondaryText);
          Widget statusRow()=>ConstrainedBox(constraints:const BoxConstraints(minHeight:46),
            child:Center(child:Tooltip(
              message:busy||empty?'':tr('Hold and drag to swap'),
              child:Text(busy?status:hint,textAlign:TextAlign.center,style:captionStyle))));
          Widget caption(double height)=>SizedBox(height:height,child:Center(
            child:SingleChildScrollView(key:ValueKey(busy),child:statusRow())));
          double portraitCaptionHeight(){
            // Reserve the amount needed for this window, language, text
            // scale and draft state, not whichever message happens to be
            // visible this frame. Long status text can scroll independently.
            final style=DefaultTextStyle.of(context).style.merge(captionStyle);
            final painter=TextPainter(textDirection:Directionality.of(context),
              textScaler:MediaQuery.textScalerOf(context));
            double height=46;
            for(final message in [hint,tr('Opening photos…'),tr('Preparing collage…'),
                trFormat('Preparing photo {current} of {total}',{'current':12,'total':12})]){
              painter.text=TextSpan(text:message,style:style);
              painter.layout(maxWidth:box.maxWidth);
              height=math.max(height,painter.height.ceilToDouble());
            }
            painter.dispose();
            return math.min(box.maxHeight*.25,height);
          }
          final grid=workstation&&(tab==0||tab==3);
          final dock=_collageToolDock(context,expandedChoices:grid,
            tools:grid?choiceGrid(tab==0):[stylePicker,cropTools,spacing,papers][tab](),
            tab:tab,onTab:(i)=>update(()=>tab=i),bounded:wide,
            animateControls:!_visualMotionConserve(context,widget.conserveMotion)&&!highContrast);
          final action=FilledButton.icon(icon:_StudioIcon(empty?Icons.collections_outlined:Icons.arrow_forward),
            onPressed:busy?null:empty?()=>pick('New'):finish,
            label:Text(tr(empty?'Choose 2–12 photos':'Open in editor'),textAlign:TextAlign.center));
          if(wide){
            // Reserve the caption area throughout tool and preparation
            // changes; the 3:4 board never shrinks when the status wraps.
            final captionHeight=math.min(box.maxHeight*.34,
              math.max(48.0,MediaQuery.textScalerOf(context).scale(13)*2.8));
            // On a desktop-sized workstation, give the artwork the
            // available canvas rather than devoting 60% of the window to
            // short tool rails. Grow the dock with text scale, retaining
            // the existing split for smaller windows and Android.
            final dockWidth=math.min((box.maxWidth-12)*.6,
              math.max((box.maxWidth*.30).clamp(360.0,480.0).toDouble(),320*MediaQuery.textScalerOf(context).scale(16)/16));
            final controls=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Expanded(child:AbsorbPointer(absorbing:busy,child:dock)),
              const SizedBox(height:10),
              action,
            ]);
            return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Expanded(flex:workstation?1:2,child:Column(children:[
                Expanded(child:AbsorbPointer(absorbing:busy,child:board())),
                // Preparation locks the tools, but long translated progress
                // messages may still be scrolled to read them in full.
                caption(captionHeight),
              ])),
              const SizedBox(width:12),
              if(workstation)SizedBox(key:const ValueKey('windows-collage-tool-panel'),
                width:dockWidth,child:controls)
              else Expanded(flex:3,child:controls),
            ]);
          }
          // Very short Windows windows cannot fit the complete tab dock,
          // caption and magnified action plus the canvas at once. Keep the
          // artwork above a scrollable, intact control sequence instead
          // of giving the board a negative height or clipping the action.
          if(_desktop&&box.maxHeight<math.max(360.0,260+5*MediaQuery.textScalerOf(context).scale(16))){
            return SingleChildScrollView(key:const ValueKey('windows-collage-short-workspace'),
              child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                SizedBox(height:math.max(120.0,math.min(220.0,box.maxHeight*.65)),
                  child:AbsorbPointer(absorbing:busy,child:board())),
                caption(portraitCaptionHeight()),
                AbsorbPointer(absorbing:busy,child:dock),
                const SizedBox(height:_WinSpace.related),action,
              ]));
          }
          // Portrait also keeps the board and dock still throughout a
          // status change. Only the locked editing surfaces absorb input.
          return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Expanded(child:AbsorbPointer(absorbing:busy,child:board())),
            caption(portraitCaptionHeight()),
            AbsorbPointer(absorbing:busy,child:dock),const SizedBox(height:10),action,
          ]);
        }))))))));
  }
}

// Pick from the same collections and thumbnail queues as Library. Preserve
// insertion order across filters and do not render proofs while browsing.
class _CollageLibrary extends StatefulWidget {
  final int minimum,maximum;
  final String action;
  final _Collage? board;
  const _CollageLibrary(this.action,this.minimum,this.maximum,{this.board});
  @override State<_CollageLibrary> createState()=>_CollageLibraryState();
}

class _CollageLibraryState extends State<_CollageLibrary>{
  final projects=_ProjectPreviews();
  final saved=_SavedThumbnailCache(48);
  final chosen=<_RowData>[];
  final search=TextEditingController();
  List<_RowData>? rows;
  bool failed=false;
  String kind='all';

  @override void initState(){
    super.initState();
    unawaited(load());
  }
  @override void dispose(){
    search.dispose();
    projects.clear();
    saved.clear();
    super.dispose();
  }
  Future<void> load()async{
    try{
      final index=jsonDecode((await bridge.invokeMethod<String>('libraryIndex'))!) as Map;
      if(!mounted)return;
      final records=libraryRecords((await bridge.invokeMethod<List>('projects',true))!,index)
        ..sort((a,b)=>(b['date'] as int).compareTo(a['date'] as int));
      if(mounted)setState(()=>rows=records);
    }catch(_){
      if(mounted)setState(()=>failed=true);
    }
  }

  Widget thumbnail(_RowData row){
    if(row['kind']=='project')return projects.image(row['row'],360,enabled:true);
    final key="${row['kind']}/${row['id']}";
    return saved.queue.tile(key,cached:saved.containsKey(key),
      read:()=>saved.load(row['id'],row['kind']=='favorite',identity:key),
      paint:(future)=>FutureBuilder<Uint8List?>(future:future,initialData:saved.readyBytes(key),
        builder:(_,snapshot){
          const missing=Center(child:_StudioIcon(Icons.broken_image_outlined));
          final bytes=snapshot.data;
          if(bytes==null)return snapshot.connectionState==ConnectionState.done
            ?missing:const Center(child:_StudioIcon(Icons.photo_outlined));
          return Image.memory(bytes,fit:BoxFit.contain,cacheWidth:360,errorBuilder:(_,__,___)=>missing);
        }));
  }

  static const labels={'all':'All','project':'Projects','favorite':'Favourites','sent':'Sent'};
  Widget tile(_RowData row){
    final index=chosen.indexOf(row);
    final selected=index>=0;
    final enabled=selected||chosen.length<widget.maximum||widget.maximum==1;
    final name=row['name'] as String;
    final collection=tr(labels[row['kind']]!);
    void toggle()=>setState((){
      if(selected){chosen.removeAt(index);return;}
      if(widget.maximum==1)chosen.clear();
      chosen.add(row);
    });
    final theme=Theme.of(context);
    // Reserve the same caption lines for every desktop tile so the
    // artwork gutter stays aligned as names wrap or previews arrive.
    Widget caption(String text,TextStyle? style,int lines){
      final measure=TextPainter(text:TextSpan(text:List.filled(lines,text).join('\n'),style:style),
        maxLines:lines,textScaler:MediaQuery.textScalerOf(context),
        textDirection:Directionality.of(context))..layout();
      final height=measure.height.ceilToDouble();measure.dispose();
      return SizedBox(height:height,child:Text(text,style:style,maxLines:lines,
        overflow:TextOverflow.ellipsis,textAlign:TextAlign.start));
    }
    return Semantics(key:ValueKey("collage-source-${row['kind']}-${row['id']}"),
      button:true,selected:selected,enabled:enabled,label:'$name · $collection',
      value:selected?'${index+1}':null,
      child:Material(color:selected?_lilacWash:surface,
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8),
          side:BorderSide(color:selected?_accentInk:_hairline,width:selected?2:1)),
        clipBehavior:Clip.antiAlias,child:InkWell(onTap:enabled?toggle:null,
          child:ExcludeSemantics(child:Stack(fit:StackFit.expand,children:[
            Padding(padding:const EdgeInsets.all(_gap),child:Column(
              crossAxisAlignment:_desktop?CrossAxisAlignment.stretch:CrossAxisAlignment.center,children:[
              Expanded(child:SizedBox.expand(child:thumbnail(row))),
              const SizedBox(height:4),
              if(_desktop)...[
                Tooltip(message:name,child:caption(name,theme.textTheme.titleSmall,2)),
                const SizedBox(height:_WinSpace.micro),
                caption(collection,theme.textTheme.bodySmall?.copyWith(color:theme.colorScheme.onSurfaceVariant),
                  MediaQuery.textScalerOf(context).scale(16)>20.8?2:1),
              ]else...[
                Text(name,maxLines:1,overflow:TextOverflow.ellipsis),
                Text(collection,style:theme.textTheme.labelMedium,maxLines:1,overflow:TextOverflow.ellipsis),
              ],
            ])),
            if(selected)PositionedDirectional(top:6,end:6,child:CircleAvatar(
              backgroundColor:Theme.of(context).colorScheme.primary,
              foregroundColor:Theme.of(context).colorScheme.onPrimary,child:Text('${index+1}'))),
          ])))));
  }

  @override Widget build(BuildContext context){
    final query=search.text.trim().toLowerCase();
    final visible=rows?.where((r)=>(kind=='all'||kind==r['kind'])&&
      "${r['name']} ${r['album']??''}".toLowerCase().contains(query)).toList()??<_RowData>[];
    final max=widget.maximum;
    final scale=MediaQuery.textScalerOf(context).scale(16);
    final searchField=TextField(
      key:_desktop?const ValueKey('collage-library-search'):null,
      controller:search,onChanged:(_)=>setState((){}),
      decoration:InputDecoration(labelText:tr('Search photos and albums'),
        suffixIcon:query.isEmpty?null:IconButton(tooltip:tr('Clear filters'),
          onPressed:()=>setState(search.clear),icon:const _StudioIcon(Icons.close))));
    final filters=_desktop?LayoutBuilder(builder:(context,box){
      final collection=DropdownButtonFormField<String>(
        key:const ValueKey('collage-library-collection'),
        initialValue:kind,isExpanded:true,
        decoration:InputDecoration(labelText:tr('Collection')),
        items:[for(final e in labels.entries)DropdownMenuItem(
          value:e.key,child:Text(tr(e.value)))],
        onChanged:(v){if(v!=null)setState(()=>kind=v);});
      final paired=box.maxWidth>=math.max(520.0,34*scale);
      if(!paired)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        collection,const SizedBox(height:_WinSpace.related),searchField,
      ]);
      return Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        SizedBox(width:math.min(280*scale/16,box.maxWidth*.38),child:collection),
        const SizedBox(width:_WinSpace.related),Expanded(child:searchField),
      ]);
    }):Row(children:[
      PopupMenuButton<String>(tooltip:tr('Library'),initialValue:kind,
        onSelected:(v)=>setState(()=>kind=v),
        itemBuilder:(_)=>[for(final e in labels.entries)CheckedPopupMenuItem(
          value:e.key,checked:kind==e.key,child:Text(tr(e.value)))],
        child:ConstrainedBox(constraints:const BoxConstraints(minHeight:48,maxWidth:144),
          child:Row(mainAxisSize:MainAxisSize.min,children:[
            Flexible(child:Text(tr(labels[kind]!),maxLines:1,overflow:TextOverflow.ellipsis)),
            const _StudioIcon(Icons.arrow_drop_down),
          ]))),
      const SizedBox(width:_gap),
      Expanded(child:searchField),
    ]);
    final grid=failed?Center(child:SingleChildScrollView(child:TextButton(
      onPressed:(){setState(()=>failed=false);unawaited(load());},
      child:Text(tr('Could not load photos')+' · '+tr('Retry'))))):
      visible.isEmpty?AndroidLibraryStatus(busy:rows==null,label:tr(rows?.isEmpty==true?
        'No recent projects':'No matching projects'),clear:query.isEmpty&&kind=='all'?null:
        ()=>setState((){search.clear();kind='all';})):
      GridView.builder(key:ValueKey((kind,query)),itemCount:visible.length,
        gridDelegate:SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:_desktop?212:180,
          mainAxisExtent:148+scale*3,crossAxisSpacing:_gap,mainAxisSpacing:_gap),
        itemBuilder:(_,i){
          final row=visible[i],child=tile(row);
          if(!_desktop)return child;
          return Draggable<_RowData>(data:row,
            feedback:Material(child:Padding(padding:const EdgeInsets.all(8),child:Text(row['name'] as String))),
            child:child);
        });
    return Scaffold(appBar:AppBar(title:Text(tr('Library')),
      toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null),
      body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1440),
        child:Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:LayoutBuilder(
          builder:(_,box)=>Column(children:[
            ConstrainedBox(constraints:BoxConstraints(maxHeight:box.maxHeight*.34),
              child:SingleChildScrollView(primary:false,child:Padding(
                padding:const EdgeInsets.symmetric(vertical:_gap),child:filters))),
            Expanded(child:_desktop&&box.maxWidth>=820&&widget.board!=null?
              Row(children:[Expanded(child:grid),const SizedBox(width:12),
                SizedBox(width:200,child:DragTarget<_RowData>(
                  onWillAcceptWithDetails:(d)=>!chosen.contains(d.data)&&(chosen.length<max||max==1),
                  onAcceptWithDetails:(d)=>setState((){
                    if(max==1)chosen.clear();
                    chosen.add(d.data);
                  }),
                  builder:(_,over,__)=>Card(color:over.isEmpty?null:Theme.of(context).colorScheme.primaryContainer,
                    child:Column(children:[
                      Expanded(child:Center(child:AspectRatio(aspectRatio:widget.board!.canvas.aspectRatio,
                        child:CustomPaint(painter:_BoardPainter(widget.board!))))),
                      Flexible(child:ListView(children:[
                        ListTile(leading:const _StudioIcon(Icons.add_photo_alternate_outlined),title:Text(tr(widget.action))),
                        for(final row in chosen)ListTile(title:Text(row['name'] as String),
                          onTap:()=>setState(()=>chosen.remove(row))),
                      ])),
                    ])),
                ))]):grid),
            ConstrainedBox(constraints:BoxConstraints(maxHeight:box.maxHeight*.32),
              child:SingleChildScrollView(primary:false,child:Padding(
                padding:const EdgeInsets.symmetric(vertical:_gap),child:Row(children:[
                  Flexible(child:Semantics(liveRegion:true,child:Text('${chosen.length} / $max'))),
                  const SizedBox(width:_gap),
                  Expanded(flex:2,child:Align(alignment:AlignmentDirectional.centerEnd,
                    child:FilledButton(key:const ValueKey('collage-library-confirm'),
                      onPressed:chosen.length<widget.minimum?null:()=>Navigator.pop(context,chosen),
                      child:Text(tr(widget.action),textAlign:TextAlign.center)))),
                ])))),
          ])))))));
  }
}

Future<String?> showSavedCollages(BuildContext context,{required bool conserveMotion,CollageStore? store})async{
  try{
    final storage=store??CollageStore.local(),rows=await storage.list();
    if(!context.mounted||ModalRoute.isCurrentOf(context)!=true)return null;
    return await _motionActionDialog<String>(context,(ctx)=>StatefulBuilder(
      builder:(ctx,refresh){
        Future<void> removeBoard(String key,String name)async{
          final confirm=await _motionActionDialog<bool>(ctx,(dialog){
            final actions=[
              TextButton(autofocus:_desktop,onPressed:()=>Navigator.pop(dialog),child:Text(tr('Cancel'))),
              FilledButton(onPressed:()=>Navigator.pop(dialog,true),
                style:_desktop?FilledButton.styleFrom(backgroundColor:Theme.of(dialog).colorScheme.error,
                  foregroundColor:Theme.of(dialog).colorScheme.onError):null,child:Text(tr('Delete'))),
            ];
            if(_desktop)return DesktopFormDialog(title:tr('Delete'),width:400,content:Text(name),actions:actions);
            return AlertDialog(title:Text(tr('Delete')),content:Text(name),scrollable:true,actions:actions);
          },conserveMotion:conserveMotion);
          if(confirm!=true||!ctx.mounted||ModalRoute.isCurrentOf(ctx)!=true)return;
          try{
            await storage.remove(key);
            _deletedBoards.add(key);
            if(_draftCollage.savedId==key){_draftCollage.savedId=null;_draftCollage.savedName=null;}
            if(ctx.mounted)refresh(()=>rows.removeWhere((r)=>r.$1==key));
          }catch(e){if(ctx.mounted)notice(ctx,e);}
        }
        final theme=Theme.of(ctx);
        final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
        final width=math.min(440.0,MediaQuery.sizeOf(ctx).width-2*(_WinSpace.panel+_WinSpace.group));
        final paired=width>=math.max(360.0,270*scale);
        final content=SizedBox(width:440,
          height:rows.isEmpty?null:math.min(360.0,MediaQuery.sizeOf(ctx).height*.45),
          child:rows.isEmpty?Text(tr('No recent projects')):
          ListView.builder(primary:_desktop?false:null,itemCount:rows.length,itemBuilder:(_,i){
            final (key,name)=rows[i];
            final date=DateTime.fromMicrosecondsSinceEpoch(int.parse(key)).toString().substring(0,16);
            final delete=IconButton(tooltip:tr('Delete'),icon:const _StudioIcon(Icons.delete_outline),
                onPressed:()=>removeBoard(key,name));
            if(!_desktop)return ListTile(title:Text(name),subtitle:Text(date),
              onTap:()=>Navigator.pop(ctx,key),trailing:delete);
            final commands=Wrap(key:ValueKey('windows-collage-commands-$key'),
              spacing:_WinSpace.related,runSpacing:_WinSpace.micro,
              crossAxisAlignment:WrapCrossAlignment.center,children:[
                OutlinedButton(key:ValueKey('windows-collage-open-$key'),
                  onPressed:()=>Navigator.pop(ctx,key),child:Text(tr('Open'))),
                delete,
              ]);
            final stamp=Text(date,key:ValueKey('windows-collage-date-$key'),
              textDirection:TextDirection.ltr,
              style:theme.textTheme.bodySmall?.copyWith(
                color:highContrast?theme.colorScheme.onSurface:theme.colorScheme.onSurfaceVariant,
                fontFeatures:const [ui.FontFeature.tabularFigures()]));
            return ListTile(key:ValueKey('windows-collage-row-$key'),
              contentPadding:const EdgeInsets.symmetric(horizontal:_WinSpace.related,vertical:_WinSpace.micro),
              title:Text(name,style:theme.textTheme.titleSmall),
              subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
                stamp,
                if(!paired)...[const SizedBox(height:_WinSpace.related),commands],
              ]),
              trailing:paired?commands:null,
              onTap:()=>Navigator.pop(ctx,key));
          }));
        final actions=[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel')))];
        if(_desktop)return DesktopFormDialog(title:tr('Saved collages'),width:440,content:content,actions:actions);
        return AlertDialog(title:Text(tr('Saved collages')),content:content,actions:actions);
      }),conserveMotion:conserveMotion);
  }catch(e){if(context.mounted)notice(context,e);return null;}
}

class _CollageInkView extends StatefulWidget{
  final _Collage model;
  const _CollageInkView(this.model);
  @override State<_CollageInkView> createState()=>_CollageInkViewState();
}
class _CollageInkViewState extends State<_CollageInkView>{
  Timer? delay;
  int token=0;
  ui.Image? proof;
  bool failed=false;
  @override void initState(){super.initState();refresh();}
  @override void didUpdateWidget(_CollageInkView old){super.didUpdateWidget(old);refresh();}
  void refresh(){
    final ticket=++token;
    delay?.cancel();
    proof?.dispose();proof=null;failed=false;
    delay=Timer(const Duration(milliseconds:160),()async{
      try{
        final board=widget.model;
        final size=board.canvas/2;
        final recorder=ui.PictureRecorder();
        _BoardPainter(board).paint(Canvas(recorder),size);
        final picture=recorder.endRecording();
        final w=size.width.toInt(),h=size.height.toInt();
        late ByteData data;
        try{
          final image=await picture.toImage(w,h);
          try{data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;}
          finally{image.dispose();}
        }finally{picture.dispose();}
        if(!mounted||token!=ticket)return;
        final pixels=await compute(collageInk,(data.buffer.asUint8List(),w));
        if(!mounted||token!=ticket)return;
        ui.decodeImageFromPixels(pixels,w,h,ui.PixelFormat.rgba8888,(image){
          if(!mounted||token!=ticket){image.dispose();return;}
          setState(()=>proof=image);
        });
      }catch(_){if(mounted&&token==ticket)setState(()=>failed=true);}
    });
  }
  @override void dispose(){delay?.cancel();proof?.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>IgnorePointer(child:proof!=null?
    RawImage(image:proof,fit:BoxFit.fill):Align(alignment:Alignment.topRight,
      child:Card(child:Padding(padding:const EdgeInsets.all(8),child:failed?
        Text(tr('Preview unavailable')):const SizedBox.square(dimension:16,child:CircularProgressIndicator())))));
}
