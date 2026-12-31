// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/android_typography.dart';
import 'support/home_refinement_fixture.dart';

// Only synthetic, test-only content may be included in CI diagnostics.
const baseline=<String,String>{};

Future<void> capture(WidgetTester tester,String screen)async{
  await tester.pump();
  expect(tester.takeException(),isNull);
  final layer=tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  final size=tester.view.physicalSize;
  final digest=await tester.runAsync(()async{
    final shot=await layer.toImage(Offset.zero & size);
    try{
      final rgba=(await shot.toByteData(format:ui.ImageByteFormat.rawRgba))!;
      final value=sha256.convert(rgba.buffer.asUint8List()).toString();
      if(baseline[screen]!=value){
        final small=await layer.toImage(Offset.zero & size,pixelRatio:108/size.shortestSide);
        try{
          final png=(await small.toByteData(format:ui.ImageByteFormat.png))!;
          print('MATRIX $screen $value ${base64Encode(png.buffer.asUint8List())}');
        }finally{small.dispose();}
      }
      return value;
    }finally{shot.dispose();}
  });
  expect(digest,isNotNull);
  if(baseline.isNotEmpty)expect(digest,baseline[screen],reason:screen);
}

ThemeData matrixTheme(Brightness brightness){
  final theme=app.studioTheme(brightness);
  return theme.copyWith(
    textTheme:theme.textTheme.apply(fontFamily:'Roboto'),
    primaryTextTheme:theme.primaryTextTheme.apply(fontFamily:'Roboto'),
  );
}

void main(){
  final fixture=HomeRefinementFixture();
  setUpAll(()async{
    await loadAndroidTypography();
    final fonts=File(Platform.resolvedExecutable).parent.parent.parent;
    final icons=FontLoader('MaterialIcons');
    icons.addFont(File('${fonts.path}/material_fonts/MaterialIcons-Regular.otf')
      .readAsBytes().then((bytes)=>ByteData.sublistView(bytes)));
    await icons.load();
  });
  tearDown((){
    app.selectAppLanguage('en');
    app.contrastMode.value=false;
    app.appearance.value='Dark';
  });
  for(final (mode,code,size,photo) in const [
    ('Light','nb',Size(360,780),'lake'),
    ('Dark','en',Size(800,420),'citrus'),
    ('OLED','ar',Size(320,640),'lighthouse'),
    ('Contrast','en',Size(1024,768),'lake'),
  ]){
    testWidgets('Review matrix $mode $code',(tester)async{
      fixture.size(tester,size);
      app.selectAppLanguage(code);
      app.contrastMode.value=mode=='Contrast';
      app.appearance.value=app.highContrast?'Dark':mode;
      final bytes=File('test/fixtures/android/$photo.jpg').readAsBytesSync();
      fixture.messenger.setMockMethodCallHandler(app.bridge,(call)async=>
        {'busy':false,'accepted':false,'text':'Transfer failed','log':'','percent':-1});
      final theme=matrixTheme(mode=='Light'?Brightness.light:Brightness.dark);
      await tester.pumpWidget(MaterialApp(home:const Scaffold()));
      final ctx=tester.element(find.byType(Scaffold));
      await tester.runAsync(()=>precacheImage(MemoryImage(bytes),ctx));
      await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner:false,
        theme:theme,themeAnimationDuration:Duration.zero,
        builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:app.Review(bytes,'Review photo',hardware:'skipper',conserveMotion:true)));
      await tester.pumpAndSettle();
      final art=find.byKey(const ValueKey('transfer-artwork'));
      expect(tester.widget<RawImage>(find.descendant(of:art,matching:find.byType(RawImage))).image,isNotNull);
      await capture(tester,'review$mode');
      if(code=='nb'){
        await tester.tap(find.byKey(const ValueKey('transfer-primary')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('transfer-status')),findsOneWidget);
        await capture(tester,'retry');
      }
    },variant:TargetPlatformVariant.only(TargetPlatform.android));
  }

  testWidgets('Library waiting and unmatched search at 200 percent',(tester)async{
    fixture.size(tester,const Size(360,780),scale:2);
    for(final busy in [true,false]){
      await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner:false,
        theme:matrixTheme(Brightness.dark),home:Scaffold(body:app.AndroidLibraryStatus(
          busy:busy,label:app.tr('No matching projects'),clear:(){}))));
      await tester.pumpAndSettle();
      await capture(tester,busy?'loading':'empty');
    }
  });
  testWidgets('German test label and progress at half duration',(tester)async{
    fixture.size(tester,const Size(320,640));
    final progress=AnimationController(vsync:tester,duration:const Duration(milliseconds:240));
    addTearDown(progress.dispose);
    final theme=matrixTheme(Brightness.dark);
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner:false,theme:theme,
      home:Scaffold(body:Center(child:Padding(padding:const EdgeInsets.all(16),
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          const Text('Bild wird übertragen',style:TextStyle(fontFamily:'Roboto')),
          const SizedBox(height:8),
          app.OperationProgressBar(progress:progress,color:theme.colorScheme.primary,
            track:theme.colorScheme.outlineVariant),
        ]))))));
    progress.forward();
    await tester.pump();
    await tester.pump(const Duration(milliseconds:120));
    expect(progress.value,closeTo(.5,.001));
    await capture(tester,'progressMidpoint');
    await tester.pumpAndSettle();
    await capture(tester,'progressComplete');
  });
}
