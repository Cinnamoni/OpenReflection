// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (mode,reduced,power,large,desktop) in [
    ('Full',false,false,false,false),('Full',false,true,true,false),
    ('Full',true,false,true,false),('Off',false,false,false,false),
    ('Minimal',false,false,false,false),('Adaptive',false,false,false,false),
    ('Adaptive',false,true,false,false),(null,false,true,false,false),
    ('Full',false,false,true,true),
  ])testWidgets('Library comparison selection follows the artwork without a layout shift ($mode,$reduced,$power,$large,$desktop)',(tester)async{
    if(desktop){
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    }
    f.size(tester,const Size(390,844));
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ids=['a','b','c','d'],proofs=<String>[],edits=<String>[],reviews=<String>[];
    int writes=0;
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
          if(mode!=null)'animationMode':mode,if(power)'renderBudget':'Power saving',if(power)'constrained':true,
          if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':return [for(int i=0;i<4;i++)[ids[i],1700000000000-i*10000,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{for(final id in ids)id:{'name':'Study $id'}},'photos':[],'trash':[]});
        case 'list':return [];
        case 'libraryEdit':final id=call.arguments as String;edits.add(id);
          return jsonEncode({...app.editorDefaults(1),'Brightness':ids.indexOf(id)*5});
        case 'libraryProof':proofs.add(call.arguments['id'] as String);return f.png;
        case 'libraryReview':reviews.add(call.arguments['id'] as String);return f.png;
        case 'libraryPin':case 'libraryTrash':case 'saveProject':writes++;return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(desktop?'Manage library (Ctrl+L)':'Manage library'));await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('record-project/a')));await tester.pumpAndSettle();
    for(final id in ids.skip(1)){
      await tester.tap(find.byKey(ValueKey('record-project/$id')));await tester.pumpAndSettle();
    }
    await tester.tap(find.widgetWithText(FilledButton,'Actions'));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile,'Compare'));await tester.pumpAndSettle();
    if(large){
      tester.view.physicalSize=desktop?const Size(980,560):const Size(640,320);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
    }
    final row=find.byKey(const ValueKey('library-difference-Brightness'));
    final action=app.tr('Send');
    final grid=find.ancestor(of:find.byType(InteractiveViewer).first,matching:find.byType(GridView));
    Finder cell(int i)=>find.byKey(ValueKey('library-difference-Brightness-$i'));
    BoxDecoration paint(int i)=>tester.widget<DecoratedBox>(
      find.descendant(of:cell(i),matching:find.byType(DecoratedBox)).first).decoration as BoxDecoration;
    final active=paint(0).color!,inactive=paint(1).color!;
    final borderActive=(paint(0).border! as Border).top.color,borderInactive=(paint(1).border! as Border).top.color;
    final rects=[for(int i=0;i<4;i++)tester.getRect(cell(i))],art=tester.getRect(grid);
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    void stable(){
      expect(tester.getRect(grid),art);
      for(int i=0;i<4;i++)expect(tester.getRect(cell(i)),rects[i]);
      expect(proofs,ids);expect(edits,ids);expect(reviews,isEmpty);expect(writes,0);
    }
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_COMPARE_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||desktop)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    expect(row,findsOneWidget);
    await capture('before');
    await tester.tap(find.widgetWithText(ChoiceChip,'D'));await tester.pump();
    await capture('start');
    expect(tester.widget<Semantics>(cell(0)).properties.selected,isFalse);
    expect(tester.widget<Semantics>(cell(3)).properties.selected,isTrue);
    expect(find.widgetWithText(FilledButton,'$action D').hitTestable(),findsOneWidget);
    expect(paint(0).color,animate?active:inactive);
    expect(paint(3).color,animate?inactive:active);
    await tester.pump(const Duration(milliseconds:50));
    final midA=paint(0).color!,midD=paint(3).color!,midBorder=(paint(3).border! as Border).top.color;
    await capture('middle');
    print('COMPARE SELECTION $mode reduced=$reduced power=$power $inactive -> $midD -> $active');
    if(animate){
      expect(midA,isNot(active));expect(midA,isNot(inactive));
      expect(midD,isNot(active));expect(midD,isNot(inactive));
      expect(midBorder,isNot(borderActive));expect(midBorder,isNot(borderInactive));
    }else{expect(midA,inactive);expect(midD,active);expect(midBorder,borderActive);}
    stable();
    // Redirect in flight: the previous highlight should continue from its
    // current paint, while selection and actions switch immediately.
    await tester.tap(find.widgetWithText(ChoiceChip,'C'));await tester.pump();
    expect(paint(3).color,animate?midD:inactive);
    expect(tester.widget<Semantics>(cell(2)).properties.selected,isTrue);
    expect(find.widgetWithText(FilledButton,'$action C').hitTestable(),findsOneWidget);
    await tester.pumpAndSettle();
    expect(paint(2).color,active);expect(paint(3).color,inactive);expect(paint(0).color,inactive);
    stable();await capture('settled');
    if(mode=='Full'&&!reduced&&!power&&!desktop){
      // A live system reduced-motion change must settle the running paint.
      await tester.tap(find.widgetWithText(ChoiceChip,'B'));await tester.pump();
      await tester.pump(const Duration(milliseconds:24));
      expect(paint(1).color,isNot(active));
      tester.platformDispatcher.accessibilityFeaturesTestValue=const FakeAccessibilityFeatures(disableAnimations:true);
      await tester.pump();
      expect(paint(1).color,active);expect(paint(2).color,inactive);
      await tester.tap(find.widgetWithText(ChoiceChip,'C'));await tester.pump();
      expect(paint(2).color,active);
      await tester.pumpAndSettle();stable();
    }
    await tester.tap(find.widgetWithText(FilledButton,'$action C'));await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);expect(reviews,['c']);expect(writes,0);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    if(desktop)debugDefaultTargetPlatformOverride=null;
  });
}
