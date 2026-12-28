import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Pro editor uses accessible teal while all appearance surfaces remain unchanged',(){
    final original=app.appearance.value;
    final oldContrast=app.contrastMode.value;
    addTearDown((){
      app.appearance.value=original;
      app.contrastMode.value=oldContrast;
    });
    double contrast(Color foreground,Color background){
      final a=foreground.computeLuminance(),b=background.computeLuminance();
      return a>b?(a+.05)/(b+.05):(b+.05)/(a+.05);
    }
    for(final mode in ['Light','Dark','OLED']){
      app.appearance.value=mode;
      for(final highContrast in [false,true]){
        app.contrastMode.value=highContrast;
        final brightness=mode=='Light'?Brightness.light:Brightness.dark;
        final quick=app.studioTheme(brightness);
        final pro=app.studioTheme(brightness,proEditor:true);
        final color=pro.colorScheme.primary;
        expect(color,mode=='Light'?const Color(0xff16675f):const Color(0xff76d3c3));
        expect(quick.colorScheme.primary,mode=='Light'?const Color(0xff6436a1):app.accent);
        expect(pro.colorScheme.surface,quick.colorScheme.surface);
        expect(pro.scaffoldBackgroundColor,quick.scaffoldBackgroundColor);
        expect(pro.colorScheme.error,quick.colorScheme.error);
        expect(pro.sliderTheme.thumbColor,color);
        expect(pro.progressIndicatorTheme.color,color);
        expect(contrast(color,pro.colorScheme.surface),greaterThanOrEqualTo(4.5));
        expect(contrast(color,pro.colorScheme.onPrimary),greaterThanOrEqualTo(4.5));
      }
    }
  });
  test('Retired slots migrate to Skipper while preserving independent choices',(){
    final colors=List<String>.filled(41,'')..[0]='Off'..[18]='Portrait Soft'..[35]='Imported'..[39]='My Frame'..[40]='Skipper';
    final profiles=List<String>.filled(37,'')..[0]='Default'..[34]='Skipper Balanced';
    final catalog={'Color':colors,'Profile':profiles,'Dither':['Profile default','Adaptive','Official'],
      'Filter':['Natural'],'Texture':['Off']};
    for(final color in [for(int i=1;i<=17;i++)i,32,33,34,36,37,38,0,18,35,39,40]){
      final input=app.editorDefaults(color)..['Profile']=30..['Dither']=2..['Brightness']=7..['zoom']=2;
      final expected=colors[color].isEmpty?40:color;
      for(final restored in [app.migrateLook(input,catalog),app.restoreEdit(input,app.editorDefaults(40),catalog)]){
        expect(restored['Color'],expected);expect(restored['Profile'],34);
        expect(restored['Dither'],2);expect(restored['Brightness'],7);expect(restored['zoom'],2);
      }
      final shared=app.portableLook(input,catalog);
      expect(shared['Color'],expected);expect(shared['Profile'],34);
    }
  });
  test('Calibrated Floyd–Steinberg keeps its independent controls',(){
    for(final key in ['Strength','Edges','Sharpness','Adaptive sharpening','Edge damping','Sharpening']){
      expect(app.unavailableControl(key,'Official'),isNotNull);
      expect(app.unavailableControl(key,'Adaptive'),isNull);
    }
    expect(app.unavailableControl('Edge damping','Bayer 8 × 8'),isNotNull);
  });
  test('Retired choices and damaged slider values recover independently',(){
    final base={'Profile':0,'Color':1,'Dither':0,'Filter':0,'Texture':0,'Brightness':0};
    final restored=app.restoreEdit({'Profile':1,'Dither':1,'Color':3,'Brightness':900,'@x0':43},base,
      {'Profile':['Default','Manga'],'Dither':['Default','Colour only'],'Mono':['Default'],
       'Color':['Off','Natural'],'Texture':['Off'],'Filter':['Natural']});
    expect(restored['Profile'],1);
    expect(restored['Dither'],0);
    expect(restored['Color'],0);
    expect(restored['Brightness'],60);
    expect(restored['@x0'],43);
  });
  test('Collections classify canonical renderer names',(){
    expect(app.collectionFor('Color','Amethyst 6'),'Illustration');
    expect(app.collectionFor('Profile','Nature'),'Photography');
    expect(app.collectionFor('Dither','Adaptive'),'Everyday');
    expect(app.collectionFor('Dither','Honeycomb'),'Artistic');
    expect(app.collectionFor('Dither','Lab full'),'Technical');
  });
  testWidgets('Returning to the first guide page restores its pixels',(tester)async{
    final key=GlobalKey();
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:RepaintBoundary(key:key,child:const app.WelcomeTour())));
    await tester.pumpAndSettle();
    final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final before=await tester.runAsync(()=>boundary.toImage());
    expect(before,isNotNull);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Frame your photo'),findsOneWidget);
    await tester.fling(find.byType(PageView),const Offset(640,0),1200);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:1));
    final after=await tester.runAsync(()=>boundary.toImage());
    expect(after,isNotNull);
    await tester.runAsync(()async{
      final first=await before!.toByteData(),last=await after!.toByteData();
      expect(listEquals(first!.buffer.asUint8List(),last!.buffer.asUint8List()),isTrue);
      before.dispose();after.dispose();
    });
  });
  for(final width in [320.0,412.0,768.0]){
    testWidgets('Tour layout at $width logical pixels',(tester)async{
      tester.view.devicePixelRatio=1;
      tester.view.physicalSize=Size(width,640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),home:const app.WelcomeTour()));
      await tester.pumpAndSettle();
      expect(find.text('Next').hitTestable(),findsOneWidget);
      expect(find.text('Skip').hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
}
