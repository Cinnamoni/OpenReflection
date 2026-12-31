// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced) in [('Full',false),('Off',false),('Full',true)]){
    testWidgets('Windows appearance saves only after dialog dismissal ($mode, reduced $reduced)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage('en');
      final oldAppearance=app.appearance.value;
      addTearDown(()=>app.appearance.value=oldAppearance);
      tester.view.physicalSize=const Size(1200,850);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final writes=<Map<String,dynamic>>[];
      var exited=false,overlap=false;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'settings':return {'hardware':'skipper','presets':'{}','languageCode':'en',
            'appearance':'Dark','animationMode':mode};
          case 'saveDesktopVisual':
            overlap=overlap||!exited;
            writes.add(jsonDecode(call.arguments as String) as Map<String,dynamic>);
            return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        home:const app.Workspace(null,null,initialCategory:'appearance')));
      await tester.pumpAndSettle();
      final entry=find.widgetWithText(ListTile,'Windows appearance');
      final dialog=find.byKey(const ValueKey('windows-form-dialog'),skipOffstage:false);
      Finder choice(String type,String value)=>find.byKey(ValueKey('windows-appearance-$type-$value'));
      final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,'Cancel'));
      final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,'Apply'));
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      Future<void> open()async{
        await tap(entry);
        expect(dialog,findsOneWidget);
        exited=false;
        final route=ModalRoute.of(tester.element(dialog))!;
        route.completed.then((_)=>exited=true);
        final animate=mode=='Full'&&!reduced;
        expect(route.transitionDuration==Duration.zero,!animate);
        expect(route.reverseTransitionDuration==Duration.zero,!animate);
      }
      await open();
      final oldDensity=tester.widget<RadioListTile<String>>(choice('density','Comfortable')).groupValue!;
      final other=oldDensity=='Comfortable'?'Compact':'Comfortable';
      await tap(choice('density',other));await tap(cancel);
      expect(exited,isTrue);expect(writes,isEmpty);
      await open();
      expect(tester.widget<RadioListTile<String>>(choice('density',oldDensity)).selected,isTrue);
      await tap(choice('density',other));await tap(apply);
      expect(exited,isTrue);expect(overlap,isFalse);
      expect(writes.single['density'],other);
      await open();
      expect(tester.widget<RadioListTile<String>>(choice('density',other)).selected,isTrue);
      await tap(choice('density',oldDensity));await tap(apply);
      expect(writes.last['density'],oldDensity);
      expect(writes,hasLength(2));expect(overlap,isFalse);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
