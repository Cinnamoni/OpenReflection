// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final profile in ['Skipper Refined','Skipper Ideal','Anime Optimized','Photos']){
    testWidgets('$profile keeps its colour table when selecting manual dithering',(tester)async{
      tester.view.physicalSize=const Size(390,844);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final colors=List<String>.filled(43,'')..[0]='Off'..[40]='Skipper'..[41]='Ideal'..[42]='Skipper Refined';
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Skipper Balanced','Skipper Ideal','Skipper Refined','Anime Optimized','Photos'],
            'defaultColor':40,'Color':colors,'Dither':['Profile default','Skipper Balanced','Floyd–Steinberg','Atkinson'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'defaultProfile':profile};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'optionPreview':case 'snapshot':return png;
          case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
          case 'saveProject':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Fill'));
      expect(last['Dither'],1);
      expect(last['Color'],profile=='Skipper Ideal'?41:42);
      final baseline=Map.of(last);
      await tap(find.text('Dither'));
      await tap(find.byTooltip('Dither options'));
      await tap(find.byKey(const ValueKey('option-choice-Dither')));
      final method=find.text('Atkinson');
      if(method.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(method,150,scrollable:find.byType(Scrollable).last);
      }
      await tap(method);
      expect(last['Dither'],3);
      expect(last['Color'],baseline['Color']);
      expect(last['Profile'],baseline['Profile']);
      expect(last['Strength'],baseline['Strength']);
      await tap(find.byKey(const ValueKey('option-done')));
      await tap(find.byTooltip('Undo'));
      expect(last['Dither'],1);
      expect(last['Color'],baseline['Color']);
      await tap(find.byTooltip('Redo'));
      expect(last['Dither'],3);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
