// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  testWidgets('Manage and View all open one indexed library without rewriting records',(tester)async{
    f.size(tester,const Size(390,844));f.mock();
    app.main();await tester.pumpAndSettle();
    final records=[
      {'kind':'sent','id':'s1','project':'a','date':30,'hash':'same','size':100},
      {'kind':'sent','id':'s2','project':'a','date':20,'hash':'same','size':100},
      {'kind':'favorite','id':'f1','project':'a','date':10,'hash':'same','size':100}
    ];
    final writes=<String>[];
    var indexes=0,thumbs=0,proofs=0;
    Map browse={};
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return [for(var i=0;i<30;i++)[i==0?'a':'p$i',100000-i,f.png,100,1]];
        case 'libraryIndex':
          indexes++;
          return jsonEncode({'tags':{'a':{'name':'Sunflower'}},'photos':records,'trash':[],'browse':browse});
        case 'list':return <String>[];
        case 'thumb':thumbs++;return f.png;
        case 'libraryBrowse':browse=jsonDecode(call.arguments);return true;
        case 'libraryProof':proofs++;return f.png;
        case 'libraryStorage':return {'Projects':1024,'Favourites':512,'Sent':512,'Cache':0};
        case 'libraryEdit':return jsonEncode(app.editorDefaults(1));
        default:writes.add(call.method);return null;
      }
    });
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    expect(indexes,1);
    expect(find.text('Library').hitTestable(),findsOneWidget);
    expect(tester.widget<Semantics>(find.byKey(const ValueKey('home-recent'))).properties.label,'All projects');
    expect(find.text('30 projects'),findsOneWidget);
    expect(find.byKey(const ValueKey('record-project/a')),findsOneWidget);
    expect(find.byKey(const ValueKey('manage-project-grid')),findsNothing);
    expect(proofs,0);
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    expect(thumbs,1);
    await tester.tap(find.byTooltip('Sort and filter'));await tester.pumpAndSettle();
    await tester.tap(find.text('Oldest first'));await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));await tester.pumpAndSettle();
    expect(browse['2']['order'],'Oldest first');
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    expect(thumbs,1,reason:'One immutable raster is shared between collections.');
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const ValueKey('record-sent/s2'))).dx,
      lessThan(tester.getTopLeft(find.byKey(const ValueKey('record-sent/s1'))).dx));
    await tester.tap(find.byTooltip('Select projects'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Select all'));await tester.pumpAndSettle();
    expect(find.text('2 selected'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(find.text('Library').hitTestable(),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('record-sent/s1')));await tester.pumpAndSettle();
    await tester.tap(find.text('Preview'));await tester.pumpAndSettle();
    expect(proofs,1);
    expect(find.byType(InteractiveViewer),findsOneWidget);
    expect(find.text('Edit'),findsOneWidget);
    expect(find.text('Send'),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Project options'));await tester.pumpAndSettle();
    await tester.tap(find.text('Storage'));await tester.pumpAndSettle();
    expect(find.text('Shared images count in each collection.'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(find.byType(app.LibraryGrid),findsNothing);
    expect(find.byKey(const ValueKey('record-sent/s1')),findsOneWidget);
    expect(thumbs,1);
    expect(writes.where((m)=>['removeProject','libraryTrash','libraryPurge','libraryPin','saveProject','projectTags'].contains(m)),isEmpty);
    expect(tester.takeException(),isNull);
  });
}
