// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (size,scale,theme,code) in [
    (const Size(390,844),1.0,'Dark','en'),
    (const Size(320,560),2.0,'Light','en'),
    (const Size(640,320),2.0,'Dark','ar'),
  ])testWidgets('Comparison differences retain the identity of every value ($size,$scale,$code)',(tester)async{
    f.size(tester,const Size(390,844));
    final ids=['a','b','c','d'];
    final albums=['Warm landscape','Cool illustration','Night study',null];
    final proofs=<String>[],edits=<String>[],reviews=<String>[];
    int writes=0;
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':code};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':theme};
        case 'projects':return [for(int i=0;i<4;i++)[ids[i],1700000000000-i*10000,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{for(int i=0;i<4;i++)ids[i]:{
          'name':'Study ${ids[i]}',if(albums[i]!=null)'album':albums[i]}},'photos':[],'trash':[]});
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
    await tester.tap(find.byTooltip(app.tr('Manage library')));await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('record-project/a')));await tester.pumpAndSettle();
    for(final id in ids.skip(1)){await tester.tap(find.byKey(ValueKey('record-project/$id')));await tester.pumpAndSettle();}
    await tester.tap(find.widgetWithText(FilledButton,app.tr('Actions')));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile,app.tr('Compare')));await tester.pumpAndSettle();
    tester.view.physicalSize=size;tester.platformDispatcher.textScaleFactorTestValue=scale;await tester.pumpAndSettle();
    final artwork=find.ancestor(of:find.byType(InteractiveViewer).first,matching:find.byType(GridView));
    final bounds=tester.getRect(artwork);
    final baseline=find.textContaining('${app.tr('Brightness')}  A');
    if(baseline.evaluate().isNotEmpty){
      final text=tester.widget<Text>(baseline.first);
      final render=tester.renderObject<RenderBox>(baseline.first);
      print('BASELINE comparison $size $scale raw=${text.data} height=${render.size.height}');
    }
    final brightness=find.byKey(const ValueKey('library-difference-Brightness'));
    expect(brightness,findsOneWidget);
    final report=find.ancestor(of:brightness,matching:find.byType(ListView)).first;
    final scroll=find.descendant(of:report,matching:find.byType(Scrollable)).first;
    Future<void> reveal(Finder target)async{
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,100,scrollable:scroll);
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target,findsOneWidget);
    }
    for(final key in ['Brightness','Album']){
      final row=find.byKey(ValueKey('library-difference-$key'));
      await reveal(row);
      expect(find.descendant(of:row,matching:find.text(app.tr(key))),findsOneWidget);
      final cells=<Rect>[];
      for(int i=0;i<4;i++){
        final cell=find.byKey(ValueKey('library-difference-$key-$i'));
        final letter=String.fromCharCode(65+i);
        final value=key=='Album'?albums[i]??'—':(i*5).toString();
        expect(find.descendant(of:cell,matching:find.text(letter)),findsOneWidget);
        expect(find.descendant(of:cell,matching:find.text(value)),findsOneWidget);
        final rect=tester.getRect(cell);cells.add(rect);
        expect(rect.left,greaterThanOrEqualTo(tester.getRect(row).left-.1));
        expect(rect.right,lessThanOrEqualTo(tester.getRect(row).right+.1));
      }
      print('COMPARISON $size scale=$scale field=$key row=${tester.getRect(row)} cells=$cells');
      if(key=='Brightness'){
        expect(cells[0].top,cells[1].top,reason:'Short values stay aligned across versions');
        if(scale==1)expect(cells[0].top,cells[3].top,reason:'Four normal-size values sit side by side');
        else expect(cells[2].top,greaterThan(cells[0].top),reason:'Large text gets two columns rather than cramped cells');
      }else{
        expect(cells.every((r)=>r.width>100),isTrue,reason:'Long names receive wider, readable cells');
      }
    }
    await tester.tap(find.widgetWithText(ChoiceChip,'D'));await tester.pumpAndSettle();
    expect(tester.getRect(artwork),bounds);
    final a=find.byKey(const ValueKey('library-difference-Album-0'));
    final d=find.byKey(const ValueKey('library-difference-Album-3'));
    expect(tester.widget<Semantics>(a).properties.selected,isFalse);
    expect(tester.widget<Semantics>(d).properties.selected,isTrue);
    expect(proofs,ids);expect(edits,ids);expect(reviews,isEmpty);expect(writes,0);
    await tester.tap(find.widgetWithText(FilledButton,'${app.tr('Send')} D'));await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);expect(reviews,['d']);expect(writes,0);
    expect(tester.takeException(),isNull);
  });
}
