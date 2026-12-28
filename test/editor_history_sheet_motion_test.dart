// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,large) in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)]){
    testWidgets('History and simulation use one editor sheet at a time (reduced=$reduced,power=$power,large=$large)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);
      tester.view.devicePixelRatio=1;
      if(large)tester.platformDispatcher.textScaleFactorTestValue=2;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      int renders=0,drafts=0,saves=0,proofs=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','proEdit':true,'appearance':large?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200};
          case 'draft':drafts++;return {'texture':300};
          case 'optionPreview':case 'snapshot':return png;
          case 'inkProof':proofs++;return png;
          case 'smartImage':return [];
          case 'saveProject':saves++;return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        expect(f.last.hitTestable(),findsOneWidget);
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Adjust'));await tap(find.byTooltip('Brightness +1'));
      await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
      expect(last['Brightness'],1);
      final before=Map.of(last),beforeRenders=renders,beforeDrafts=drafts,beforeSaves=saves;
      final sheets=find.byType(BottomSheet,skipOffstage:false);
      final durations=<Duration>[],reverseDurations=<Duration>[],peaks=<int>[];
      void record(){
        final controller=tester.widget<BottomSheet>(sheets).animationController!;
        durations.add(controller.duration!);reverseDurations.add(controller.reverseDuration!);
      }
      Future<void> handoff(Finder choice)async{
        // Neither the outgoing nor incoming sheet should be covered by a
        // second moving sheet or a second dimming barrier.
        if(choice.evaluate().isEmpty){
          await tester.scrollUntilVisible(choice,120,scrollable:find.descendant(of:sheets,matching:find.byType(Scrollable)).first);
        }
        await tester.ensureVisible(choice.last);await tester.pumpAndSettle();
        await tester.tap(choice.last);await tester.pump();
        int peak=sheets.evaluate().length;
        for(int i=0;i<12;i++){
          await tester.pump(const Duration(milliseconds:35));
          if(sheets.evaluate().length>peak)peak=sheets.evaluate().length;
        }
        await tester.pumpAndSettle();
        peaks.add(peak);expect(sheets,findsOneWidget);
      }
      await tap(find.byTooltip('Tools'));record();
      await handoff(find.text('History'));
      final start=find.text('1 · Start');
      expect(start,findsOneWidget);record();
      await handoff(start);
      expect(find.text('Restore').hitTestable(),findsOneWidget);
      record();
      final compare=find.widgetWithText(AppBar,'Compare',skipOffstage:false);
      await tester.tap(find.text('Compare with current'));await tester.pump();
      expect(proofs,1,reason:'Proof preparation need not wait for a decorative exit');
      bool overlap=sheets.evaluate().isNotEmpty&&compare.evaluate().isNotEmpty;
      for(int i=0;i<13;i++){
        await tester.pump(const Duration(milliseconds:35));
        overlap|=sheets.evaluate().isNotEmpty&&compare.evaluate().isNotEmpty;
      }
      await tester.pumpAndSettle();
      expect(compare,findsOneWidget);expect(sheets,findsNothing);
      final comparisonRoute=ModalRoute.of(tester.element(compare))!;
      print('HISTORY compare overlap=$overlap enter=${comparisonRoute.transitionDuration} exit=${comparisonRoute.reverseTransitionDuration}');
      expect(overlap,isFalse,reason:'The history action menu must finish closing before the comparison enters');
      expect(comparisonRoute.transitionDuration,reduced||power?Duration.zero:const Duration(milliseconds:240));
      expect(comparisonRoute.reverseTransitionDuration,reduced||power?Duration.zero:const Duration(milliseconds:140));
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(compare,findsNothing);

      await tap(find.byTooltip('Tools'));record();
      await handoff(find.text('Simulation'));
      expect(find.text('Frame simulation'),findsOneWidget);
      record();
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(sheets,findsNothing);
      print('HISTORY sheet peaks=$peaks durations=$durations reverse=$reverseDurations');
      expect(peaks,[1,1,1]);
      final forward=reduced||power?Duration.zero:const Duration(milliseconds:180);
      final reverse=reduced||power?Duration.zero:const Duration(milliseconds:140);
      expect(durations,everyElement(forward));expect(reverseDurations,everyElement(reverse));
      expect(last,before);expect(renders,beforeRenders);expect(drafts,beforeDrafts);expect(saves,beforeSaves);
      expect(find.byTooltip('Undo').hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
