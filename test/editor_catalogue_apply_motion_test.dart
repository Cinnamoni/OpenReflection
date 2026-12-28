// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power) in [(false,false),(true,false),(false,true)])
  testWidgets('Enlarged proof Apply closes one surface at a time (reduced=$reduced,power=$power)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final png=onePixelPng();
    int renders=0,proofs=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime'],'Color':['Off','Skipper','Amber Light'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'proEdit':true,'hardware':'skipper','presets':'{}',if(power)'renderBudget':'Power saving'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33};
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
        case 'smartImage':return [];
        case 'optionPreview':
          if(call.arguments['previewWidth']==600)proofs++;
          return png;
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
    await tap(find.text('Fill'));
    final before=Map.of(last),beforeRenders=renders;
    await tap(find.text('Looks'));await tap(find.byTooltip('Looks options'));
    await tap(find.byKey(const ValueKey('option-choice-Profile')));
    await tester.enterText(find.byType(TextField),'Anime');await tester.pumpAndSettle();
    final option=find.text('Anime Classic');
    await tester.ensureVisible(option.last);await tester.pumpAndSettle();
    final catalogue=ModalRoute.of(tester.element(option.last))!;
    await tester.longPress(option.last);await settleCatalogueProof(tester);
    expect(proofs,1);
    final dialog=find.byType(Dialog,skipOffstage:false);
    final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,'Apply'));
    expect(apply.hitTestable(),findsOneWidget);
    expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
    final route=ModalRoute.of(tester.element(dialog))!;
    final enter=route.transitionDuration,exit=route.reverseTransitionDuration;
    await tester.tap(apply);await tester.pump();
    bool overlap=false,earlyRender=false;
    for(int i=0;i<20;i++){
      overlap|=dialog.evaluate().isNotEmpty&&catalogue.animation?.status==AnimationStatus.reverse;
      earlyRender|=dialog.evaluate().isNotEmpty&&renders!=beforeRenders;
      await tester.pump(const Duration(milliseconds:20));
    }
    await tester.pumpAndSettle();
    print('APPLY dialog enter=$enter exit=$exit overlap=$overlap renderBehindDialog=$earlyRender');
    expect(dialog,findsNothing);
    expect(find.byType(TextField),findsNothing);
    expect(find.byKey(const ValueKey('option-panel-Looks')),findsOneWidget);
    expect(last['Profile'],1);expect(last['fill'],before['fill']);
    expect(renders,beforeRenders+1);
    expect(overlap,isFalse,reason:'The catalogue must not start closing during dialog exit');
    expect(earlyRender,isFalse,reason:'Do not commit the inspected recipe during dialog exit');
    expect(enter,reduced||power?Duration.zero:const Duration(milliseconds:150));
    expect(exit,reduced||power?Duration.zero:const Duration(milliseconds:150));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
