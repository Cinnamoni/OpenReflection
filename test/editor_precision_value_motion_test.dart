// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (modal,large,reduced,power) in [(false,false,false,false),(false,true,false,false),(true,true,true,false),(false,true,false,true)]){
    testWidgets('Numeric editor controls retain their geometry (modal=$modal,large=$large,reduced=$reduced,power=$power)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
            'Color':['Off','Skipper'],'defaultColor':1,'Dither':['Profile default','Adaptive'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','proEdit':true,
            'appearance':modal?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
          case 'draft':return {'texture':22};
          case 'snapshot':case 'optionPreview':return png;
          case 'smartImage':return [];
          case 'saveProject':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      if(modal){
        await tap(find.text('Looks'));await tap(find.byTooltip('Looks options'));
      }else{
        await tap(find.text('Adjust'));
      }
      final entry=find.byTooltip('Brightness · Enter value');
      if(entry.hitTestable().evaluate().isEmpty&&modal){
        final panel=find.byKey(const ValueKey('option-panel-Looks'));
        await tester.scrollUntilVisible(entry,120,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
      }
      await tester.ensureVisible(entry);await tester.pumpAndSettle();
      final initial=tester.getRect(entry);
      final slider=find.byKey(ValueKey(modal?'option-slider-Brightness':'value-Brightness'));
      final track=tester.getRect(slider);
      for(final value in [-60,9,10,0]){
        await tap(entry);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
        final dialog=find.byType(AlertDialog);
        final route=ModalRoute.of(tester.element(dialog))!;
        final field=find.byType(TextFormField),apply=find.widgetWithText(FilledButton,'Apply');
        final enter=route.transitionDuration,exit=route.reverseTransitionDuration;
        if(large&&value==-60){
          // The numeric keyboard consumes real viewport height on a phone.
          tester.view.viewInsets=const FakeViewPadding(bottom:320);
          addTearDown(tester.view.resetViewInsets);
          await tester.pumpAndSettle();
          print('NUMBER keyboard dialog=${tester.getRect(dialog)} field=${tester.getRect(field)} apply=${tester.getRect(apply)} enter=$enter exit=$exit');
          expect(field.hitTestable(),findsOneWidget);
          expect(apply.hitTestable(),findsOneWidget);
          final before=Map.of(last);
          await tester.enterText(field,'999');await tester.tap(apply);await tester.pumpAndSettle();
          final validation=find.text('Enter a whole number in range');
          expect(validation,findsOneWidget);
          expect(last,before);
          // An invalid value must leave both the input and retry action
          // reachable, even while the keyboard keeps the viewport short.
          await tester.ensureVisible(field);await tester.pumpAndSettle();
          expect(field.hitTestable(),findsOneWidget);
          expect(apply.hitTestable(),findsOneWidget);
        }
        expect(enter,reduced||power?Duration.zero:const Duration(milliseconds:150));
        expect(exit,reduced||power?Duration.zero:const Duration(milliseconds:150));
        await tester.enterText(field,'$value');
        await tester.tap(apply);await tester.pumpAndSettle();
        if(large&&value==-60){tester.view.resetViewInsets();await tester.pumpAndSettle();}
        await tester.ensureVisible(entry);await tester.pumpAndSettle();
        final current=tester.getRect(entry);
        debugPrint('Value $value: width ${current.width} (initial ${initial.width})');
        expect(current.left,closeTo(initial.left,.1),reason:'The value pill must not push the name sideways');
        expect(current.width,closeTo(initial.width,.1));
        expect(tester.getRect(slider).width,closeTo(track.width,.1));
        expect(tester.widget<Slider>(slider).value,value);
        if(!modal&&value==9){
          // Inspect the live +/- acknowledgement, not only the settled dialog.
          await tester.tap(find.byTooltip('Brightness +1'));await tester.pump();
          expect(tester.getRect(entry).left,closeTo(initial.left,.1));
          expect(tester.widget<Slider>(slider).value,10);
          final switching=find.descendant(of:entry,matching:find.byType(AnimatedSwitcher));
          if(reduced||power)expect(switching,findsNothing);
          else{
            expect(switching,findsOneWidget);
            expect(tester.widget<AnimatedSwitcher>(switching).duration,const Duration(milliseconds:80));
            await tester.pump(const Duration(milliseconds:30));
            expect(tester.getRect(entry).width,closeTo(initial.width,.1));
          }
          await tester.pumpAndSettle();
        }
      }
      expect(last['Brightness'],0);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
