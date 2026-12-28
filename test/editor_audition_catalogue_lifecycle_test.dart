// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (failure,power,reduced) in [(false,false,false),(true,true,false),(false,false,true)])
  testWidgets('Live audition catalogue waits for a fresh foreground tap (failure=$failure,power=$power,reduced=$reduced)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final png=onePixelPng(),pending=Completer<void>();
    bool intercept=false;
    int closes=0,renders=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'Color':['Off','Skipper'],'defaultColor':1,'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'proEdit':true,'hardware':'skipper','presets':'{}',if(power)'renderBudget':'Power saving'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33};
        case 'draft':return {'texture':22};
        case 'snapshot':case 'optionPreview':return png;
        case 'smartImage':return [];
        case 'closeOptions':
          if(intercept&&++closes==1){await pending.future;}
          return null;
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
    final before=Map.of(last),count=renders;
    await tap(find.text('Looks'));await tap(find.byTooltip('Looks options'));
    await tap(find.byTooltip('Try options live'));
    final audition=find.widgetWithText(AppBar,'Try options live');
    final catalogue=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Full catalogue');
    final apply=find.widgetWithText(FilledButton,'Apply');
    expect(audition,findsOneWidget);
    expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
    intercept=true;
    await tap(catalogue);
    expect(closes,1);
    expect(tester.widget<IconButton>(catalogue).onPressed,isNull);
    expect(tester.widget<FilledButton>(apply).onPressed,isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    if(failure){pending.completeError(PlatformException(code:'cleanup'));}
    else{pending.complete();}
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet),findsNothing,reason:'Background cleanup cannot open a new catalogue');
    expect(find.text('Could not open catalogue. Try again.'),findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet),findsNothing);
    expect(audition,findsOneWidget);
    expect(tester.widget<IconButton>(catalogue).onPressed,isNotNull);
    expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
    expect(last,before);expect(renders,count);
    await tap(catalogue);
    expect(closes,2);
    final sheet=find.byType(BottomSheet),controller=tester.widget<BottomSheet>(sheet).animationController!;
    expect(controller.duration,reduced||power?Duration.zero:const Duration(milliseconds:180));
    await tester.enterText(find.byType(TextField),'Anime');await tester.pumpAndSettle();
    await tap(find.text('Anime Classic').hitTestable().first);
    expect(sheet,findsNothing);
    expect(last,before);expect(renders,count);
    await tap(apply);
    expect(audition,findsNothing);
    expect(last['Profile'],1);expect(last['fill'],before['fill']);
    expect(renders,count+1);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
