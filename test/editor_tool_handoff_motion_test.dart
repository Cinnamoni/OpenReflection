// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,large) in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)]){
    testWidgets('Dedicated editor tools replace the options panel without overlapping moving routes (reduced=$reduced,power=$power,large=$large)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);tester.view.devicePixelRatio=1;
      if(large)tester.platformDispatcher.textScaleFactorTestValue=2;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      int renders=0,drafts=0,saves=0,lookWrites=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime'],'Color':['Off','Skipper','Amber Light'],'defaultColor':1,
            'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':jsonEncode({'Warm proof':{'Brightness':13}}),
            'proEdit':true,'appearance':large?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200};
          case 'draft':drafts++;return {'texture':300};
          case 'optionPreview':
            if(call.arguments['proofSlot']=='audition')return {'texture':90};
            return png;
          case 'inkProof':return {'texture':call.arguments['proofSlot']=='a'?91:92};
          case 'snapshot':return png;
          case 'smartImage':return [];
          case 'saveProject':saves++;return true;
          case 'presets':lookWrites++;return true;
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
      await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
      final before=Map.of(last),beforeRenders=renders,beforeDrafts=drafts,beforeSaves=saves;
      final overlaps=<bool>[];
      final sheetDurations=<Duration>[],pageDurations=<Duration>[];
      Future<void> openPanel(String group)async{
        await tap(find.text(app.tr(group)));await tap(find.byTooltip('${app.tr(group)} options'));
        final sheet=find.byType(BottomSheet);
        sheetDurations.add(tester.widget<BottomSheet>(sheet).animationController!.duration!);
      }
      Future<void> handoff(String group,Finder action,Finder incoming,{bool fullPage=false,double scrollDelta=150})async{
        final panel=group=='Adjust'?find.byType(BottomSheet,skipOffstage:false):
          find.byKey(ValueKey('option-panel-$group'),skipOffstage:false);
        if(action.evaluate().isEmpty){
          await tester.scrollUntilVisible(action,scrollDelta,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
        }
        await tester.ensureVisible(action.last);await tester.pumpAndSettle();
        expect(action.last.hitTestable(),findsOneWidget);
        await tester.tap(action.last);await tester.pump();
        bool overlapping=panel.evaluate().isNotEmpty&&incoming.evaluate().isNotEmpty;
        for(int i=0;i<13;i++){
          await tester.pump(const Duration(milliseconds:35));
          overlapping|=panel.evaluate().isNotEmpty&&incoming.evaluate().isNotEmpty;
        }
        await tester.pumpAndSettle();
        expect(incoming,findsOneWidget);expect(panel,findsNothing);
        overlaps.add(overlapping);
        if(fullPage){
          final route=ModalRoute.of(tester.element(incoming))!;
          pageDurations.add(route.transitionDuration);
        }else{
          sheetDurations.add(tester.widget<BottomSheet>(find.byType(BottomSheet)).animationController!.duration!);
        }
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
        expect(incoming,findsNothing);
      }
      await openPanel('Looks');
      await handoff('Looks',find.text('Saved looks'),find.text('Warm proof',skipOffstage:false));
      await openPanel('Looks');
      await tap(find.text('Saved looks'));
      final savedSheet=find.byType(BottomSheet,skipOffstage:false);
      final nameDialog=find.byType(AlertDialog,skipOffstage:false);
      final saveLook=find.text('Save current look');
      await tester.ensureVisible(saveLook);await tester.pumpAndSettle();
      expect(saveLook.hitTestable(),findsOneWidget);
      await tester.tap(saveLook);await tester.pump();
      bool nameOverlap=savedSheet.evaluate().isNotEmpty&&nameDialog.evaluate().isNotEmpty;
      for(int i=0;i<13;i++){
        await tester.pump(const Duration(milliseconds:35));
        nameOverlap|=savedSheet.evaluate().isNotEmpty&&nameDialog.evaluate().isNotEmpty;
      }
      await tester.pumpAndSettle();
      expect(nameDialog,findsOneWidget);expect(savedSheet,findsNothing);
      final nameRoute=ModalRoute.of(tester.element(nameDialog))!;
      print('LOOK name overlap=$nameOverlap enter=${nameRoute.transitionDuration} exit=${nameRoute.reverseTransitionDuration}');
      expect(nameOverlap,isFalse,reason:'Saved looks must leave before showing the name dialog');
      expect(nameRoute.transitionDuration,reduced||power?Duration.zero:const Duration(milliseconds:150));
      expect(nameRoute.reverseTransitionDuration,reduced||power?Duration.zero:const Duration(milliseconds:150));
      expect(tester.widget<TextField>(find.byType(TextField)).autofocus,isTrue);
      if(large){
        // The keyboard comes up only after the outgoing catalogue is gone.
        tester.view.viewInsets=const FakeViewPadding(bottom:320);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        print('LOOK keyboard dialog=${tester.getRect(nameDialog)} field=${tester.getRect(find.byType(TextField))} save=${tester.getRect(find.widgetWithText(TextButton,'Save'))}');
        expect(find.byType(TextField).hitTestable(),findsOneWidget);
        expect(find.widgetWithText(TextButton,'Save').hitTestable(),findsOneWidget);
      }
      await tester.enterText(find.byType(TextField),'Cancelled name');
      await tap(find.widgetWithText(TextButton,'Cancel'));
      if(large){tester.view.resetViewInsets();await tester.pumpAndSettle();}
      expect(lookWrites,0);expect(nameDialog,findsNothing);
      await openPanel('Color');
      final advanced=find.text('Advanced colour'),colorPanel=find.byKey(const ValueKey('option-panel-Color'));
      if(advanced.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(advanced,150,
        scrollable:find.descendant(of:colorPanel,matching:find.byType(Scrollable)).first);
      await tap(advanced);
      await handoff('Color',find.text('Mixer'),find.widgetWithText(AppBar,'Mixer',skipOffstage:false),fullPage:true);
      await openPanel('Color');
      await handoff('Color',find.text('Compare colours'),find.byType(app.ColourComparison,skipOffstage:false),fullPage:true,scrollDelta:-150);
      await openPanel('Looks');
      await handoff('Looks',find.byTooltip('Try options live'),find.widgetWithText(AppBar,'Try options live',skipOffstage:false),fullPage:true,scrollDelta:-150);
      await openPanel('Adjust');
      await handoff('Adjust',find.text('Selective'),find.widgetWithText(AppBar,'Selective',skipOffstage:false),fullPage:true);
      await openPanel('Frame');
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.byType(BottomSheet),findsNothing);
      print('TOOL overlaps=$overlaps sheets=$sheetDurations pages=$pageDurations');
      expect(overlaps,[false,false,false,false,false]);
      expect(sheetDurations,everyElement(reduced||power?Duration.zero:const Duration(milliseconds:180)));
      expect(pageDurations,everyElement(reduced||power?Duration.zero:const Duration(milliseconds:240)));
      expect(last,before);expect(renders,beforeRenders);expect(drafts,beforeDrafts);expect(saves,beforeSaves);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
