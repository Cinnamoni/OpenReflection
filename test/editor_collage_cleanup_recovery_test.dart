// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final desktop in [false,true])for(final failOnKeep in [1,2])
  testWidgets('Collage remains usable after source cleanup fails ($desktop,$failOnKeep)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),nativeIds=<int>{},keeps=<List<int>>[],crops=<Map>[];
    int picks=0,designs=0,renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'photos':
          final ids=++picks==1?[1,2,3]:[4];
          nativeIds.addAll(ids);
          return [for(final id in ids){'id':id,'w':1200,'h':1600,'png':png}];
        case 'collageKeep':
          final ids=List<int>.from(call.arguments as List);
          keeps.add(ids);
          if(keeps.length==failOnKeep)throw PlatformException(code:'io',message:'Cleanup failed');
          nativeIds.retainAll(ids.toSet());return true;
        case 'collageCrop':
          final args=Map.of(call.arguments as Map);
          expect(nativeIds,contains(args['id']));
          crops.add(args);return png;
        case 'design':
          expect((call.arguments as Uint8List),isNotEmpty);designs++;return true;
        case 'source':return [77,1200,1600,1];
        case 'draft':return {'texture':22};
        case 'render':renders++;return {'texture':33,'thumb':png};
        case 'saveProject':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.runAsync(()async{app.main();});await tester.pump();
    Future<void> waitFor(bool Function() condition)async{
      for(int i=0;i<150&&!condition();i++){
        await tester.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:15));});
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(condition(),isTrue);await tester.pumpAndSettle();
    }
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
    }
    final home=find.byKey(const ValueKey('home-create-collage'));
    await waitFor(()=>home.hitTestable().evaluate().isNotEmpty);await tap(home);
    final choose=find.text('Choose 2–12 photos');
    final replacingDraft=choose.evaluate().isEmpty;
    if(!replacingDraft){await tester.tap(choose);}
    else{await tap(find.byType(PopupMenuButton<String>));await tester.tap(find.text('Replace all photos'));}
    await tester.pump();await waitFor(()=>keeps.isNotEmpty&&find.text('Open in editor').evaluate().isNotEmpty);
    final open=find.ancestor(of:find.text('Open in editor'),matching:find.byWidgetPredicate((w)=>w is FilledButton));
    expect(tester.widget<FilledButton>(open).onPressed,isNotNull,reason:'Failed optional pruning must not leave the accepted draft busy');
    expect(tester.takeException(),isNull);
    await tap(find.text('Grid'));await tap(find.text('Photo'));
    final board=find.byKey(const Key('collage-board')),rect=tester.getRect(board);
    Offset position(int i){
      final center=app.collagePlan(3,0,42,20,0)[i].photo.center;
      return rect.topLeft+Offset(center.dx/1200*rect.width,center.dy/1600*rect.height);
    }
    await tester.tapAt(position(0));await tester.pumpAndSettle();
    final slider=find.byType(Slider);
    await tester.tapAt(tester.getCenter(slider));await tester.pumpAndSettle();
    final zoom=tester.widget<Slider>(slider).value;expect(zoom,greaterThan(1));
    await tester.tapAt(position(1));await tester.pumpAndSettle();
    expect(find.text('2 / 3'),findsOneWidget);
    await tap(find.byTooltip('Remove photo'));await waitFor(()=>keeps.length==2);
    // The process-wide draft survives widget teardown. Replace all is
    // undoable too, so its previous fourth source remains in the history.
    expect(keeps.last,[1,3,if(replacingDraft)4,2]);expect(tester.takeException(),isNull);
    await tap(find.byTooltip('Tools'));await tap(find.text('Undo'));
    expect(find.text('2 / 3'),findsOneWidget);
    await tap(find.byTooltip('Tools'));await tap(find.text('Redo'));
    expect(tester.widget<FilledButton>(open).onPressed,isNotNull);
    await tap(find.byType(PopupMenuButton<String>));await tester.tap(find.text('Add photos'));await tester.pump();
    await waitFor(()=>keeps.length==3);
    expect(keeps.last,[1,3,4,2]);expect(nativeIds,{1,3,4,2});
    await tester.tapAt(position(0));await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value,zoom,reason:'Cleanup does not change the retained crop');
    if(failOnKeep==1){
      await tap(find.byTooltip('Tools'));await tap(find.text('Text and borders'));
      final dialog=find.byKey(const ValueKey('windows-collage-creative-dialog'));
      final title=find.byKey(const ValueKey('windows-collage-creative-title'));
      final preview=find.byKey(const ValueKey('windows-collage-creative-preview'));
      final controls=find.byKey(const ValueKey('windows-collage-creative-controls'));
      final apply=find.byKey(const ValueKey('windows-collage-creative-apply'));
      final cancel=find.byKey(const ValueKey('windows-collage-creative-cancel'));
      expect(dialog,desktop?findsOneWidget:findsNothing);
      final creativeSlider=find.byKey(const ValueKey('windows-collage-creative-slider-Text size'));
      final creativeLabel=find.byKey(const ValueKey('windows-collage-creative-label-Text size'));
      final creativeValue=find.byKey(const ValueKey('windows-collage-creative-value-Text size'));
      Future<double> checkCreativeValue(TextDirection direction)async{
        await tester.ensureVisible(creativeSlider);await tester.pumpAndSettle();
        expect(creativeSlider.hitTestable(),findsOneWidget);
        final value=tester.widget<Slider>(creativeSlider).value;
        expect(tester.widget<Text>(creativeValue).data,'${value.round()+24}');
        final labelRect=tester.getRect(creativeLabel),numberRect=tester.getRect(creativeValue);
        expect(direction==TextDirection.rtl?labelRect.left-numberRect.right:numberRect.left-labelRect.right,
          greaterThanOrEqualTo(8));
        expect(tester.takeException(),isNull);
        return value;
      }
      double? chosenTextSize;
      if(desktop){
        expect(title,findsOneWidget);
        expect(tester.getRect(preview).right,lessThan(tester.getRect(controls).left));
        expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
      }
      await tester.enterText(find.byType(TextFormField).first,'Winter light');
      await tester.pumpAndSettle();
      final beforeRenders=renders,beforeCrops=crops.length;
      if(desktop){
        final initial=await checkCreativeValue(TextDirection.ltr);
        final rect=tester.getRect(creativeSlider);
        await tester.tapAt(Offset(rect.left+rect.width*(initial>25 ? .25 : .75),rect.center.dy));
        await tester.pumpAndSettle();
        chosenTextSize=await checkCreativeValue(TextDirection.ltr);
        expect(chosenTextSize,isNot(initial));
        tester.platformDispatcher.textScaleFactorTestValue=2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize=const Size(640,320);await tester.pumpAndSettle();
        expect(tester.getRect(preview).bottom,lessThanOrEqualTo(tester.getRect(controls).top));
        expect(await checkCreativeValue(TextDirection.ltr),chosenTextSize);
        await tester.ensureVisible(apply);await tester.pumpAndSettle();
        expect(apply.hitTestable(),findsOneWidget);expect(tester.takeException(),isNull);
      }
      await tap(desktop?apply:find.text('Apply'));
      if(desktop){
        tester.platformDispatcher.textScaleFactorTestValue=1;
        tester.view.physicalSize=const Size(980,680);await tester.pumpAndSettle();
        app.selectAppLanguage('ar');addTearDown(()=>app.selectAppLanguage('en'));await tester.pumpAndSettle();
      }
      await tap(find.byTooltip(app.tr('Tools')));await tap(find.text(app.tr('Text and borders')));
      expect(find.text('Winter light'),findsOneWidget);
      if(desktop){
        expect(Directionality.of(tester.element(dialog)),TextDirection.rtl);
        await tester.enterText(find.byType(TextFormField).first,'Cancelled edit');await tester.pumpAndSettle();
        expect(await checkCreativeValue(TextDirection.rtl),chosenTextSize);
        final rect=tester.getRect(creativeSlider);
        await tester.tapAt(Offset(rect.left+rect.width*(chosenTextSize!>25 ? .75 : .25),rect.center.dy));
        await tester.pumpAndSettle();
        final cancelledSize=await checkCreativeValue(TextDirection.rtl);
        expect(cancelledSize,isNot(chosenTextSize));
        tester.platformDispatcher.textScaleFactorTestValue=2;
        tester.view.physicalSize=const Size(640,320);await tester.pumpAndSettle();
        expect(await checkCreativeValue(TextDirection.rtl),cancelledSize);
        await tester.ensureVisible(cancel);await tester.pumpAndSettle();
        expect(cancel.hitTestable(),findsOneWidget);expect(tester.takeException(),isNull);
      }
      await tap(desktop?cancel:find.text('Cancel'));
      if(desktop){
        tester.platformDispatcher.textScaleFactorTestValue=1;
        tester.view.physicalSize=const Size(980,680);app.selectAppLanguage('en');await tester.pumpAndSettle();
        await tap(find.byTooltip('Tools'));await tap(find.text('Text and borders'));
        expect(find.text('Winter light'),findsOneWidget);
        expect(find.text('Cancelled edit'),findsNothing);
        expect(await checkCreativeValue(TextDirection.ltr),chosenTextSize);
        await tap(cancel);
        expect(renders,beforeRenders);expect(crops.length,beforeCrops);
      }
    }
    await tester.tap(find.text('Open in editor'));await tester.pump();
    await waitFor(()=>designs==1&&renders>0&&find.text('Done').evaluate().isNotEmpty);
    expect(crops.map((c)=>c['id']),[1,3,4]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
