// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});

  testWidgets('Catalogue restores position and row ordering after apply and dismiss in both layouts',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final dithers=['Profile default','Adaptive',for(int i=0;i<22;i++)'Fixture dither $i'];
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime'],
          'Color':['Off','Skipper',for(int i=0;i<16;i++)'Fixture colour $i'],
          'defaultColor':1,'Dither':dithers,'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'proEdit':true,'hardware':'skipper','presets':'{}'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33};
        case 'draft':return {'texture':22};
        case 'snapshot':case 'optionPreview':return png;
        case 'smartImage':return [];
        case 'optionShelf':return true;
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
    final list=find.byKey(const ValueKey('option-list'));
    final grid=find.byKey(const ValueKey('option-grid'));
    Finder row(Finder layout,String name)=>find.descendant(of:layout,matching:find.text(name));
    Finder scrollable(Finder layout)=>find.descendant(of:layout,matching:find.byType(Scrollable));
    ScrollPosition position(Finder layout)=>tester.state<ScrollableState>(scrollable(layout)).position;
    Future<void> openDither()=>tap(find.byKey(const ValueKey('option-choice-Dither')));
    Future<void> close()async{
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    }
    Future<void> applyAndReopen(Finder layout,String name)async{
      final item=row(layout,name);
      await tester.scrollUntilVisible(item,250,scrollable:scrollable(layout));
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      final offset=position(layout).pixels;
      expect(offset,greaterThan(300));
      expect(item.hitTestable(),findsOneWidget);
      await tester.tap(item);await tester.pumpAndSettle();
      expect(last['Dither'],dithers.indexOf(name));
      await openDither();
      expect(position(layout).pixels,closeTo(offset,1));
      expect(item.hitTestable(),findsOneWidget,reason:'The newly selected row must stay in the previous viewport');
      final next=(offset+180).clamp(0.0,position(layout).maxScrollExtent).toDouble();
      position(layout).jumpTo(next);await tester.pumpAndSettle();
      final dismissed=position(layout).pixels;
      await close();await openDither();
      expect(position(layout).pixels,closeTo(dismissed,1));
    }

    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Looks'));
    await tap(find.byTooltip('Looks options'));
    await tap(find.byKey(const ValueKey('option-tab-Dither')));
    await openDither();
    expect(position(list).pixels,0);
    await applyAndReopen(list,'Fixture dither 12');

    // The colour catalogue has its own offset, and visiting it does not
    // reset the dither catalogue.
    final ditherOffset=position(list).pixels;
    await close();
    await tap(find.byKey(const ValueKey('option-tab-Color')));
    await tap(find.byKey(const ValueKey('option-choice-Color')));
    expect(position(list).pixels,0);
    position(list).jumpTo(350);await tester.pumpAndSettle();
    await close();
    await tap(find.byKey(const ValueKey('option-tab-Dither')));
    await openDither();
    expect(position(list).pixels,closeTo(ditherOffset,1));

    await tap(find.byTooltip('Thumbnail size'));
    await tap(find.text('Compact thumbnails'));
    expect(position(grid).pixels,0,reason:'Changing layout intentionally starts a fresh view');
    await applyAndReopen(grid,'Fixture dither 20');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
