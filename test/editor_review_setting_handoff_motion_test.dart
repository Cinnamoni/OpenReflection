// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (entry,reduced,power,large) in [
    ('Ready',false,false,false),('Review from Ready',false,false,false),
    ('Direct Review',false,false,false),('Direct Review',true,false,false),
    ('Direct Review',false,true,false),('Direct Review',false,false,true),
  ]){
    testWidgets('$entry image settings exit before opening the catalogue ($reduced,$power,$large)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      int renders=0,drafts=0,sends=0,saves=0,snapshots=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Skipper Ideal'],'Color':['Off','Skipper','Ideal'],
            'defaultColor':1,'Dither':['Profile default','Adaptive','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','appearance':large?'Light':'Dark','confirmSend':true,
            if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;return {'texture':1200,'thumb':png};
          case 'draft':drafts++;return {'texture':300};
          case 'saveProject':saves++;return true;
          case 'snapshot':snapshots++;return png;
          case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      if(entry=='Direct Review'){
        await tester.tap(find.byTooltip('Tools'));await tester.pumpAndSettle();
        final send=find.widgetWithText(ListTile,'Send');await tester.ensureVisible(send);await tester.tap(send);await tester.pumpAndSettle();
      }else{
        await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pumpAndSettle();
        if(entry=='Review from Ready'){
          await tester.tap(find.byKey(const ValueKey('gallery-send')));await tester.pumpAndSettle();
        }
      }
      final review=find.byType(app.Review);
      final reviewRoute=entry=='Ready'?null:ModalRoute.of(tester.element(review))!;
      final summary=find.byTooltip('Image settings');
      await tester.tap(summary);await tester.pumpAndSettle();
      final selection=find.widgetWithText(ListTile,'Profile');
      final chooserRoute=ModalRoute.of(tester.element(selection))!,chooser=chooserRoute.animation!;
      expect((chooserRoute as ModalBottomSheetRoute).sheetAnimationStyle!.duration,
        reduced||power?Duration.zero:const Duration(milliseconds:180));
      final counts=[renders,drafts,saves,snapshots,sends];
      bool simultaneousExit=false,earlyCatalogue=false;
      await tester.tap(selection);await tester.pump();
      void sample(){
        if(chooser.status==AnimationStatus.reverse){
          simultaneousExit|=reviewRoute?.animation?.status==AnimationStatus.reverse;
        }
        final catalogue=find.byKey(const ValueKey('option-list'),skipOffstage:false);
        if(catalogue.evaluate().isNotEmpty){
          earlyCatalogue|=chooser.status!=AnimationStatus.dismissed||
            (reviewRoute!=null&&reviewRoute.animation!.status!=AnimationStatus.dismissed);
        }
      }
      sample();
      for(int i=0;i<26;i++){await tester.pump(const Duration(milliseconds:25));sample();}
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('option-list')),findsOneWidget);
      expect(review,findsNothing);
      final catalogueRoute=ModalRoute.of(tester.element(find.byKey(const ValueKey('option-list'))))!;
      expect((catalogueRoute as ModalBottomSheetRoute).sheetAnimationStyle!.duration,
        reduced||power?Duration.zero:const Duration(milliseconds:180));
      print('SUMMARY HANDOFF $entry simultaneousExit=$simultaneousExit earlyCatalogue=$earlyCatalogue');
      expect(simultaneousExit,isFalse,reason:'Only the outgoing chooser should move over Review');
      expect(earlyCatalogue,isFalse,reason:'The catalogue must not enter over a departing chooser or Review');
      expect([renders,drafts,saves,snapshots,sends],counts,reason:'Navigation alone must not change or send the photo');
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
