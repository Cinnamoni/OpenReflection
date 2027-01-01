// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadLanguagePacks);
  for(final (mode,reduced) in [('Full',false),('Full',true),('Off',false)])
  testWidgets('Windows calibration bank waits for action menu exit ($mode,$reduced)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const name='Studio daylight';
    final actions=<String>[];
    var banks=[name];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Light',
        'animationMode':mode,'languageCode':'en','measured':false,'banks':banks};
      if(['exportCalibrationLut','panelRemove'].contains(call.method)){
        expect(call.arguments,name);actions.add(call.method);
        if(call.method=='panelRemove')banks=[];
        return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      home:const app.Workspace(null,null,initialCategory:'camera')));
    await tester.pumpAndSettle();
    final options=find.byKey(const ValueKey('windows-calibration-bank-options-$name'));
    Future<void> open()async{
      if(options.evaluate().isEmpty){
        final scroll=find.descendant(of:find.byKey(const PageStorageKey('settings-camera')),
          matching:find.byType(Scrollable)).first;
        await tester.scrollUntilVisible(options,130,scrollable:scroll);
      }
      await tester.ensureVisible(options);await tester.pumpAndSettle();
      expect(options.hitTestable(),findsOneWidget);await tester.tap(options);await tester.pumpAndSettle();
    }
    final animate=mode=='Full'&&!reduced;
    for(final (label,method) in [('Export LUT (.bin)','exportCalibrationLut'),('Delete calibration profile','panelRemove')]){
      await open();
      final item=find.text(app.tr(label));
      final popup=ModalRoute.of(tester.element(item))!;
      bool closed=false;popup.completed.then((_)=>closed=true);
      expect(popup.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
      final prior=actions.length;
      await tester.tap(item);await tester.pump();
      for(int i=0;i<35&&!closed;i++){
        expect(actions.length,prior,reason:'Native action waits for menu exit');
        await tester.pump(const Duration(milliseconds:10));
      }
      expect(closed,isTrue);await tester.pumpAndSettle();
      expect(actions.length,prior+1);expect(actions.last,method);
      if(method=='exportCalibrationLut'){
        expect(find.text(app.tr('Calibration LUT exported')),findsOneWidget);
        await tester.pump(const Duration(seconds:10));await tester.pumpAndSettle();
        expect(banks,[name]);
      }
    }
    expect(actions,['exportCalibrationLut','panelRemove']);expect(banks,isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
