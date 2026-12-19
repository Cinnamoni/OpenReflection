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

  @override void paint(Canvas canvas,Size size){
    final t=progress.value;
    double phase(double start,double end)=>((t-start)/(end-start)).clamp(0.0,1.0).toDouble();
    final arrive=Curves.easeInOutCubic.transform(phase(.10,.49));
    final flight=Curves.easeInOutCubic.transform(phase(.49,.89));
    final enter=Curves.easeInCubic.transform(phase(.71,.89));
    final center=size.center(Offset.zero);
    final unit=math.min(112.0,size.shortestSide*.29);
    final destination=center-Offset(0,unit*.88);
    final reveal=Curves.easeOutCubic.transform(phase(.44,.69));
    final frame=RRect.fromRectAndRadius(Rect.fromCenter(center:destination,
      width:unit*.84,height:unit*1.12),Radius.circular(unit*.065));
    final rim=Paint()..style=PaintingStyle.stroke..strokeWidth=2
      ..color=accent.withOpacity(reveal);
    if(reveal>0)canvas.drawRRect(frame,rim);

    // A soft climb into the centre, then a banking turn into the frame.
    final arc=math.sin(math.pi*flight);
    final position=Offset.lerp(center,destination,flight)!+Offset(
      unit*(-.82*(1-arrive)+.63*arc),
      unit*(.63*(1-arrive)-.17*math.sin(math.pi*arrive)-.12*arc));
    final scale=unit/956*(.72+.28*arrive)*(1-.91*enter);
    if(enter<1){
      canvas.save();
      canvas.translate(position.dx,position.dy);
      canvas.rotate(.29*(1-arrive)+.48*math.sin(2*math.pi*flight));
      canvas.scale(scale);
      final beat=.5-.5*math.cos(t*math.pi*10);
      final fold=beat*1.14;
      for(final right in [false,true]){
        canvas.save();
        final side=right?1.0:-1.0;
        canvas.transform((Matrix4.identity()
          ..setEntry(3,2,.00048)
          ..rotateY(-side*fold+.23*arc)).storage);
        for(final face in _faces){
          if(face.right==right)canvas.drawPath(face.path,face.paint);
        }
        canvas.restore();
      }
      canvas.restore();
    }
    if(enter>0){
      canvas.drawCircle(destination,unit*.27*enter,
        Paint()..color=accent.withOpacity(.36*math.sin(math.pi*enter)));
    }
  }
  @override bool shouldRepaint(_CrystalFlight old)=>old.progress!=progress;
}
