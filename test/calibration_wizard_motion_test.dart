// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,standard) in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)]){
    testWidgets('Guided camera calibration stays settled during native work (reduced=$reduced,power=$power,standard=$standard)',(tester)async{
      tester.view.physicalSize=standard?const Size(360,800):const Size(390,844);
      if(standard)tester.platformDispatcher.textScaleFactorTestValue=1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final previous=app.norwegian;app.norwegian=false;
      addTearDown(()=>app.norwegian=previous);
      final sample=Completer<Map?>();
      String draft='';
      int saves=0,captures=0;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':standard?'Light':'Dark',
            'calibrationDraft':draft,'banks':[],if(power)'renderBudget':'Power saving'};
          case 'calibrationDraft':draft=call.arguments as String? ?? '';saves++;return true;
          case 'sample':expect(call.arguments,standard?-2:0);captures++;return sample.future;
          case 'apply':case 'applyProfessional':fail('Do not install calibration while waiting or on cancellation.');
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.appearance.value=standard?'Light':'Dark';
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(standard?Brightness.light:Brightness.dark),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      Future<void> tap(String label)async{
        final f=find.text(label);
        if(f.hitTestable().evaluate().isEmpty){await tester.ensureVisible(f.last);await tester.pumpAndSettle();}
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap('Camera calibration');await tap('Start calibration wizard');
      if(!standard)await tap('Professional');await tap('Continue');
      final count=standard?4:6,from=2/(standard?4:6),to=3/(standard?4:6);
      final stage=find.byWidgetPredicate((w)=>w is LinearProgressIndicator&&w.semanticsLabel=='Calibration progress');
      double progress()=>tester.widget<LinearProgressIndicator>(stage).value!;
      expect(progress(),closeTo(from,.001));
      await tester.tap(find.text('Chart is already displayed'));
      await tester.pump();
      expect(find.text('3 / $count · Capture sheet 1'),findsOneWidget);
      expect(tester.widget<LinearProgressIndicator>(stage).semanticsValue,'3 / $count');
      final first=progress();
      await tester.pump();
      await tester.pump(const Duration(milliseconds:55));
      final middle=progress();
      await tester.pumpAndSettle();
      expect(progress(),to);
      final heading=find.text('3 / $count · Capture sheet 1');
      final choose=find.text('Choose chart photo');
      final primary=find.ancestor(of:find.text('Photograph chart'),matching:find.byWidgetPredicate((w)=>w is FilledButton));
      final headingRect=tester.getRect(heading),chooseRect=tester.getRect(choose),primaryRect=tester.getRect(primary);
      await tester.tap(choose);await tester.pump();
      await tester.pump(const Duration(milliseconds:100));
      expect(captures,1);
      expect(tester.getRect(heading),headingRect,reason:'Native wait must not move the stage.');
      expect(tester.getRect(choose),chooseRect);
      expect(tester.getRect(primary),primaryRect);
      expect(tester.widget<FilledButton>(primary).onPressed,isNull);
      expect(progress(),to);
      expect(jsonDecode(draft)['step'],2);
      await tester.tap(choose,warnIfMissed:false);await tester.pump(const Duration(milliseconds:100));
      expect(captures,1);
      sample.complete(null);await tester.pumpAndSettle();
      expect(tester.getRect(heading),headingRect);
      expect(tester.getRect(choose),chooseRect);
      expect(tester.widget<FilledButton>(primary).onPressed,isNotNull);
      expect(saves,2);
      if(reduced||power){expect(first,to);expect(middle,to);}
      else{expect(first,closeTo(from,.001));expect(middle,inExclusiveRange(from,to));}
      expect(tester.takeException(),isNull);
    });
  }
}
