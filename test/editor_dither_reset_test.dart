// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Skipper Ideal softening reaches render, reset and Undo',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final colors=List<String>.filled(43,'')..[0]='Off'..[40]='Skipper'..[41]='Ideal'..[42]='Skipper Refined';
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Skipper Balanced','Skipper Ideal'],
          'defaultColor':40,'Color':colors,'Dither':['Profile default','Skipper Balanced','Official','Skipper Balanced Serpentine'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'defaultProfile':'Skipper Ideal'};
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
    expect(last['Color'],41);
    expect(last['Ideal softening'],0);
    await tap(find.text('Dither'));
    await tap(find.byTooltip('Dither options'));
    final serpentine=find.byKey(const ValueKey('option-control-Serpentine only'));
    expect(tester.widget<SwitchListTile>(serpentine).value,isFalse);
    final original=Map.of(last);
    await tap(serpentine);
    expect(last['Dither'],3);
    expect(last['Color'],original['Color']);
    expect(last['Profile'],original['Profile']);
    expect(last['Strength'],original['Strength']);
    expect(tester.widget<SwitchListTile>(serpentine).value,isTrue);
    expect(find.byKey(const ValueKey('option-slider-Ideal softening')),findsNothing);
    await tap(serpentine);
    expect(last['Dither'],1);
    expect(tester.widget<SwitchListTile>(serpentine).value,isFalse);
    final slider=find.byKey(const ValueKey('option-slider-Ideal softening'));
    if(slider.hitTestable().evaluate().isEmpty){
      final panel=find.byKey(const ValueKey('option-panel-Dither'));
      await tester.scrollUntilVisible(slider,120,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
    }
    await tester.ensureVisible(slider);await tester.pumpAndSettle();
    await tester.tap(slider);await tester.pumpAndSettle();
    final amount=last['Ideal softening'] as int;
    expect(amount,greaterThan(0));
    await tap(find.byTooltip('Ideal softening · Reset'));
    expect(last['Ideal softening'],0);
    await tap(find.byKey(const ValueKey('option-done')));
    await tap(find.byTooltip('Undo'));
    expect(last['Ideal softening'],amount);
  });

  for(final method in ['Silk Diffusion','Gradient Diffusion']){
    testWidgets('Reset dithering clears Softness from $method without changing other sections',(tester)async{
      tester.view.physicalSize=const Size(360,740);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
            'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Silk','Adaptive Gradients'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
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
      await tap(find.text('Adjust'));
      await tap(find.byTooltip('Brightness +1'));
      final baseline=Map.of(last);
      await tap(find.text('Dither'));
      await tap(find.byTooltip('Dither options'));
      await tap(find.byKey(const ValueKey('option-choice-Dither')));
      final select=find.text(method);
      if(select.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(select,150,scrollable:find.byType(Scrollable).last);
      }
      await tap(select);
      expect(last['Dither'],method=='Silk Diffusion'?1:2);
      final slider=find.byKey(const ValueKey('option-slider-Softness'));
      if(slider.hitTestable().evaluate().isEmpty){
        final panel=find.byKey(const ValueKey('option-panel-Dither'));
        await tester.scrollUntilVisible(slider,120,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
      }
      await tester.ensureVisible(slider);await tester.pumpAndSettle();
      expect(slider.hitTestable(),findsOneWidget);
      await tester.drag(slider,const Offset(60,0));await tester.pumpAndSettle();
      expect(last['Softness'],greaterThan(baseline['Softness']));
      final edited=Map.of(last);
      await tap(find.byKey(const ValueKey('option-done')));
      await tester.drag(find.byKey(const ValueKey('drawerHandle')),const Offset(0,-140));
      await tester.pumpAndSettle();
      final reset=find.widgetWithText(ActionChip,'Reset section');
      await tap(reset);
      expect(last['Dither'],baseline['Dither']);
      expect(last['Softness'],baseline['Softness'],reason:'Reset section must reset every method-specific softness setting');
      expect(last['fill'],1);
      expect(last['Brightness'],1);
      await tap(find.byTooltip('Undo'));
      expect(last,edited);
      await tap(find.byTooltip('Redo'));
      expect(last,baseline);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
