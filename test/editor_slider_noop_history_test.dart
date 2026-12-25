// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final modal in [false,true])
  for(final unchanged in [false,true])
  testWidgets('Slider history records only a settled change (options=$modal, unchanged=$unchanged)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map last={};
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
        case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
        case 'smartImage':return [];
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
    expect(last['Brightness'],1);
    await tap(find.byTooltip('Undo'));
    final before=Map.of(last);
    expect(before['Brightness'],0);
    expect(find.byTooltip('Redo'),findsOneWidget);
    if(modal){
      await tap(find.text('Looks'));
      await tap(find.byTooltip('Looks options'));
    }
    final slider=find.byKey(ValueKey(modal?'option-slider-Brightness':'value-Brightness'));
    if(slider.hitTestable().evaluate().isEmpty){
      final panel=find.byKey(const ValueKey('option-panel-Looks'));
      await tester.scrollUntilVisible(slider,120,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
    }
    expect(tester.widget<Slider>(slider).value,0);
    final finger=await tester.startGesture(tester.getCenter(slider));
    await finger.moveBy(const Offset(40,0));await tester.pump(const Duration(milliseconds:16));
    await finger.moveBy(const Offset(20,0));await tester.pump(const Duration(milliseconds:16));
    expect(tester.widget<Slider>(slider).value,greaterThan(0));
    if(unchanged){
      await finger.moveBy(const Offset(-60,0));await tester.pump(const Duration(milliseconds:16));
      expect(tester.widget<Slider>(slider).value,0);
    }
    await finger.up();await tester.pumpAndSettle();
    if(modal)await tap(find.byKey(const ValueKey('option-done')));
    if(unchanged){
      expect(last,before);
      expect(find.byTooltip('Redo'),findsOneWidget,reason:'Returning a slider to its original value must not delete redo');
      await tap(find.byTooltip('Redo'));expect(last['Brightness'],1);
      await tap(find.byTooltip('Undo'));expect(last,before);
      await tap(find.byTooltip('Undo'));expect(last['fill'],0);
    }else{
      expect(last['Brightness'],greaterThan(0));
      expect(find.byTooltip('Redo'),findsNothing);
      await tap(find.byTooltip('Undo'));expect(last,before);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
