// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_proof_analysis.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'support/image_fixture.dart';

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
  test('ruler calibration derives exact dimensions, DPI and supported ranges',(){
    final calibration=DesktopPhysicalCalibration.measure(monitor:'monitorA',dpr:2,
      logicalRulerPixels:240,measuredMm:60,activeDiagonalInches:13.3)!;
    expect(calibration.logicalPixelsPerMm,4);
    expect(calibration.panelWidthMm,closeTo(202.692,1e-9));
    expect(calibration.panelHeightMm,closeTo(270.256,1e-9));
    expect(calibration.pixelMagnification,closeTo(202.692*4*2/1200,1e-9));
    expect(calibration.matches('monitorA',2),true);
    expect(calibration.matches('monitorB',2),false);
    expect(calibration.matches('monitorA',1),false);
    expect(calibration.matches(null,2),false);
    expect(DesktopPhysicalCalibration.measure(monitor:'monitorA',dpr:1,
      logicalRulerPixels:240,measuredMm:0,activeDiagonalInches:13.3),isNull);
    expect(DesktopPhysicalCalibration.measure(monitor:'monitorA',dpr:2,
      logicalRulerPixels:240,measuredMm:12,activeDiagonalInches:40),isNull);
    expect(DesktopPhysicalCalibration.measure(monitor:'',dpr:1,
      logicalRulerPixels:240,measuredMm:60,activeDiagonalInches:13.3),isNull);
  });
  testWidgets('Windows actual comparison ruler, physical zoom, fit, monitor and DPI invalidation',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=(await tester.runAsync(proofPng))!,thumb=onePixelPng();
    Map? lastRecipe;
    int renders=0,monitorReads=0;
    String? monitor='monitorA';
    Completer<String?>? delayedMonitor;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='physicalMonitorIdentity'){
        monitorReads++;
        final held=delayedMonitor;delayedMonitor=null;
        return held!=null?await held.future:monitor;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'claimLaunchAnimation':return false;
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'desktopOriginalCrop':return png;
        case 'draft':return {'texture':300};
        case 'render':renders++;lastRecipe=Map.of(call.arguments as Map);
          return {'texture':1200,'thumb':thumb};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    final recipe=Map.of(lastRecipe!),count=renders;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of:find.byType(app.DesktopCommandPalette),matching:find.byType(TextField)),'Compare original and rendered');await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile,'Compare original and rendered'));await tester.pumpAndSettle();
    final original=find.byKey(const ValueKey('compare-original-image'));
    final rendered=find.byKey(const ValueKey('compare-rendered-image'));
    final physical=find.byKey(const ValueKey('compare-physical'));
    final fit=find.byKey(const ValueKey('compare-fit'));
    final actual=find.byKey(const ValueKey('compare-physical-size'));
    final fitSize=tester.getSize(rendered);
    final ruler=find.byKey(const ValueKey('compare-physical-ruler'));
    final measured=find.byKey(const ValueKey('compare-physical-measured'));
    final diagonal=find.byKey(const ValueKey('compare-physical-diagonal'));
    final apply=find.byKey(const ValueKey('compare-physical-apply'));
    expect(monitorReads,0);expect(actual,findsNothing);
    // The actual measurement dialog uses the shared form and retains the
    // measured text through a short RTL desktop layout. Cancel must not
    // select physical size or issue a render.
    await tester.tap(physical);await tester.pumpAndSettle();
    final form=find.byKey(const ValueKey('windows-form-dialog'));
    expect(form,findsOneWidget);
    final beforeWidth=tester.getSize(ruler).width;
    await tester.enterText(measured,((beforeWidth-8)/4).toString());
    await tester.enterText(diagonal,'13.3');await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(()=>app.selectAppLanguage('en'));
    app.selectAppLanguage('ar');tester.view.physicalSize=const Size(560,390);
    tester.platformDispatcher.textScaleFactorTestValue=2;await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(form)),TextDirection.rtl);
    expect(tester.getSize(ruler).width,beforeWidth);
    expect(tester.widget<TextField>(measured).controller!.text,((beforeWidth-8)/4).toString());
    expect(tester.widget<TextField>(diagonal).controller!.text,'13.3');
    await tester.ensureVisible(apply);await tester.pumpAndSettle();expect(apply.hitTestable(),findsOneWidget);
    final cancel=find.descendant(of:form,matching:find.byType(TextButton));
    await tester.ensureVisible(cancel);await tester.pumpAndSettle();expect(cancel.hitTestable(),findsOneWidget);
    await tester.tap(cancel);await tester.pumpAndSettle();
    expect(actual,findsNothing);expect(renders,count);
    // Magnification also applies to the comparison behind the modal.
    // The toolbar has an independent scrolling extent and leaves artwork.
    final navigatorToggle=find.byKey(const ValueKey('compare-navigator-toggle'));
    await tester.ensureVisible(navigatorToggle);await tester.pumpAndSettle();
    expect(navigatorToggle.hitTestable(),findsOneWidget);
    expect(rendered,findsOneWidget,reason:'Short magnified comparison retains the rendered artwork');
    expect(tester.getSize(rendered).shortestSide,greaterThan(0));
    expect(tester.takeException(),isNull);
    app.selectAppLanguage('en');tester.view.physicalSize=const Size(1280,900);
    tester.platformDispatcher.clearTextScaleFactorTestValue();await tester.pumpAndSettle();
    Future<double> calibrate({bool keyboard=false})async{
      await tester.tap(physical);await tester.pumpAndSettle();
      expect(ruler,findsOneWidget);expect(tester.widget<FilledButton>(apply).onPressed,isNull);
      final logicalWidth=tester.getSize(ruler).width-8;
      await tester.enterText(measured,'0');await tester.enterText(diagonal,'13.3');
      expect(tester.widget<FilledButton>(apply).onPressed,isNull);
      await tester.enterText(measured,(logicalWidth/4).toString());await tester.pump();
      expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
      if(keyboard){
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      }else{
        await tester.ensureVisible(apply);await tester.pump();await tester.tap(apply);await tester.pumpAndSettle();
      }
      expect(actual,findsOneWidget);
      expect(tester.widget<FilterChip>(physical).selected,true);
      return logicalWidth;
    }
    await calibrate();
    final physicalWidth=202.692*4,physicalHeight=270.256*4;
    expect(tester.getSize(rendered).width,closeTo(physicalWidth,.01));
    expect(tester.getSize(rendered).height,closeTo(physicalHeight,.01));
    expect(tester.getSize(original),tester.getSize(rendered));
    // Panning the same magnification leaves physical size active.
    await tester.drag(find.byKey(const ValueKey('compare-rendered-pane')),const Offset(-40,-40));
    await tester.pumpAndSettle();expect(actual,findsOneWidget);
    expect(tester.getSize(rendered).width,closeTo(physicalWidth,.01));
    await tester.tap(find.byKey(const ValueKey('compare-100')));await tester.pumpAndSettle();
    expect(actual,findsNothing);expect(tester.getSize(rendered),const Size(1200,1600));
    await tester.tap(fit);await tester.pumpAndSettle();
    expect(tester.getSize(rendered),fitSize);
    // An explicit newer zoom selection must win while the native monitor
    // identity for the old physical-size request is held.
    final held=Completer<String?>();delayedMonitor=held;
    final reads=monitorReads;
    await tester.tap(physical);await tester.pump();
    expect(monitorReads,greaterThan(reads));expect(delayedMonitor,isNull);
    expect(actual,findsNothing);
    await tester.tap(find.byKey(const ValueKey('compare-100')));await tester.pump();
    expect(tester.getSize(rendered),const Size(1200,1600));
    held.complete(monitor);await tester.pumpAndSettle();
    expect(actual,findsNothing);expect(tester.getSize(rendered),const Size(1200,1600));
    await tester.tap(fit);await tester.pumpAndSettle();
    await tester.tap(physical);await tester.pumpAndSettle();expect(actual,findsOneWidget);
    // Same-DPI monitor move: native identity, not OS DPI, invalidates.
    monitor='monitorB';await tester.pump(const Duration(milliseconds:260));await tester.pump();
    expect(actual,findsNothing);expect(find.byKey(const ValueKey('compare-physical-invalidated')),findsOneWidget);
    await calibrate(keyboard:true);
    // Moving/resizing on the same monitor at fixed DPR retains physical size.
    tester.view.physicalSize=const Size(640,680);await tester.pumpAndSettle();
    expect(actual,findsOneWidget);expect(tester.getSize(rendered).width,closeTo(physicalWidth,.01));
    tester.view.devicePixelRatio=2;tester.view.physicalSize=const Size(1280,1360);
    await tester.pumpAndSettle();expect(actual,findsNothing);
    expect(find.byKey(const ValueKey('compare-physical-invalidated')),findsOneWidget);
    // Narrow window remains usable; no physical size guessed without native identity.
    monitor=null;await tester.ensureVisible(physical);await tester.pump();await tester.tap(physical);await tester.pumpAndSettle();
    expect(ruler,findsNothing);expect(actual,findsNothing);
    expect(renders,count);expect(lastRecipe,recipe);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
