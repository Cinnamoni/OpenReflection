// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  for(final (reduced,power,compact,rtl) in [(false,false,false,false),(true,false,false,false),(false,true,false,false),(false,false,true,false),(false,false,false,true)])
  testWidgets('Auto comparison approval closes one moving route at a time (reduced=$reduced,power=$power,compact=$compact,rtl=$rtl)',(tester)async{
    tester.view.physicalSize=compact?const Size(390,844):const Size(360,740);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=compact?2:1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final proofs=<Map>[];
    int renders=0,cleanup=0,scoreCalls=0,smartCalls=0,drafts=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
          'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
            'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':rtl?'ar':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':compact?'Light':'Dark','learnAuto':false,if(power)'renderBudget':'Power saving'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'snapshot':return png;
        case 'optionPreview':return png;
        case 'inkProof':
          if(call.arguments['proofSlot']!=null){
            proofs.add(Map.of(call.arguments as Map));
            return {'texture':call.arguments['proofSlot']=='a'?91:92};
          }
          return png;
        case 'render':
          renders++;last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
        case 'closeOptions':cleanup++;return null;
        case 'draft':drafts++;return {'texture':13};
        case 'saveProject':return true;
        case 'smartImage':smartCalls++;return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
        case 'scorePreviewBatch':return null;
        case 'scorePreview':
          final m=call.arguments as Map;
          if(m['autoMetrics']!=true)return 65.0;
          scoreCalls++;
          if(m['autoNative']==true)return <num>[0,0,0,0];
          return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(String text)async{
      final f=find.text(app.tr(text));
      if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap('Choose photo');
    final opening=Map.of(last);
    await tap('Auto');
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    final winner=Map.of(last),count=renders;
    expect(winner,isNot(opening));
    expect(find.text(app.tr('Auto suggestions')),findsOneWidget);
    final suggestions=find.text(app.tr('Auto suggestions')),sheet=ModalRoute.of(tester.element(suggestions))!;
    final sheetMotion=sheet.animation!,sheetDuration=tester.widget<BottomSheet>(find.byType(BottomSheet)).animationController!.duration;
    final scored=scoreCalls,smart=smartCalls,beforeDrafts=drafts,beforeCleanup=cleanup;
    // Back from an uncommitted comparison returns to the same suggestions.
    await tap('Compare any two');
    final comparison=find.widgetWithText(AppBar,app.tr('Compare'));
    expect(comparison,findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(suggestions,findsOneWidget);
    expect(last,winner);expect(renders,count);
    await tap('Compare any two');
    final page=ModalRoute.of(tester.element(comparison))!,pageMotion=page.animation!;
    final transition=find.ancestor(of:comparison,matching:find.byType(SlideTransition)).first;
    final pageScaffold=find.ancestor(of:comparison,matching:find.byType(Scaffold)).first;
    final atRest=tester.getRect(pageScaffold);
    expect(tester.widget<SlideTransition>(transition).textDirection,rtl?TextDirection.rtl:TextDirection.ltr);
    final useB=find.widgetWithText(FilledButton,app.tr('Use B'));
    expect(useB.hitTestable(),findsOneWidget);
    final newB=Map.of(proofs.last);
    final phases=<String>[];
    bool overlap=false;
    await tester.tap(useB);await tester.pump();
    void sample(){
      phases.add('${pageMotion.status.name}/${sheetMotion.status.name}');
      overlap|=pageMotion.status==AnimationStatus.reverse&&sheetMotion.status==AnimationStatus.reverse;
    }
    sample();
    if(!reduced&&!power){
      // A second Back during the brief handoff cannot dismiss the result
      // sheet and lose the already verified comparison choice.
      await tester.binding.handlePopRoute();await tester.pump();sample();
    }
    for(int i=0;i<20;i++){
      await tester.pump(const Duration(milliseconds:20));sample();
      if(i==3){
        if(!reduced&&!power){
          expect(tester.widget<SlideTransition>(transition).position.value.dx,inExclusiveRange(0,1));
          expect(tester.getRect(pageScaffold).left,rtl?lessThan(atRest.left):greaterThan(atRest.left));
          expect(find.ancestor(of:transition,matching:find.byType(FadeTransition)),findsNothing,
            reason:'Dense pages must not fade their controls through each other');
        }
      }
    }
    await tester.pumpAndSettle();
    print('AUTO APPROVAL overlap=$overlap sheet=$sheetDuration page=${page.transitionDuration} phases=$phases');
    expect(overlap,isFalse,reason:'Only one route should be moving while applying the verified comparison');
    expect(sheetDuration,reduced||power?Duration.zero:const Duration(milliseconds:180));
    expect(page.transitionDuration,reduced||power?Duration.zero:const Duration(milliseconds:240));
    expect(comparison,findsNothing);expect(suggestions,findsNothing);
    expect(last,isNot(winner));expect(renders,count+1);
    expect(scoreCalls,scored);expect(smartCalls,smart);expect(drafts,beforeDrafts+1);
    expect(cleanup,beforeCleanup+1);
    for(final e in newB.entries){
      if(!['paper','distanceSim','proofSession','proofSlot'].contains(e.key)){
        expect(last[e.key],e.value,reason:'Apply verified candidate field ${e.key}');
      }
    }
    expect(last['paper'],winner['paper']);
    await tester.tap(find.byTooltip(app.tr('Undo')));await tester.pumpAndSettle();
    expect(last,opening);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());app.norwegian=false;
  });
}
