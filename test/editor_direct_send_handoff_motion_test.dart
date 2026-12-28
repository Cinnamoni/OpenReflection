// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,large,confirm,dirty) in [(false,false,false,false,false),(false,false,false,true,false),
    (true,false,false,false,false),(false,true,false,false,false),(false,false,true,true,false),
    (false,false,false,true,true)]){
    testWidgets('Direct Send prepares during Tools exit but opens after it (reduced=$reduced,power=$power,large=$large,confirm=$confirm,dirty=$dirty)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng(),pendingSave=Completer<bool>();
      bool holdSave=false;
      int renders=0,drafts=0,saves=0,snapshots=0,sends=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','appearance':large?'Light':'Dark','confirmSend':confirm,
            if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;return {'texture':1200,'thumb':png};
          case 'draft':drafts++;return {'texture':300};
          case 'saveProject':saves++;return holdSave?pendingSave.future:true;
          case 'snapshot':snapshots++;return png;
          case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
      final beforeSaves=saves;
      if(dirty){
        holdSave=true;
        await tester.tap(find.text('Fill'));await tester.pumpAndSettle();
      }
      final beforeRenders=renders,beforeDrafts=drafts,beforeSnapshots=snapshots;
      await tester.tap(find.byTooltip('Tools'));await tester.pumpAndSettle();
      final action=find.widgetWithText(ListTile,'Send');
      await tester.ensureVisible(action);await tester.pumpAndSettle();
      expect(action.hitTestable(),findsOneWidget);
      final oldRoute=ModalRoute.of(tester.element(action))!,old=oldRoute.animation!;
      final review=find.byType(app.Review,skipOffstage:false);
      bool overlap=false,prepared=false,startedEarly=false;
      await tester.tap(action);await tester.pump();
      void sample(){
        if(old.status==AnimationStatus.reverse){
          prepared|=snapshots>beforeSnapshots;
          startedEarly|=sends>0;
          if(review.evaluate().isNotEmpty){
            final route=ModalRoute.of(tester.element(review))!;
            overlap|=route.animation?.status==AnimationStatus.forward;
          }
        }
      }
      sample();
      for(int i=0;i<20;i++){
        await tester.pump(const Duration(milliseconds:25));sample();
        if(i==8&&dirty){
          expect(old.status,AnimationStatus.dismissed);
          expect(review,findsNothing,reason:'Menu exit cannot bypass an unacknowledged edit save');
          expect(snapshots,beforeSnapshots);expect(sends,0);
          expect(saves,beforeSaves+1);
          holdSave=false;pendingSave.complete(true);
        }
      }
      await tester.pumpAndSettle();
      expect(review,findsOneWidget);
      final route=ModalRoute.of(tester.element(review))!;
      print('SEND HANDOFF overlap=$overlap prepared=$prepared early=$startedEarly duration=${route.transitionDuration} saves=${saves-beforeSaves}');
      expect(overlap,isFalse);
      expect(startedEarly,isFalse,reason:'No transfer starts behind the departing Tools menu');
      if(!reduced&&!power&&!dirty)expect(prepared,isTrue,reason:'Prepare the approved image while the menu exits');
      expect(route.transitionDuration,reduced||power?Duration.zero:const Duration(milliseconds:240));
      final slide=find.ancestor(of:review,matching:find.byType(SlideTransition)).first;
      expect(find.ancestor(of:slide,matching:find.byType(FadeTransition)),findsNothing);
      expect(snapshots,beforeSnapshots+1);
      expect(saves,beforeSaves+(dirty?1:0),reason:'Only the changed recipe needs a write');
      expect(renders,beforeRenders);expect(drafts,beforeDrafts);
      expect(sends,confirm?0:1);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
