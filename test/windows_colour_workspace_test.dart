// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Inspect real native slice replies and update slice without edit writes',(tester)async{
    final calls=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      expect(call.method,'desktopLutSlice');
      calls.add(Map.of(call.arguments as Map));
      return jsonEncode({'targets':List<int>.filled(81,0x123456),
        'coordinates':call.arguments['id']==40,'adaptive':false});
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    tester.view.physicalSize=const Size(1280,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final names=List<String>.filled(41,'');names[0]='Off';names[40]='Skipper';
    await tester.pumpWidget(MaterialApp(home:app.DesktopLutInspector({'Color':names})));
    await tester.pumpAndSettle();
    expect(calls.length,2);
    expect(find.text('Ink coordinates (false colour)'),findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip,'R'));await tester.pumpAndSettle();
    expect(calls.length,4);
    expect(calls.last['axis'],0);
    expect(tester.takeException(),isNull);
  });

  for(final language in ['en','ar'])testWidgets('Windows LUT panels align and remain readable at large text ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    app.selectAppLanguage(language);
    addTearDown((){debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');});
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final calls=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      expect(call.method,'desktopLutSlice');
      calls.add(Map.of(call.arguments as Map));
      return jsonEncode({'targets':List<int>.filled(81,0x123456),
        'coordinates':call.arguments['id']==40,'adaptive':call.arguments['id']==40});
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    final names=List<String>.filled(41,'');names[0]='Off';names[40]='Skipper';
    await tester.pumpWidget(MaterialApp(builder:(_,child)=>Directionality(
      textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:app.DesktopLutInspector({'Color':names})));
    await tester.pumpAndSettle();
    final a=find.byKey(const ValueKey('lut-picker-A')),b=find.byKey(const ValueKey('lut-picker-B'));
    final controls=find.byKey(const ValueKey('windows-lut-controls'));
    Finder panel(int i)=>find.byKey(ValueKey('windows-lut-grid-$i'));
    expect(controls,findsOneWidget);
    expect(tester.getRect(a).top,closeTo(tester.getRect(b).top,1));
    expect(tester.getRect(a).width,closeTo(tester.getRect(b).width,1));
    for(int i=1;i<3;i++){
      expect(tester.getRect(panel(i)).top,closeTo(tester.getRect(panel(0)).top,1));
      expect(tester.getRect(panel(i)).width,closeTo(tester.getRect(panel(0)).width,1));
    }
    Finder heading(int i)=>find.byKey(ValueKey('windows-lut-heading-$i'));
    Finder swatches(int i)=>find.descendant(of:panel(i),matching:find.byType(GridView));
    void verifyNames(){
      expect(tester.widget<Text>(heading(0)).data,app.tr('Input RGB'));
      expect(tester.widget<Text>(heading(1)).data,'A · ${app.catalogDisplayName('Color',names[0])}');
      expect(tester.widget<Text>(heading(2)).data,'B · ${app.catalogDisplayName('Color',names[40])}');
      expect(find.descendant(of:panel(1),matching:find.text(app.tr('RGB target'))),findsOneWidget);
      expect(find.descendant(of:panel(2),matching:find.text(app.tr('Ink coordinates (false colour)'))),findsOneWidget);
    }
    verifyNames();
    for(int i=1;i<3;i++){
      expect(tester.getRect(swatches(i)).top,closeTo(tester.getRect(swatches(0)).top,1));
    }
    expect(calls.length,2);
    // At double text on a wide monitor, even a wrapped explanation must
    // not shift a swatch grid below its corresponding sample.
    tester.view.physicalSize=const Size(1440,1000);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    verifyNames();
    for(int i=1;i<3;i++){
      expect(tester.getRect(swatches(i)).top,closeTo(tester.getRect(swatches(0)).top,1));
    }
    expect(tester.takeException(),isNull);
    expect(calls.length,2);
    // Reflowing does not request new samples or change either table.
    tester.view.physicalSize=const Size(560,700);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(tester.getRect(b).top,greaterThanOrEqualTo(tester.getRect(a).bottom));
    expect(tester.getRect(b).left,closeTo(tester.getRect(a).left,1));
    expect(calls.length,2);
    final r=find.widgetWithText(ChoiceChip,'R');
    await tester.ensureVisible(r);await tester.pumpAndSettle();
    expect(r.hitTestable(),findsOneWidget);
    await tester.tap(r);await tester.pumpAndSettle();
    expect(calls.length,4);
    expect(calls.skip(2).map((c)=>c['axis']),[0,0]);
    expect(calls.skip(2).map((c)=>c['id']),[0,40]);
    expect(find.byKey(const ValueKey('lut-slice-level')),findsOneWidget);
    // Each stacked panel identifies its own LUT even far below the controls.
    for(int i=1;i<3;i++){
      await tester.ensureVisible(heading(i));await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const ValueKey('lut-inspector-scroll'))).contains(tester.getRect(heading(i)).center),isTrue);
      expect(tester.getRect(panel(i)).contains(tester.getRect(heading(i)).center),isTrue);
    }
    verifyNames();
    expect(calls.length,4);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
    app.selectAppLanguage('en');
  });

  for(final language in ['en','ar'])testWidgets('Measured ink form reflows without losing values or applying calibration ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    app.selectAppLanguage(language);
    addTearDown((){debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');});
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final applied=<Int32List>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'presets':'{}','hardware':'skipper','animationMode':'Off','measured':false};
      if(call.method=='desktopApplyMeasuredInks'){applied.add(call.arguments as Int32List);return true;}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(builder:(_,child)=>Directionality(
      textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:app.Workspace(null,null,initialCategory:'camera')));
    await tester.pumpAndSettle();
    final open=find.text(app.tr('Enter measured inks'));
    await tester.ensureVisible(open);await tester.tap(open);await tester.pumpAndSettle();
    Finder field(int i)=>find.byKey(ValueKey('windows-measured-ink-$i'));
    for(int i=0;i<6;i+=2){
      expect(tester.getRect(field(i)).top,closeTo(tester.getRect(field(i+1)).top,1));
      expect(tester.getRect(field(i)).width,closeTo(tester.getRect(field(i+1)).width,1));
    }
    final values=['303030','E0E0E0','E0C040','B04040','405880','407048'];
    for(int i=0;i<6;i++){
      await tester.ensureVisible(field(i));await tester.enterText(field(i),values[i]);
    }
    tester.view.physicalSize=const Size(560,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    for(int i=0;i<6;i++){
      await tester.ensureVisible(field(i));await tester.pumpAndSettle();
      final input=find.descendant(of:field(i),matching:find.byType(TextField));
      expect(tester.widget<TextField>(input).controller!.text,values[i]);
      expect(tester.widget<TextField>(input).textDirection,TextDirection.ltr);
      if(i>0)expect(tester.getRect(field(i)).top,greaterThanOrEqualTo(tester.getRect(field(i-1)).bottom));
      expect(field(i).hitTestable(),findsOneWidget);
    }
    final cancel=find.widgetWithText(TextButton,app.tr('Cancel'));
    await tester.ensureVisible(cancel);await tester.pumpAndSettle();
    expect(cancel.hitTestable(),findsOneWidget);
    await tester.tap(cancel);await tester.pumpAndSettle();
    expect(applied,isEmpty);
    expect(field(0),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
    app.selectAppLanguage('en');
  });

  for(final (mode,reduced) in [('Off',false),('Full',false),('Full',true)])
  testWidgets('Windows calibration workspace validates explicit six-ink measurement ($mode, reduced $reduced)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final applied=<Int32List>[];
    bool exited=false,overlap=false;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'presets':'{}','hardware':'skipper','animationMode':mode,'measured':applied.isNotEmpty};
      if(call.method=='desktopApplyMeasuredInks'){overlap=overlap||!exited;applied.add(call.arguments as Int32List);return true;}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    tester.view.physicalSize=const Size(1280,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:app.Workspace(null,null,initialCategory:'camera')));
    await tester.pumpAndSettle();
    expect(find.text('Colour calibration workspace'),findsOneWidget);
    await tester.tap(find.text('Enter measured inks'));await tester.pumpAndSettle();
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final route=ModalRoute.of(tester.element(dialog))!;
    route.completed.then((_)=>exited=true);
    final animate=mode=='Full'&&!reduced;
    expect(route.transitionDuration==Duration.zero,!animate);
    expect(route.reverseTransitionDuration==Duration.zero,!animate);
    expect(applied,isEmpty);
    await tester.tap(find.text('Apply calibration'));await tester.pumpAndSettle();
    expect(applied,isEmpty);
    final values=['303030','E0E0E0','E0C040','B04040','405880','407048'];
    for(int i=0;i<6;i++){
      final field=find.byKey(ValueKey('windows-measured-ink-$i'));
      await tester.ensureVisible(field);await tester.enterText(field,values[i]);
    }
    await tester.tap(find.text('Apply calibration'));await tester.pumpAndSettle();
    expect(applied.single.map((v)=>v&0xffffff),values.map((v)=>int.parse(v,radix:16)));
    expect(exited,isTrue);expect(overlap,isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
