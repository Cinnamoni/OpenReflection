// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_proof_analysis.dart';
import 'support/image_fixture.dart';

Uint8List distributionFixture(){
  final data=Uint8List(1200*1600);
  for(int i=0;i<data.length;i++){
    final x=i%1200,y=i~/1200;
    final region=(y*3~/1600)*3+x*3~/1200;
    data[i]=region==4?(x<600?4:5):region%6;
  }
  return data;
}

Future<Uint8List> proofPng()async{
  final recorder=ui.PictureRecorder();
  final canvas=Canvas(recorder);
  // The simulated proof deliberately uses one RGB colour for every ink.
  // Visibility must be determined by native indices, never RGB matching.
  canvas.drawColor(const Color(0xff808080),BlendMode.src);
  final picture=recorder.endRecording();
  final image=await picture.toImage(1200,1600);
  try{return (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();}
  finally{image.dispose();picture.dispose();}
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('exact 3x3 distribution boundaries and whole-proof counts',(){
    final indices=distributionFixture();
    final result=DesktopPigmentDistribution.scan(indices);
    expect(result.whole,[426800,426800,426800,213200,106600,319800]);
    expect(result.total(null),1920000);
    expect(result.total(0),213600);
    expect(result.total(3),213200);
    expect(result.total(6),213200);
    expect(result.counts(4),[0,0,0,0,106600,106600]);
    expect(result.percentage(4,4),50);
    expect(result.percentage(0,0),100);
    expect(DesktopPigmentDistribution.regionAt(399,533),0);
    expect(DesktopPigmentDistribution.regionAt(400,534),4);
    expect(DesktopPigmentDistribution.regionAt(1199,1599),8);
    expect(result.regions.fold(0,(sum,r)=>sum+r.fold<int>(0,(s,n)=>s+n)),1920000);
    expect(indices,distributionFixture());
    expect(()=>DesktopPigmentDistribution.scan(Uint8List(2)),throwsArgumentError);
    indices[0]=6;
    expect(()=>DesktopPigmentDistribution.scan(indices),throwsArgumentError);
  });
  for(final (available,language) in [(true,'en'),(false,'en'),(true,'ar')]){
    testWidgets('Windows actual comparison distribution available=$available ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      app.selectAppLanguage(language);
      addTearDown(()=>app.selectAppLanguage('en'));
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=const Size(1280,900);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=(await tester.runAsync(proofPng))!;
      final thumb=onePixelPng(),indices=distributionFixture();
      Map? lastRecipe;
      int renders=0,indexRequests=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
          case 'claimLaunchAnimation':return false;
          case 'projects':case 'list':return [];
          case 'pick':case 'saveProject':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'desktopOriginalCrop':return png;
          case 'desktopPigmentCounts':return [426800,426800,426800,213200,106600,319800];
          case 'desktopPigmentIndices':indexRequests++;return available?indices:Uint8List(1);
          case 'draft':return {'texture':300};
          case 'render':renders++;lastRecipe=Map.of(call.arguments as Map);
            return {'texture':1200,'thumb':thumb};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.pumpAndSettle();
      final count=renders,recipe=Map.of(lastRecipe!);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await tester.enterText(find.descendant(of:find.byType(app.DesktopCommandPalette),matching:find.byType(TextField)),app.tr('Compare original and rendered'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile,app.tr('Compare original and rendered')));
      await tester.pumpAndSettle();
      expect(indexRequests,1);
      final original=find.byKey(const ValueKey('compare-original-image'));
      final rendered=find.byKey(const ValueKey('compare-rendered-image'));
      expect(original,findsOneWidget);expect(rendered,findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('compare-100')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('compare-analysis-toggle')));
      await tester.pump();
      final originalRect=tester.getRect(original),renderedRect=tester.getRect(rendered);
      final section=find.byKey(const ValueKey('compare-distribution-section'));
      final label=find.descendant(of:section,matching:find.text(app.tr('Pigment distribution')));
      await tester.ensureVisible(label);await tester.pump();await tester.tap(label);await tester.pump(const Duration(milliseconds:250));
      if(!available){
        expect(find.text(app.tr('Pigment distribution unavailable')),findsOneWidget);
        expect(find.byKey(const ValueKey('compare-distribution-grid')),findsNothing);
      }else{
        final grid=find.byKey(const ValueKey('compare-distribution-grid'));
        for(int n=0;n<120&&grid.evaluate().isEmpty;n++){
          await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:20)));
          await tester.pump(const Duration(milliseconds:20));
        }
        expect(grid,findsOneWidget);
        // Let the async analysis and the inspector layout settle before
        // testing physical hit targets.
        await tester.pump(const Duration(milliseconds:400));
        await tester.pump();
        String value(int i)=>tester.widget<Text>(find.byKey(ValueKey('compare-distribution-count-$i'))).data!;
        final total=find.byKey(const ValueKey('compare-distribution-total'));
        expect(tester.widget<Text>(total).data,endsWith('1920000'));
        expect(value(0),'426800 · 22.23%');
        expect(value(4),'106600 · 5.55%');
        final readouts=find.byKey(const ValueKey('compare-distribution-readouts'));
        Rect labelRect(int i)=>tester.getRect(find.byKey(ValueKey('compare-distribution-label-$i')));
        Rect valueRect(int i)=>tester.getRect(find.byKey(ValueKey('compare-distribution-count-$i')));
        final stackedAtNormal=valueRect(0).top>=labelRect(0).bottom;
        expect(Directionality.of(tester.element(readouts)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        for(int i=0;i<6;i++){
          final swatch=tester.getRect(find.byKey(ValueKey('compare-distribution-swatch-$i')));
          expect(swatch.size,const Size(20,20));
          expect(language=='ar'?swatch.left-labelRect(i).right:labelRect(i).left-swatch.right,8);
          if(stackedAtNormal){
            expect(valueRect(i).top,greaterThanOrEqualTo(labelRect(i).bottom));
          }else{
            expect(valueRect(i).center.dy,closeTo(labelRect(i).center.dy,1));
          }
          expect(language=='ar'?valueRect(i).left:valueRect(i).right,
            closeTo(language=='ar'?valueRect(0).left:valueRect(0).right,1));
        }
        expect(readouts,findsOneWidget);
        final cell=find.byKey(const ValueKey('compare-distribution-cell-4'));
        await tester.ensureVisible(cell);await tester.pump();
        expect(cell.hitTestable(),findsOneWidget);
        await tester.tap(cell);await tester.pump();
        expect(tester.widget<Text>(total).data,endsWith('213200'));
        expect(value(4),'106600 · 50.00%');
        expect(value(5),'106600 · 50.00%');
        expect(value(0),'0 · 0.00%');
        final picker=find.byKey(const ValueKey('compare-distribution-ink'));
        await tester.ensureVisible(picker);await tester.pump();await tester.tap(picker);await tester.pump();await tester.pump(const Duration(milliseconds:350));
        await tester.tap(find.text(app.tr('Blue')).hitTestable().last);await tester.pump();await tester.pump(const Duration(milliseconds:350));
        expect(find.descendant(of:cell,matching:find.text('50.00%')),findsOneWidget);
        expect(value(4),'106600 · 50.00%');
        final whole=find.byKey(const ValueKey('compare-distribution-whole'));
        await tester.ensureVisible(whole);await tester.pump();await tester.tap(whole);await tester.pump();
        expect(tester.widget<Text>(total).data,endsWith('1920000'));
        expect(value(4),'106600 · 5.55%');
        expect(tester.getRect(original),originalRect);expect(tester.getRect(rendered),renderedRect);
        // Large text should get a wider rail, not tiny shrunken percentage
        // labels. At a narrower window the complete grid moves below art.
        final rail=find.byKey(const ValueKey('compare-analysis-rail'));
        expect(tester.getSize(rail).width,300);
        await tester.ensureVisible(picker);await tester.pump();await tester.tap(picker);await tester.pump();await tester.pump(const Duration(milliseconds:350));
        await tester.tap(find.text(app.tr('Black')).hitTestable().last);await tester.pump();await tester.pump(const Duration(milliseconds:350));
        tester.platformDispatcher.textScaleFactorTestValue=2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pump(const Duration(milliseconds:400));await tester.pump();
        expect(tester.getSize(rail).width,480);
        final cell0=find.byKey(const ValueKey('compare-distribution-cell-0'));
        await tester.ensureVisible(cell0);await tester.pump(const Duration(milliseconds:400));await tester.pump();
        final rect=tester.getRect(cell0);
        expect(rect.height,greaterThan(52));
        expect(rect.width,greaterThan(110));
        final cell1=find.byKey(const ValueKey('compare-distribution-cell-1'));
        final cell3=find.byKey(const ValueKey('compare-distribution-cell-3'));
        final next=tester.getRect(cell1);
        expect(language=='ar'?rect.left-next.right:next.left-rect.right,8);
        expect(tester.getRect(cell3).top-rect.bottom,8);
        final fullPercent=find.descendant(of:cell0,
          matching:find.text('100.00%'));
        // The fitted percentage actually paints at its measured full size.
        expect(tester.getRect(fullPercent).width,closeTo(tester.getSize(fullPercent).width,1));
        await tester.tap(cell0);await tester.pump(const Duration(milliseconds:400));await tester.pump();
        expect(tester.widget<Text>(total).data,endsWith('213600'));
        tester.view.physicalSize=const Size(1024,800);
        await tester.pump(const Duration(milliseconds:400));await tester.pump();
        expect(rail,findsNothing);
        expect(find.byKey(const ValueKey('compare-analysis-bottom')),findsOneWidget);
        await tester.ensureVisible(cell);await tester.pump(const Duration(milliseconds:400));await tester.pump();
        expect(cell.hitTestable(),findsOneWidget);
        await tester.tap(cell);await tester.pump(const Duration(milliseconds:400));await tester.pump();
        expect(tester.widget<Text>(total).data,endsWith('213200'));
        // At 200% in a narrow bottom inspector all six precise values
        // stay inside the panel and use a consistent stacked layout.
        tester.view.physicalSize=const Size(320,600);
        await tester.pump(const Duration(milliseconds:400));await tester.pump();
        final bounds=tester.getRect(readouts);
        for(int i=0;i<6;i++){
          expect(valueRect(i).top,greaterThanOrEqualTo(labelRect(i).bottom));
          expect(valueRect(i).left,greaterThanOrEqualTo(bounds.left));
          expect(valueRect(i).right,lessThanOrEqualTo(bounds.right));
        }
        expect(value(4),'106600 · 50.00%');
      }
      expect(renders,count);expect(lastRecipe,recipe);expect(indices,distributionFixture());
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
  }
}
