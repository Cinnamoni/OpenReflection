// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (size,scale,pro,code) in [(const Size(640,360),1.0,false,'en'),(const Size(640,360),2.0,true,'en'),(const Size(320,640),2.0,false,'en'),(const Size(640,360),2.0,false,'ar'),(const Size(390,844),1.0,false,'en')])
  testWidgets('Chart review retains photographed chart and accessible report ($size,$scale,professional=$pro,$code)',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.view.padding=const FakeViewPadding(top:24,bottom:24);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
    final png=onePixelPng();
    final colors=Int32List(51);colors[0]=0xff303030;colors[1]=0xffe0e0e0;
    final report={'colors':colors,'page':0,'message':'All 60 patches measured',
      'quality':Int32List.fromList([100,98,90,95]),'confidence':Int32List.fromList(List.filled(60,90)),
      'points':Float64List.fromList([.2,.2,.8,.2,.8,.8,.2,.8])};
    final manual=Completer<Map>(),requests=<List>[];
    int installs=0,accepts=0,releases=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','appearance':scale>1?'Light':'Dark','banks':[]};
        case 'sample':return {'photo':png,'ratio':.75,...report};
        case 'manual':requests.add(List.of(call.arguments as List));return manual.future;
        case 'apply':installs++;return true;
        case 'acceptSheet':accepts++;return colors;
        case 'releaseScan':releases++;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(scale>1?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    Future<void> tap(String label)async{
      final f=find.text(app.tr(label));
      if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,150);
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap('Camera calibration');
    if(pro)await tap('Professional');
    await tap('Choose chart photo');
    final route=find.byType(app.ChartReview);
    expect(route,findsOneWidget);
    tester.view.physicalSize=size;tester.platformDispatcher.textScaleFactorTestValue=scale;
    if(size.width>size.height)tester.view.padding=const FakeViewPadding(left:24,right:12,bottom:20);
    await tester.pumpAndSettle();
    final image=find.descendant(of:route,matching:find.byType(Image));
    final primary=find.widgetWithText(FilledButton,app.tr(pro?'Accept sheet 1 and continue':'Apply calibration'));
    final bounds=tester.getRect(image);
    print('CHART $size $scale pro=$pro image=$bounds action=${tester.getRect(primary)}');
    expect(tester.takeException(),isNull);
    expect(bounds.shortestSide,greaterThan(100));
    expect(image.hitTestable(),findsOneWidget);expect(primary.hitTestable(),findsOneWidget);
    for(final label in [app.tr('All 60 patches measured'),'${app.tr('Marker IDs')} · 100/100',app.tr('View patch confidence'),app.tr('4 rings'),if(!pro)app.tr('6 inks')]){
      final f=find.text(label);await tester.ensureVisible(f);await tester.pumpAndSettle();
      expect(f.hitTestable(),findsOneWidget,reason:'Report and controls must remain accessible');
      expect(primary.hitTestable(),findsOneWidget);
    }
    if(size.width>size.height||scale>1)expect(tester.getRect(image),bounds);
    await tap('4 rings');
    expect(tester.widget<FilledButton>(primary).onPressed,isNull);
    final resetBounds=tester.getRect(image);
    if(size.width>size.height||scale>1)expect(resetBounds,bounds,reason:'Manual reset must not move the chart');
    for(final point in const [Offset(.2,.2),Offset(.8,.2),Offset(.8,.8),Offset(.2,.8)]){
      final b=tester.getRect(image);
      await tester.tapAt(b.topLeft+Offset(b.width*point.dx,b.height*point.dy));
      await tester.pump();
    }
    expect(requests,hasLength(1));
    final expected=[.2,.2,.8,.2,.8,.8,.2,.8];
    for(int i=0;i<expected.length;i++)expect(requests.single[i],closeTo(expected[i],.001));
    expect(tester.widget<FilledButton>(primary).onPressed,isNull);
    if(size.width>size.height||scale>1)expect(tester.getRect(image),bounds);
    manual.complete(report);await tester.pumpAndSettle();
    if(size.width>size.height||scale>1)expect(tester.getRect(image),bounds,reason:'Measurement must not move the photographed chart');
    expect(tester.widget<FilledButton>(primary).onPressed,isNotNull);
    await tester.tap(primary);await tester.pumpAndSettle();
    expect(installs,pro?0:1);expect(accepts,pro?1:0);expect(releases,1);
    expect(tester.takeException(),isNull);
  });
}
