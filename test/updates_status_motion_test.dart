// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,large,light,code) in [(false,false,false,'en'),(true,false,true,'en'),(false,true,true,'en'),(false,true,false,'ar')]){
    testWidgets('Update phase changes settle the status card without delaying the real action (reduced=$reduced,large=$large,light=$light,language=$code)',(tester)async{
      app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
      app.appearance.value=light?'Light':'Dark';
      addTearDown(()=>app.appearance.value='Dark');
      tester.view.physicalSize=large?const Size(320,844):const Size(390,844);
      tester.view.devicePixelRatio=1;
      if(large)tester.platformDispatcher.textScaleFactorTestValue=2;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls=<String>[];
      var phase='downloading';
      messenger.setMockMethodCallHandler(app.updateBridge,(call)async{
        calls.add(call.method);
        return {'automatic':true,'installed':'3.43','version':'3.44','phase':phase,'supported':true,
          'size':10485760,'downloaded':phase=='downloading'?6291456:10485760,'notes':'A confirmed release note.'};
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(light?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr,child:child!),
        debugShowCheckedModeBanner:false,home:const app.SoftwareUpdates()));
      await tester.pump();await tester.pump(const Duration(milliseconds:180));
      final primary=find.byKey(const ValueKey('updates-primary')),check=find.byKey(const ValueKey('updates-check'));
      double y(){
        final animated=find.byKey(const ValueKey('updates-status-size'));
        final status=animated.evaluate().isNotEmpty?animated:find.byWidgetPredicate((w)=>w.runtimeType.toString()=='_SettingsGroup').first;
        return tester.getSize(status).height;
      }
      expect(find.text(app.tr('Downloading update…')),findsOneWidget);
      expect(find.text('6.0 MB / 10.0 MB'),findsOneWidget);
      final start=y(),primaryStart=tester.getRect(primary),checkStart=tester.getRect(check);
      expect(tester.widget<FilledButton>(primary).onPressed,isNull);
      phase='verifying';
      await tester.pump(const Duration(milliseconds:170));await tester.pump();
      expect(find.text(app.tr('Verifying update…')),findsOneWidget);
      expect(find.text('6.0 MB / 10.0 MB'),findsNothing);
      expect(find.byType(LinearProgressIndicator),findsOneWidget);
      final verifyFirst=y();
      await tester.pump(const Duration(milliseconds:55));final verifyMid=y();
      await tester.pump(const Duration(milliseconds:100));final verifyEnd=y();
      expect(tester.widget<FilledButton>(primary).onPressed,isNull);
      phase='ready';
      await tester.pump(const Duration(milliseconds:195));await tester.pump();
      expect(find.text(app.tr('Update verified and ready to install.')),findsOneWidget);
      expect(find.byType(LinearProgressIndicator),findsNothing);
      expect(find.text(app.tr('Install update')),findsOneWidget);
      expect(tester.widget<FilledButton>(primary).onPressed,isNotNull,
        reason:'Verified installation readiness must not wait for the decorative animation.');
      final readyFirst=y();
      await tester.pump(const Duration(milliseconds:55));final readyMid=y();
      await tester.pump(const Duration(milliseconds:100));final readyEnd=y();
      print('UPDATE large=$large reduced=$reduced verify=$start/$verifyFirst/$verifyMid/$verifyEnd ready=$readyFirst/$readyMid/$readyEnd primary=$primaryStart -> ${tester.getRect(primary)} check=$checkStart -> ${tester.getRect(check)}');
      void verifyMotion(double old,double first,double mid,double end){
        if(code=='en')expect((end-old).abs(),greaterThan(1));
        if((end-old).abs()<=1){
          expect(first,closeTo(old,1));expect(mid,closeTo(old,1));return;
        }
        if(reduced){
          expect(first,closeTo(end,.1));expect(mid,closeTo(end,.1));
        }else{
          expect(first,closeTo(old,.1));
          expect(mid,inExclusiveRange(old<end?old:end,old<end?end:old));
        }
      }
      verifyMotion(start,verifyFirst,verifyMid,verifyEnd);
      verifyMotion(verifyEnd,readyFirst,readyMid,readyEnd);
      expect(tester.getRect(primary),primaryStart);
      expect(tester.getRect(check),checkStart);
      expect(calls,['status','status','status']);
      expect(tester.takeException(),isNull);
      await tester.tap(primary);await tester.pumpAndSettle();
      expect(calls.where((x)=>x=='install'),hasLength(1));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
