// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final colour in [false,true])testWidgets(
      '${colour?'Colour comparison':'A/B'} remains usable with large text in a short window',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    int snapshots=0;
    final proofs=<Map>[];
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper','Cel Colour'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':colour};
        case 'inkProof':proofs.add(Map.of(call.arguments as Map));return {'texture':call.arguments['proofSlot']=='a'?91:92};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'draft':return {'texture':22};
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'snapshot':
          snapshots++;
          return png;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
      await tester.tap(finder.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    if(colour){
      await tap(find.text(app.tr('Color')));
      await tap(find.byTooltip('Compare colours'));
      expect(proofs.length,2);
    }else{
      await tap(find.text('Pin A'));
      expect(find.text('Clear A'),findsOneWidget);
      expect(snapshots,1);
      await tap(find.text('Fill'));
      expect(last['fill'],1);
      await tap(find.text('A/B'));
    }
    expect(find.widgetWithText(AppBar,'Compare'),findsOneWidget);
    tester.view.physicalSize=const Size(320,400);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(find.text('Use A').hitTestable(),findsOneWidget);
    expect(find.text('Use B').hitTestable(),findsOneWidget);
    if(!colour)expect(find.text('Swap and edit A').hitTestable(),findsOneWidget);
    // The preview remains above the scrollable controls and never collapses.
    final artwork=colour?find.byType(Texture).first:find.byType(Image).first;
    expect(tester.getSize(artwork).height,greaterThan(65));
    final help=find.text('Drag to compare · Pinch to zoom · Double-tap for 1:1');
    await tester.ensureVisible(help);await tester.pumpAndSettle();
    expect(help.hitTestable(),findsOneWidget);
    if(colour){
      await tap(find.byKey(const ValueKey('colour-a')));
      await tap(find.text('Illustration Vivid').hitTestable().last);
      expect(proofs.last['Color'],2);
      await tap(find.text('Use A'));
      expect(last['Color'],2);
    }else{
      await tap(find.text('Use A'));
      expect(last['fill'],0);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
