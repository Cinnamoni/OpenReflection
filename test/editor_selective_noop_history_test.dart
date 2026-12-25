// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final existing in [false,true])
  testWidgets('Unchanged Selective Apply preserves redo history (existing mask=$existing)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map last={};int renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();await tester.tap(f.last);await tester.pumpAndSettle();
    }
    Future<void> openSelective()async{
      await tap(find.text('Adjust'));
      await tap(find.byTooltip('Adjust options'));
      final item=find.text('Selective');
      if(item.hitTestable().evaluate().isEmpty){await tester.scrollUntilVisible(item,150,scrollable:find.byType(Scrollable).last);}
      await tap(item);
      expect(find.widgetWithText(AppBar,'Selective'),findsOneWidget);
    }
    final apply=find.widgetWithText(TextButton,'Apply');
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    if(existing){
      await openSelective();
      await tester.drag(find.byType(Image).last,const Offset(45,35));await tester.pumpAndSettle();
      await tap(apply);expect(last['@count'],greaterThan(0));
    }
    await tap(find.text('Adjust'));
    await tap(find.byTooltip('Brightness +1'));
    expect(last['Brightness'],1);
    await tap(find.byTooltip('Undo'));
    expect(last['Brightness'],0);
    final before=Map.of(last),count=renders;
    expect(find.byTooltip('Redo').hitTestable(),findsOneWidget);
    await openSelective();
    if(existing){
      // The user's changes were reverted before Apply; this is not a new
      // history entry, and the existing brush geometry must stay untouched.
      final slider=find.byType(Slider).last;
      final original=tester.widget<Slider>(slider).value;
      tester.widget<Slider>(slider).onChanged!(30);await tester.pumpAndSettle();
      tester.widget<Slider>(slider).onChanged!(original);await tester.pumpAndSettle();
    }
    await tap(apply);
    expect(find.widgetWithText(AppBar,'Selective'),findsNothing);
    expect(find.byTooltip('Redo').hitTestable(),findsOneWidget,reason:'Apply without a changed mask must not destroy the undone edit');
    expect(last,before);expect(renders,count);
    await tap(find.byTooltip('Redo'));
    expect(last['Brightness'],1);
    for(final entry in before.entries){if((entry.key as String).startsWith('@'))expect(last[entry.key],entry.value);}
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
