// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Lab announces the selected panel and keeps Retry separately actionable',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gate=Completer<Uint8List?>();
    final png=onePixelPng();
    final requests=List<int>.filled(4,0);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive',
            'Adaptive ordered','No Dithering'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':return png;
        case 'inkProof':
          final panel=call.arguments['labIndex'] as int;
          requests[panel]++;
          return panel==0&&requests[0]==1?gate.future:png;
        case 'render':case 'draft':return {'texture':1200,'thumb':png};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    final handle=tester.ensureSemantics();
    try{
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));await tap(find.byTooltip('Tools'));await tap(find.text('Lab'));
      expect(requests,[1,1,1,1]);
      SemanticsNode panel(String letter){
        final finder=find.bySemanticsLabel(letter);
        expect(finder,findsOneWidget,reason:'Each panel must have one unambiguous label');
        return tester.getSemantics(finder);
      }
      void selection(String selected){
        for(final letter in ['A','B','C','D']){
          final data=panel(letter).getSemanticsData();
          expect(data.label,letter);
          expect(data.hasAction(ui.SemanticsAction.tap),isTrue);
          expect(data.hasFlag(ui.SemanticsFlag.isButton),isTrue);
          expect(data.hasFlag(ui.SemanticsFlag.isSelected),letter==selected,
            reason:'The semantic selection must match the visible Lab selection');
        }
      }
      selection('A');
      tester.binding.pipelineOwner.semanticsOwner!.performAction(panel('B').id,ui.SemanticsAction.tap);
      await tester.pumpAndSettle();
      selection('B');
      expect(find.widgetWithText(TextButton,'Use B'),findsOneWidget);
      expect(requests,[1,1,1,1],reason:'Activating a ready panel must not request another proof');
      gate.complete(null);await tester.pumpAndSettle();
      selection('B');
      final retry=find.byTooltip('Retry preview');
      expect(retry,findsOneWidget);
      final retryNode=tester.getSemantics(retry);
      expect(retryNode.id,isNot(panel('A').id),reason:'Retry is separately reachable');
      expect(retryNode.getSemanticsData().hasAction(ui.SemanticsAction.tap),isTrue);
      tester.binding.pipelineOwner.semanticsOwner!.performAction(retryNode.id,ui.SemanticsAction.tap);
      await tester.pumpAndSettle();
      selection('A');
      expect(requests,[2,1,1,1]);
      expect(retry,findsNothing);
      expect(tester.widget<TextButton>(find.widgetWithText(TextButton,'Use A')).onPressed,isNotNull);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }finally{handle.dispose();}
  });
}
