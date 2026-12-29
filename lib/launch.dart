part of 'main.dart';

// The same facet geometry as drawable/art.xml, in its original coordinates.
class _CrystalFlight extends CustomPainter {
  final Animation<double> progress;
  _CrystalFlight(this.progress):super(repaint:progress);
  static const _mesh=<List<int>>[
    [0xc7B984EC,149,254,493,469,615,695,324,743],
    [0xc7B984EC,607,723,409,785,339,1032,535,882],
    [0xa6CE9EFF,149,254,310,354,249,370],
    [0xbdF9EFFF,149,254,249,370,194,380],
    [0xd4B28BDD,194,380,249,370,230,480],
    [0xebE9CBFF,249,370,310,354,347,462],
    [0xa6995EDA,310,354,425,426,347,462],
    [0xbdB9DBFF,249,370,347,462,230,480],
    [0xd47626B5,230,480,347,462,354,578],
    [0xebC492FB,347,462,425,426,429,531],
    [0xa6EBD6FF,425,426,493,469,429,531],
    [0xbdF2C6EC,429,531,493,469,499,594],
    [0xd4934DCA,347,462,429,531,354,578],
    [0xebEEDAFF,354,578,429,531,499,594],
    [0xa6B67FFF,230,480,354,578,274,603],
    [0xbdF7C9E7,274,603,354,578,364,672],
    [0xd48D4DC9,274,603,364,672,324,743],
    [0xebE1CAF7,324,743,364,672,444,723],
    [0xa69856DA,364,672,354,578,480,654],
    [0xbdCEA0FA,354,578,499,594,480,654],
    [0xd4B98EDC,364,672,480,654,444,723],
    [0xeb6621A6,444,723,480,654,615,695],
    [0xa67F35BE,480,654,499,594,615,695],
    [0xbdB582E7,499,594,493,469,615,695],
    [0xd4EAD3FF,607,723,409,785,482,820],
    [0xebB6A5F4,409,785,375,909,482,820],
    [0xa69B54D6,482,820,375,909,455,891],
    [0xbd6D22AE,455,891,375,909,339,1032],
    [0xd4AB69E6,339,1032,455,891,535,882],
    [0xebFFD5F4,535,882,455,891,482,820],
    [0xa6BC86ED,535,882,482,820,607,723],
    [0xc7B984EC,1105,254,761,469,639,695,930,743],
    [0xc7B984EC,647,723,845,785,915,1032,719,882],
    [0xa6CE9EFF,1105,254,944,354,1005,370],
    [0xbdF9EFFF,1105,254,1005,370,1060,380],
    [0xd4B28BDD,1060,380,1005,370,1024,480],
    [0xebE9CBFF,1005,370,944,354,907,462],
    [0xa6995EDA,944,354,829,426,907,462],
    [0xbdA06AD3,1005,370,907,462,1024,480],
    [0xd47626B5,1024,480,907,462,900,578],
    [0xebC492FB,907,462,829,426,825,531],
    [0xa6EBD6FF,829,426,761,469,825,531],
    [0xbdF2C6EC,825,531,761,469,755,594],
    [0xd4934DCA,907,462,825,531,900,578],
    [0xebEEDAFF,900,578,825,531,755,594],
    [0xa6B9DBFF,1024,480,900,578,980,603],
    [0xbdF7C9E7,980,603,900,578,890,672],
    [0xd48D4DC9,980,603,890,672,930,743],
    [0xebE1CAF7,930,743,890,672,810,723],
    [0xa69856DA,890,672,900,578,774,654],
    [0xbdCEA0FA,900,578,755,594,774,654],
    [0xd4B98EDC,890,672,774,654,810,723],
    [0xeb6621A6,810,723,774,654,639,695],
    [0xa67F35BE,774,654,755,594,639,695],
    [0xbdB582E7,755,594,761,469,639,695],
    [0xd4EAD3FF,647,723,845,785,772,820],
    [0xebB6A5F4,845,785,879,909,772,820],
    [0xa69B54D6,772,820,879,909,799,891],
    [0xbd6D22AE,799,891,879,909,915,1032],
    [0xd4AB69E6,915,1032,799,891,719,882],
    [0xebFFD5F4,719,882,799,891,772,820],
    [0xa6BC86ED,719,882,772,820,647,723],
    [0xf0FFFAFF,1105,254,1079,327,747,666,683,683],
  ];
  static final _faces=[for(final points in _mesh)
    (paint:Paint()..color=Color(points.first),right:points[1]>627,
      path:Path()..addPolygon([for(int i=1;i<points.length;i+=2)
        Offset((points[i]-627).toDouble(),(points[i+1]-695).toDouble())],true))];

  // Cache the two crystal wings as vector pictures. The flock reuses
  // exactly the same geometry as the hero without reconstructing its paths.
  static final _wings = [
    for (final right in [false, true]) _recordWing(right),
  ];
  static ui.Picture _recordWing(bool right) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final face in _faces) {
      if (face.right == right) canvas.drawPath(face.path, face.paint);
    }
    return recorder.endRecording();
  }

  static final _wordmark = TextPainter(
    text: const TextSpan(text: 'OpenReflection', style: TextStyle(
      color: Color(0xfff8f5fc), fontFamily: 'Roboto', fontSize: 24,
      fontWeight: FontWeight.w600, letterSpacing: -.5)),
    textDirection: TextDirection.ltr, maxLines: 1)..layout();

  // The completed frame is a deliberate low-resolution portrait of the
  // crystal butterfly, with a dark lilac paper field rather than blank cells.
  static const _motif = [
    '00000000',
    '60000006',
    '56000065',
    '45600654',
    '34566543',
    '00366300',
    '04500540',
    '56000065',
    '40000004',
    '00000000',
  ];
  static const _pigments = [
    Color(0xff34283f), Color(0xff4e3464), Color(0xff633e87),
    Color(0xff8d58bb), Color(0xffb07ae7), Color(0xffd3aaff),
    Color(0xfff1d9ff),
  ];
  static final _tileColours = [
    for (var row = 0; row < StartupMosaicTimeline.rows; row++)
      for (var col = 0; col < StartupMosaicTimeline.columns; col++)
        _motif[row][col] == '0'
          ? Color.lerp(const Color(0xff33283f), const Color(0xff493450),
              .32 + .30 * (row / 9) + .15 * ((row + col) % 2))!
          : _pigments[int.parse(_motif[row][col])],
  ];
  static final _pixelPaint = Paint();
  static final _rimPaint = Paint()..style = PaintingStyle.stroke
    ..strokeWidth = 2.3..strokeCap = StrokeCap.round;

  double _phase(double t, double start, double end) =>
      ((t-start)/(end-start)).clamp(0.0,1.0).toDouble();

  static void _butterfly(Canvas canvas, Offset position, double width,
      double angle, double fold, {bool hero = false, double bias = 0}) {
    if (width < .5) return;
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angle);
    canvas.scale(width / 956);
    for (var side = 0; side < 2; side++) {
      canvas.save();
      final individualFold=(fold+(side==0?bias:-bias)).clamp(0.0,1.42).toDouble();
      if (hero) {
        canvas.transform((Matrix4.identity()
          ..setEntry(3,2,.00048)
          ..rotateX(.14*math.sin(angle+fold))
          ..rotateY((side == 0 ? 1.0 : -1.0) * individualFold)).storage);
      } else {
        // Small butterflies need only a planar wingbeat at this scale.
        canvas.scale(math.cos(individualFold).clamp(.20,1.0).toDouble(),1);
      }
      canvas.drawPicture(_wings[side]);
      if(hero){
        // A narrow specular highlight travels across the original facets.
        final glint=Paint();
        var index=0;
        for(final face in _faces){
          if(face.right!=(side==1))continue;
          final phase=individualFold*3.4+index++*2.4+side;
          final strength=math.pow(math.max(0.0,math.cos(phase)),8);
          if(strength>.025)canvas.drawPath(face.path,glint..color=Colors.white.withAlpha((strength*86).round()));
        }
      }
      canvas.restore();
    }
    canvas.restore();
  }

  static Offset _curve(Offset a,Offset b,Offset c,Offset d,double t){
    final v=1-t;
    return a*(v*v*v)+b*(3*v*v*t)+c*(3*v*t*t)+d*(t*t*t);
  }
  static Offset _tangent(Offset a,Offset b,Offset c,Offset d,double t){
    final v=1-t;
    return (b-a)*(3*v*v)+(c-b)*(6*v*t)+(d-c)*(3*t*t);
  }

  @override void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final elapsed = progress.value * StartupMosaicTimeline.duration.inMilliseconds;
    final center = size.center(Offset.zero);
    final unit = math.min(172.0,size.shortestSide*.46);
    final destination = center-Offset(0,unit*.40);
    final rest = center+Offset(0,unit*.82);
    final origin = center+Offset(-unit*.55,unit*1.15);
    final frame = RRect.fromRectAndRadius(Rect.fromCenter(center:destination,
      width:unit*.98,height:unit*.98*4/3),Radius.circular(unit*.075));
    final r = frame.outerRect;
    final grid = r.deflate(5);
    final tileW = grid.width/StartupMosaicTimeline.columns;
    final tileH = grid.height/StartupMosaicTimeline.rows;
    final tileSize = math.min(tileW,tileH);
    Rect tile(int cell) => Rect.fromLTWH(
      grid.left+(cell%StartupMosaicTimeline.columns)*tileW,
      grid.top+(cell~/StartupMosaicTimeline.columns)*tileH,tileW,tileH).deflate(.42);
    final showFrame = Curves.easeOutCubic.transform(_phase(elapsed, 320, 730));
    final settled = StartupMosaicTimeline.settledPixelsAt(elapsed);
    if (showFrame>0) {
      canvas.drawRRect(frame,Paint()..color=const Color(0xff1c1a23).withOpacity(.92*showFrame));
      canvas.drawRRect(frame,_rimPaint..color=accent.withOpacity(.22*showFrame));
      // The bright perimeter records the actual number of landed pixels,
      // echoing the acknowledged progress of Gallery Transfer.
      const radius = 11.0;
      final rad=math.min(radius,frame.tlRadius.x);
      final outline=Path()..moveTo(r.center.dx,r.top)
        ..lineTo(r.right-rad,r.top)
        ..quadraticBezierTo(r.right,r.top,r.right,r.top+rad)
        ..lineTo(r.right,r.bottom-rad)
        ..quadraticBezierTo(r.right,r.bottom,r.right-rad,r.bottom)
        ..lineTo(r.left+rad,r.bottom)
        ..quadraticBezierTo(r.left,r.bottom,r.left,r.bottom-rad)
        ..lineTo(r.left,r.top+rad)
        ..quadraticBezierTo(r.left,r.top,r.left+rad,r.top)..close();
      if (settled>0) {
        final metric=outline.computeMetrics().first;
        canvas.drawPath(metric.extractPath(0,
          metric.length*settled/StartupMosaicTimeline.pixelCount),_rimPaint..color=accent);
      }
    }

    // Every butterfly becomes its own square ink pixel. Rectangles grow
    // during the final 110 ms of landing, never before their flight.
    final order=StartupMosaicTimeline.pixelOrder;
    for (var seq=0;seq<order.length;seq++) {
      final arrival=StartupMosaicTimeline.arrivalAt(seq);
      final amount=Curves.easeOutCubic.transform(_phase(elapsed,arrival-110,arrival));
      if (amount<=0) continue;
      final rect=tile(order[seq]);
      final current=Rect.fromCenter(center:rect.center,
        width:rect.width*amount,height:rect.height*amount);
      canvas.drawRect(current,_pixelPaint..color=_tileColours[order[seq]]);
    }

    // The first, full-size butterfly arrives and visibly collapses into a
    // single bright square before any member of the flock takes off.
    final heroEnd=StartupMosaicTimeline.firstPixelAt;
    if(elapsed<heroEnd) {
      final approach=Curves.easeInOutCubic.transform(_phase(elapsed,0,590));
      final flight=Curves.easeInOutCubic.transform(_phase(elapsed,590,heroEnd-110));
      final morph=Curves.easeInCubic.transform(_phase(elapsed,heroEnd-110,heroEnd));
      final aim=tile(order.first).center;
      // The hero climbs in a loose S, briefly banks, then homes in on
      // the first pixel. Wingbeat, rise and roll have different phases.
      final cycle=elapsed*StartupMosaicTimeline.heroWingHertz*2*math.pi/1000+
        .28*math.sin(elapsed*.013);
      // Match the tangents on either side of the brief hover. The drift
      // tapers into the destination so the hero deposits the exact tile.
      final glide=Offset(unit*.31,-unit*.12);
      final inbound=_curve(origin,origin+Offset(-unit*.05,-unit*.37),
        rest-glide,rest,approach);
      final landing=_curve(rest,rest+glide,
        aim+Offset(unit*.21,unit*.27),aim,flight);
      final drift=unit*.032*(1-flight)*(1-morph);
      final p=(flight==0?inbound:landing)+Offset(
        drift*(math.sin(elapsed*.007)+.30*math.sin(elapsed*.016)),
        drift*(.58*math.sin(elapsed*.010+1.1)+.22*math.sin(cycle)));
      final width=(unit*(.66+.34*approach)*(1-flight)+tileSize*1.4*flight)*(1-morph);
      final wings=1.28*(.5-.5*math.cos(cycle))*(1-.35*morph);
      final bank=(-.10+.24*math.sin(elapsed*.005+.35))*(1-flight);
      _butterfly(canvas,p,width,bank,wings,hero:true,
        bias:.10*math.sin(elapsed*.011)+.04*math.sin(cycle+.7));
    }

    // Individual flights originate all around the frame. Irregular
    // arrivals and a shuffled grid eliminate the artificial print-row wave.
    // Seeded parameters are fixed for the lifetime of the timeline, rather
    // than sampled per paint, so each butterfly has a continuous path.
    for (var seq=1;seq<order.length;seq++) {
      final plan=StartupMosaicTimeline.planAt(seq);
      final arrival=StartupMosaicTimeline.arrivalAt(seq);
      final depart=StartupMosaicTimeline.departureAt(seq);
      if(elapsed<depart||elapsed>=arrival) continue;
      final u=_phase(elapsed,depart,arrival);
      final flight=u+(Curves.easeInOutSine.transform(u)-u)*plan.ease;
      final morph=Curves.easeInCubic.transform(_phase(elapsed,arrival-110,arrival));
      final target=tile(order[seq]).center;
      final radial=Offset(math.cos(plan.angle),math.sin(plan.angle));
      // Start well outside the panel, but inside the viewport on different
      // sized phones; radial radius follows the physical frame aspect.
      final margin=tileSize*.8;
      final dx=radial.dx,dy=radial.dy;
      final screenX=dx.abs()<.0001?double.infinity:
        (dx>0?size.width-destination.dx-margin:destination.dx-margin)/dx.abs();
      final screenY=dy.abs()<.0001?double.infinity:
        (dy>0?size.height-destination.dy-margin:destination.dy-margin)/dy.abs();
      final limit=math.max(0.0,math.min(unit*1.55,math.min(screenX,screenY)));
      final edge=math.min(dx.abs()<.0001?double.infinity:r.width*.5/dx.abs(),
        dy.abs()<.0001?double.infinity:r.height*.5/dy.abs());
      final near=math.min(limit,edge+tileSize*1.40);
      final start=destination+radial*(near+(limit-near)*plan.radius);
      final delta=target-start;
      final normal=delta.distance<.001?Offset.zero:Offset(-delta.dy,delta.dx)/delta.distance;
      final c1=start+delta*.24+normal*(unit*plan.bendA);
      final c2=start+delta*.70+normal*(unit*plan.bendB);
      final tangent=_tangent(start,c1,c2,target,flight);
      final age=elapsed-depart;
      final phase=age*plan.hz*2*math.pi/1000+plan.phase+
        .32*math.sin(age*.013+plan.phase);
      // A little continuous drift and asynchronous vertical flutter ride on
      // each cubic trajectory; the envelope goes to zero at the exact pixel.
      final envelope=math.pow(math.sin(math.pi*flight),2).toDouble();
      final wander=.74*math.sin(age*.011+plan.phase)+
        .26*math.sin(age*.023+plan.phase*.7);
      final pos=_curve(start,c1,c2,target,flight)+normal*
        (unit*plan.wander*wander*envelope)+
        Offset(0,tileSize*.15*math.sin(age*.012+plan.phase*1.5)*envelope);
      final emergence=.42+.58*Curves.easeOutCubic.transform(_phase(age,0,100));
      final width=tileSize*plan.size*emergence*(1-.22*flight)*(1-morph);
      final fold=plan.amplitude*(.5-.5*math.cos(phase));
      // The open butterfly silhouette points upwards. Follow its own
      // velocity tangent and add an independent small banking oscillation.
      final angle=math.atan2(tangent.dy,tangent.dx)+math.pi/2+
        .25*math.sin(age*.009+plan.phase)*envelope;
      _butterfly(canvas,pos,width,angle,fold,bias:.12*math.sin(phase*.63+plan.phase));
    }

    final brand=StartupMosaicTimeline.wordmarkOpacityAt(elapsed);
    if(brand>0) {
      final wordScale=math.min(1.0,(size.width-32)/_wordmark.width);
      if(wordScale>0){
        final offset=Offset(center.dx-_wordmark.width*wordScale/2,
          frame.bottom+unit*.20);
        canvas.save();
        canvas.translate(offset.dx,offset.dy);
        canvas.scale(wordScale);
        canvas.saveLayer(Offset.zero&Size(_wordmark.width,_wordmark.height),
          Paint()..color=Colors.white.withOpacity(brand));
        _wordmark.paint(canvas,Offset.zero);
        canvas.restore();
        canvas.restore();
      }
    }
  }
  @override bool shouldRepaint(_CrystalFlight old)=>old.progress!=progress;
}

/// One timeline drives all flight arrivals, pixel counts, and wordmark
/// visibility. No secondary timers or particles survive the startup route.
abstract final class StartupMosaicTimeline {
  static const duration=Duration(milliseconds:5350);
  static const fadeStartsAt=4930.0;
  static const logoSettle=220.0;
  static final fadeCurve=Interval(fadeStartsAt/duration.inMilliseconds,1,
      curve:Curves.easeInOut);
  static double screenOpacityAt(double elapsed) => 1 -
      fadeCurve.transform((elapsed/duration.inMilliseconds).clamp(0.0,1.0).toDouble());
  static const heroWingHertz=8.5;
  static double swarmWingHertz(int seq)=>planAt(seq).hz;
  static double wingFoldAt(double millis,double hz,{double phase=0,double amplitude=1.28})=>
    amplitude*(.5-.5*math.cos(millis*hz*2*math.pi/1000+phase));
  static const columns=8,rows=10,pixelCount=columns*rows;
  static const firstPixelAt=1360.0;
  static const firstSwarmArrival=2140.0,lastPixelAt=3380.0;
  static const _firstCell=4*columns+3;
  static final pixelOrder=_shuffledPixels();
  static List<int> _shuffledPixels() {
    final cells=[for(var i=0;i<pixelCount;i++)if(i!=_firstCell)i];
    cells.shuffle(math.Random(0x6c13));
    return List<int>.unmodifiable([_firstCell,...cells]);
  }

  // Spread arrival times with unequal, bounded gaps. There is always exactly
  // one first landing and every grid destination is visited only once.
  static final _arrivals=_arrivalTimes();
  static List<double> _arrivalTimes() {
    final rng=math.Random(0xca71);
    final gaps=List.generate(pixelCount-2,(_)=>.35+1.65*rng.nextDouble());
    final total=gaps.fold(0.0,(sum,v)=>sum+v);
    var acc=0.0;
    final times=[firstPixelAt,firstSwarmArrival];
    for(var i=0;i<gaps.length;i++){
      acc+=gaps[i];
      times.add(i==gaps.length-1?lastPixelAt:
        firstSwarmArrival+(lastPixelAt-firstSwarmArrival)*acc/total);
    }
    return List<double>.unmodifiable(times);
  }

  static final _plans=_flightPlans();
  static List<StartupButterflyFlight> _flightPlans(){
    final rng=math.Random(0xbb47);
    return List.unmodifiable(List.generate(pixelCount-1,(_){
      final side=rng.nextBool()?1.0:-1.0;
      return StartupButterflyFlight(
        angle:rng.nextDouble()*math.pi*2,
        radius:.35+.65*rng.nextDouble(),
        bendA:side*(.13+.36*rng.nextDouble()),
        bendB:(rng.nextBool()?side:-side)*(.06+.25*rng.nextDouble()),
        wander:.018+.032*rng.nextDouble(),
        ease:.35+.60*rng.nextDouble(),
        hz:8.8+2.4*rng.nextDouble(),
        phase:rng.nextDouble()*math.pi*2,
        amplitude:1.19+.19*rng.nextDouble(),
        size:1.15+.64*rng.nextDouble(),
        duration:430+210*rng.nextDouble());
    }));
  }
  static StartupButterflyFlight planAt(int seq)=>_plans[seq-1];
  static double arrivalAt(int seq)=>_arrivals[seq];
  static double departureAt(int seq)=>seq==0?0:
    math.max(firstPixelAt+170,arrivalAt(seq)-planAt(seq).duration);
  static int settledPixelsAt(double elapsed) {
    var low=0,high=pixelCount;
    while(low<high){
      final mid=(low+high)~/2;
      if(arrivalAt(mid)<=elapsed){low=mid+1;}else{high=mid;}
    }
    return low;
  }
  static double wordmarkOpacityAt(double elapsed) {
    if(settledPixelsAt(elapsed)<pixelCount)return 0;
    return Curves.easeOutCubic.transform(((elapsed-lastPixelAt)/logoSettle).clamp(0.0,1.0).toDouble());
  }
}

/// Fixed, independently seeded properties for a small crystal butterfly.
class StartupButterflyFlight {
  final double angle,radius,bendA,bendB,wander,ease,hz,phase,amplitude,size,duration;
  const StartupButterflyFlight({required this.angle,required this.radius,
    required this.bendA,required this.bendB,required this.wander,required this.ease,
    required this.hz,required this.phase,required this.amplitude,required this.size,
    required this.duration});
}
