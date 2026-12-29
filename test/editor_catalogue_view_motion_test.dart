// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,large) in [
    ('Full',false,false,false),('Full',false,true,true),
    ('Full',true,false,true),('Off',false,false,false),
    ('Minimal',false,false,false),('Adaptive',false,false,false),
    ('Adaptive',false,true,false),(null,false,true,false),
  ])testWidgets('Catalogue thumbnail layout changes only move the new results ($mode, reduced=$reduced, power=$power, large=$large)',(tester)async{
    tester.view.physicalSize=large?const Size(360,740):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final png=onePixelPng();
    final requests=<int,int>{};
    final dithers=['Profile default','Adaptive',for(var i=0;i<16;i++)'Fixture dither $i'];
    Map last={};int renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime'],
          'Color':['Off','Skipper'],'defaultColor':1,'Dither':dithers,
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'proEdit':true,'hardware':'skipper','presets':'{}','appearance':large?'Light':'Dark',
          if(mode!=null)'animationMode':mode,if(power)'renderBudget':'Power saving',if(power)'constrained':true,if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33};
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
        case 'optionPreview':
          final id=call.arguments['Dither'] as int;
          requests[id]=(requests[id]??0)+1;return png;
        case 'smartImage':return [];
        case 'optionShelf':case 'saveProject':return true;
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
    await tap(find.text('Looks'));await tap(find.byTooltip('Looks options'));
    await tap(find.byKey(const ValueKey('option-tab-Dither')));
    await tap(find.byKey(const ValueKey('option-choice-Dither')));
    final list=find.byKey(const ValueKey('option-list')),grid=find.byKey(const ValueKey('option-grid'));
    final motion=find.byKey(const ValueKey('catalogue-view-arrival'));
    final field=find.byKey(const ValueKey('option-search'));
    double offset()=>tester.widget<Transform>(motion).transform.storage[13];
    Finder within(Finder layout,String name)=>find.descendant(of:layout,matching:find.text(name));
    Future<void> change(String label)async{
      await tap(find.byTooltip('Thumbnail size'));
      await tester.tap(find.text(label).last);await tester.pump();
    }
    // Static view preference can be restored from a prior route. Normalize
    // via the actual menu; there must be no new animation on reopen.
    await change('List view');await tester.pumpAndSettle();
    expect(list,findsOneWidget);expect(offset(),0);
    final header=tester.getRect(field),before=Map.of(last),initialRenders=renders;
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    final initialRequests=Map.of(requests);
    await change('Large thumbnails');
    expect(grid,findsOneWidget);expect(list,findsNothing);
    expect(offset(),animate?10:0);
    expect(tester.getRect(field),header);
    expect(within(grid,'Official-like'),findsOneWidget);
    final first=tester.getRect(grid);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_CATALOGUE_CAPTURE'];
      if(dir==null||mode!='Full'||reduced)return;
      await tester.runAsync(()async{
        final images=find.descendant(of:grid,matching:find.byType(Image)).evaluate().toList();
        await Future.wait([for(final e in images)precacheImage((e.widget as Image).image,e)]);
      });
      await tester.pump();
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    await capture('start');
    await tester.pump(const Duration(milliseconds:40));
    if(animate){expect(offset(),greaterThan(0));expect(offset(),lessThan(10));}
    else{expect(offset(),0);}
    expect(tester.getRect(grid).size,first.size);
    expect(tester.getRect(field),header);
    await tester.pumpAndSettle();expect(offset(),0);await capture('settled');
    // A grid density change also uses exactly one grid, and a touch owns
    // the new layout immediately rather than waiting for the motion.
    await change('Compact thumbnails');
    expect(grid,findsOneWidget);expect(list,findsNothing);
    expect(offset(),animate?10:0);
    final gesture=await tester.startGesture(tester.getCenter(grid));
    await tester.pump();expect(offset(),0);await gesture.cancel();await tester.pumpAndSettle();
    await change('List view');await tester.pumpAndSettle();
    expect(offset(),0);expect(list,findsOneWidget);expect(grid,findsNothing);
    expect(tester.getRect(field),header);
    // Changing to a view already selected is not replayed, neither is search.
    await change('List view');expect(offset(),0);await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of:field,matching:find.byType(TextField)),'Adaptive');
    await tester.pumpAndSettle();expect(offset(),0);
    expect(within(list,'Regional Diffusion'),findsOneWidget);
    expect(renders,initialRenders);expect(last,before);
    for(final entry in initialRequests.entries){expect(requests[entry.key],entry.value,
      reason:'Already cached thumbnails should never be re-requested just to change view');}
    await tester.tap(within(list,'Regional Diffusion'));await tester.pumpAndSettle();
    expect(last['Dither'],1);expect(renders,initialRenders+1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
