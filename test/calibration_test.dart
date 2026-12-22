// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  testWidgets('Professional calibration accepts two matching full sheets before installation',(tester) async {
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final previous=app.norwegian;app.norwegian=false;
    addTearDown(()=>app.norwegian=previous);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    final colors=Int32List(51);colors[0]=0xff303030;colors[1]=0xffe0e0e0;
    int page=0,accepts=0,installs=0;
    final requests=<int>[];
    bool wrong=false;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'settings':return {'presets':'{}','appearance':'Dark','hardware':'skipper','measured':installs>0,
          'mix51':installs>0,'measurementCount':installs>0?96:6,'banks':[]};
        case 'sample':
          requests.add(call.arguments as int);
          return {'photo':png,'ratio':.75,'colors':colors,'page':wrong?1-page:page,
            'message':'All 60 patches measured','quality':Int32List.fromList([100,98,90,95]),
            'confidence':Int32List.fromList(List.filled(60,90))};
        case 'acceptSheet':accepts++;page=1;return colors;
        case 'applyProfessional':
          expect(call.arguments,orderedEquals(colors));installs++;return true;
        case 'apply':fail('Professional must not install a single sheet');
        case 'releaseScan':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final target=find.text(label);
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,150);
      await tester.ensureVisible(target.last);await tester.pumpAndSettle();
      await tester.tap(target.last);await tester.pumpAndSettle();
    }
    await tap('Camera calibration');
    await tap('Professional');
    await tap('Choose chart photo');
    await tap('Accept sheet 1 and continue');
    expect(accepts,1);expect(installs,0);
    expect(find.text('Sheet 2 of 2'),findsOneWidget);
    wrong=true;
    await tap('Choose chart photo');
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Apply Professional calibration')).onPressed,isNull);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    wrong=false;
    await tap('Choose chart photo');
    await tap('Apply Professional calibration');
    expect(installs,1);
    expect(requests,[0,1,1]);
    final status=find.text('96 measured colours · Professional');
    if(status.evaluate().isEmpty)await tester.scrollUntilVisible(status,-150);
    await tester.ensureVisible(status);await tester.pumpAndSettle();
    expect(status,findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Guided Professional calibration resumes without installing the first sheet',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final previous=app.norwegian;app.norwegian=false;
    addTearDown(()=>app.norwegian=previous);
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    final samples=Int32List(51);samples[0]=0xff303030;samples[1]=0xffe0e0e0;
    String draft='';int installations=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark',
          'calibrationDraft':draft,'measured':installations>0,'measurementCount':installations>0?96:6,'banks':[]};
        case 'calibrationDraft':draft=call.arguments as String? ?? '';return true;
        case 'sample':return {'photo':png,'ratio':.75,'colors':samples,'page':call.arguments};
        case 'acceptSheet':return samples;
        case 'applyProfessional':expect(call.arguments,orderedEquals(samples));installations++;return true;
        case 'apply':fail('A single sheet must not be installed');
        case 'releaseScan':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    Future<void> tap(String label)async{
      final f=find.text(label);
      if(f.hitTestable().evaluate().isEmpty){await tester.ensureVisible(f.last);await tester.pumpAndSettle();}
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap('Camera calibration');await tap('Start calibration wizard');
    await tap('Professional');await tap('Continue');await tap('Chart is already displayed');
    await tap('Choose chart photo');await tap('Accept sheet 1 and continue');
    expect(installations,0);expect(jsonDecode(draft)['step'],3);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tap('Resume calibration wizard');
    expect(find.text('4 / 6 · Transfer sheet 2'),findsOneWidget);
    await tap('Chart is already displayed');await tap('Choose chart photo');
    await tap('Apply Professional calibration');
    expect(installations,1);
    expect(find.text('Professional calibration applied'),findsOneWidget);await tap('Finish without saving a profile');
    expect(draft,isEmpty);expect(find.text('96 measured colours · Professional'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Active and named calibration LUT exports do not apply profiles',(tester) async {
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final previous=app.norwegian;app.norwegian=false;
    addTearDown(()=>app.norwegian=previous);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final exports=<Object?>[];
    bool measured=true,cancel=false;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      if(call.method=='settings')return {'presets':'{}','appearance':'Dark','hardware':'ringlet',
        'measured':measured,'mix51':measured,'measurementCount':measured?96:6,'banks':['Daylight']};
      if(call.method=='exportCalibrationLut'){
        exports.add(call.arguments);return cancel?null:true;
      }
      fail('Unexpected calibration modification: ${call.method}');
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> showSettings()async{
      await tester.pumpWidget(MaterialApp(key:ValueKey(measured),
        theme:app.studioTheme(Brightness.dark),home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
    }
    Future<void> tap(Finder target)async{
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,150);
      await tester.ensureVisible(target.last);await tester.pumpAndSettle();
      await tester.tap(target.last);await tester.pumpAndSettle();
    }
    await showSettings();
    await tap(find.text('Camera calibration'));
    await tap(find.text('Export active LUT (.bin)'));
    expect(exports,[null]);expect(find.text('Calibration LUT exported'),findsOneWidget);
    await tap(find.byTooltip('Calibration profile options'));
    await tap(find.text('Export LUT (.bin)'));
    expect(exports,[null,'Daylight']);
    cancel=true;
    await tap(find.byTooltip('Calibration profile options'));
    await tap(find.text('Export LUT (.bin)'));
    expect(exports,[null,'Daylight','Daylight']);
    measured=false;
    await showSettings();
    await tap(find.text('Camera calibration'));
    expect(find.text('Export active LUT (.bin)'),findsNothing);
    await tap(find.byTooltip('Calibration profile options'));
    await tap(find.text('Export LUT (.bin)'));
    expect(exports,[null,'Daylight','Daylight','Daylight']);
    expect(tester.takeException(),isNull);
  });

}
