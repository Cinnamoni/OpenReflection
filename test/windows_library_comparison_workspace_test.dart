// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  Finder by(String key)=>find.byKey(ValueKey(key));
  for(final (language,scale,density,ratio) in [
    ('en',1.0,'Comfortable',1.25),('ar',2.0,'Compact',2.0),
  ])testWidgets('Windows saved comparison reserves artwork and report across resize ($language,$scale,$density)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    f.size(tester,const Size(1280,980));
    tester.view.devicePixelRatio=ratio;
    tester.view.physicalSize=const Size(1280,980)*ratio;
    final ids=['a','b','c','d'];
    final proofs=<String>[],edits=<String>[],reviews=<String>[],calls=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':language};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Light','animationMode':'Off'};
        case 'desktopVisual':return jsonEncode({'style':'Shared','density':density});
        case 'projects':return [for(int i=0;i<4;i++)[ids[i],1700000000000-i*10000,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{for(int i=0;i<4;i++)ids[i]:{
          'name':'Study ${ids[i]}','album':i.isEven?'Warm landscape':'Cool illustration'}},'photos':[],'trash':[]});
        case 'list':return [];
        case 'libraryEdit':final id=call.arguments as String;edits.add(id);
          return jsonEncode({...app.editorDefaults(1),'Brightness':ids.indexOf(id)*5});
        case 'libraryProof':proofs.add(call.arguments['id'] as String);return f.png;
        case 'libraryReview':reviews.add(call.arguments['id'] as String);return f.png;
        case 'libraryBrowse':return true;
        case 'libraryPin':case 'libraryTrash':case 'saveProject':return true;
      }
      return null;
    });
    try{
      app.main();await tester.pumpAndSettle();
      await tester.tap(by('windows-home-library'));await tester.pumpAndSettle();
      await tester.longPress(by('record-project/a'));await tester.pumpAndSettle();
      for(final id in ids.skip(1)){
        await tester.tap(by('record-project/$id'));await tester.pumpAndSettle();
      }
      await tester.tap(find.widgetWithText(FilledButton,app.tr('Actions')));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile,app.tr('Compare')));await tester.pumpAndSettle();
      tester.platformDispatcher.textScaleFactorTestValue=scale;await tester.pumpAndSettle();
      final rail=by('windows-library-comparison-rail'),report=by('windows-library-comparison-differences');
      final viewers=find.byType(InteractiveViewer);
      final grid=find.ancestor(of:viewers.first,matching:find.byType(GridView));
      final reset=find.byTooltip(app.tr('Reset zoom'));
      final send=find.widgetWithText(FilledButton,'${app.tr('Send')} D');
      final selected=find.widgetWithText(ChoiceChip,'D');
      final baseline=List<String>.of(calls);
      void neutral(){
        expect(calls,baseline,reason:'Resize/selection/keyboard are presentation-only');
        expect(proofs,ids);expect(edits,ids);expect(reviews,isEmpty);
        expect(viewers,findsNWidgets(4));
        expect(tester.takeException(),isNull);
      }
      expect(rail,findsOneWidget);
      expect(Theme.of(tester.element(rail)).visualDensity.vertical,density=='Compact'?-1:0);
      expect(Directionality.of(tester.element(rail)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
      void wide(){
        expect(rail,findsOneWidget);
        expect(tester.getSize(rail).width,scale==2?480:300);
        expect(tester.getSize(grid).width+16,greaterThanOrEqualTo(640));
        final old=tester.getRect(grid),right=tester.getRect(rail);
        expect(old.overlaps(right),isFalse);
        if(language=='ar')expect(right.right,lessThanOrEqualTo(old.left));
        else expect(right.left,greaterThanOrEqualTo(old.right));
        for(final letter in ['A','B','C','D']){
          final chip=find.widgetWithText(ChoiceChip,letter);
          expect(chip.hitTestable(),findsOneWidget);
        }
        final toolbar=find.ancestor(of:reset,matching:find.byType(AppBar));
        expect(toolbar,findsOneWidget);
        expect(tester.widget<AppBar>(toolbar).toolbarHeight,scale==2?56:48);
      }
      wide();
      final cellA=by('library-difference-Brightness-0'),cellB=by('library-difference-Brightness-1');
      await tester.ensureVisible(cellA);await tester.pumpAndSettle();
      final a=tester.getRect(cellA),b=tester.getRect(cellB);
      expect(a.top,b.top);
      expect(language=='ar'?a.left-b.right:b.left-a.right,closeTo(8,.01));
      final decoration=tester.widget<DecoratedBox>(find.descendant(of:cellA,
        matching:find.byType(DecoratedBox)).first).decoration as BoxDecoration;
      expect(decoration.borderRadius,BorderRadius.circular(6));
      final original= tester.getRect(grid);
      await tester.tap(selected);await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(selected).selected,isTrue);
      expect(send.hitTestable(),findsOneWidget);
      expect(tester.getRect(grid),original);
      final controller=tester.widget<InteractiveViewer>(viewers.first).transformationController!;
      controller.value=Matrix4.identity()..scale(2.0);
      await tester.pump();
      expect(controller.value.isIdentity(),isFalse);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(controller.value.isIdentity(),isTrue);
      expect(reset.hitTestable(),findsOneWidget);neutral();

      tester.view.physicalSize=(scale==2?const Size(1000,800):const Size(900,780))*ratio;
      await tester.pumpAndSettle();
      expect(rail,findsNothing);
      expect(tester.getRect(report).top,greaterThanOrEqualTo(tester.getRect(grid).bottom-.01));
      expect(tester.widget<ChoiceChip>(selected).selected,isTrue);
      expect(send.hitTestable(),findsOneWidget);neutral();

      tester.view.physicalSize=const Size(1280,980)*ratio;await tester.pumpAndSettle();
      wide();expect(tester.widget<ChoiceChip>(selected).selected,isTrue);neutral();
      await tester.tap(send);await tester.pumpAndSettle();
      expect(find.byType(app.Review),findsOneWidget);
      expect(reviews,['d']);expect(proofs,ids);expect(edits,ids);
      expect(calls.where((m)=>['saveProject','libraryPin','libraryTrash','send'].contains(m)),isEmpty);
      expect(tester.takeException(),isNull);
    }finally{
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    }
  });
}
