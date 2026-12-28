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
    testWidgets('Tools hands off Auto preferences, Lab and diagnostics after its exit (reduced=$reduced,power=$power,large=$large)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      final saved=jsonEncode({'edit':{...app.editorDefaults(1),'Dither':1},'past':[],'future':[]});
      int renders=0,drafts=0,saves=0,preferences=0,labProofs=0,shadowProofs=0,reports=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','advanced':true,
            'Profile':['Default','Anime','Manga','People'],'defaultColor':1,
            'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive','Adaptive ordered','No Dithering'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','proEdit':true,'learnAuto':false,
            'appearance':large?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':return [['a',1700000000000,png]];
          case 'list':return [];
          case 'openProject':return saved;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'draft':drafts++;return {'texture':300};
          case 'optionPreview':case 'snapshot':return png;
          case 'inkProof':labProofs++;return png;
          case 'shadowProof':shadowProofs++;return {'texture':93};
          case 'renderReport':
            reports++;return {'image':png,'counts':[320000,320000,320000,320000,320000,320000],
              'outside':10000,'black':100,'white':100,'changes':20000,'error':.123};
          case 'setAutoPreferences':preferences++;return true;
          case 'saveProject':saves++;return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
      }
      final resume=find.byKey(const ValueKey('home-continue-project'));
      if(resume.evaluate().isEmpty)await tester.scrollUntilVisible(resume,150,scrollable:find.byType(Scrollable).first);
      await tap(resume);await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
      final before=Map.of(last),beforeRenders=renders,beforeDrafts=drafts,beforeSaves=saves;
      final overlaps=<bool>[],sheets=<Duration>[],pages=<Duration>[];
      Future<void> handoff(String name,Finder incoming,{bool page=false})async{
        await tap(find.byTooltip('Tools'));
        final action=find.widgetWithText(ListTile,name);
        if(action.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(action,150,scrollable:find.byType(Scrollable).last);
        await tester.ensureVisible(action);await tester.pumpAndSettle();
        expect(action.hitTestable(),findsOneWidget);
        final route=ModalRoute.of(tester.element(action))!,old=route.animation!;
        sheets.add(tester.widget<BottomSheet>(find.byType(BottomSheet)).animationController!.duration!);
        await tester.tap(action);await tester.pump();
        bool overlap=false;
        void sample(){
          if(incoming.evaluate().isNotEmpty){
            final next=ModalRoute.of(tester.element(incoming));
            if(next!=route&&old.status==AnimationStatus.reverse&&next?.animation?.status==AnimationStatus.forward)overlap=true;
          }
        }
        sample();
        for(int i=0;i<20;i++){
          await tester.pump(const Duration(milliseconds:25));sample();
        }
        await tester.pumpAndSettle();
        expect(incoming,findsOneWidget);
        expect(find.widgetWithText(ListTile,name),findsNothing);
        overlaps.add(overlap);
        final next=ModalRoute.of(tester.element(incoming))!;
        if(page){
          pages.add(next.transitionDuration);
          final slide=find.ancestor(of:incoming,matching:find.byType(SlideTransition)).first;
          expect(tester.widget<SlideTransition>(slide).textDirection,TextDirection.ltr);
          expect(find.ancestor(of:slide,matching:find.byType(FadeTransition)),findsNothing);
        }else{
          sheets.add(tester.widget<BottomSheet>(find.byType(BottomSheet)).animationController!.duration!);
        }
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
        expect(incoming,findsNothing);
      }
      await handoff('Auto preferences',find.widgetWithText(FilledButton,'Save preferences',skipOffstage:false));
      await handoff('Lab',find.widgetWithText(AppBar,'Lab',skipOffstage:false),page:true);
      await handoff('Shadow inspection',find.byType(app.ShadowInspector,skipOffstage:false),page:true);
      await handoff('Report',find.text('Rendering diagnostics',skipOffstage:false));
      print('TOOLS SUCCESSORS overlaps=$overlaps sheets=$sheets pages=$pages');
      expect(overlaps,[false,false,false,false]);
      expect(sheets,everyElement(reduced||power?Duration.zero:const Duration(milliseconds:180)));
      expect(pages,everyElement(reduced||power?Duration.zero:const Duration(milliseconds:240)));
      expect(labProofs,4);expect(shadowProofs,1);expect(reports,1);expect(preferences,0);
      expect(last,before);expect(renders,beforeRenders);expect(drafts,beforeDrafts);expect(saves,beforeSaves);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
