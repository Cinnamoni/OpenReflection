// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  testWidgets('Preparing a Library project cannot open a second action sheet or edit the wrong photo',(tester)async{
    f.size(tester,const Size(390,844));
    f.mock();
    app.main();await tester.pumpAndSettle();
    final gate=Completer<String>();
    final requested=<String>[],opened=<String>[];
    final edit={...app.editorDefaults(1),'fill':1};
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return [['a',1700000000000,f.png,100],['b',1699000000000,f.png,100]];
        case 'list':return <String>[];
        case 'libraryIndex':return jsonEncode({'tags':{'a':{'name':'First study'},'b':{'name':'Second study'}},'trash':[],'photos':[]});
        case 'libraryEdit':
          requested.add(call.arguments as String);
          return gate.future;
        case 'openProject':
          opened.add(call.arguments as String);
          return jsonEncode({'edit':edit,'past':[],'future':[]});
        case 'source':return [11,800,1000,1];
        case 'draft':return {'texture':22};
        case 'render':return {'texture':33,'thumb':f.png};
        case 'saveProject':case 'releaseSource':return true;
      }
      return null;
    });
    await tester.tap(find.byTooltip('Manage library'));await tester.pumpAndSettle();
    final first=find.byKey(const ValueKey('record-project/a'));
    final next=find.byKey(const ValueKey('record-project/b'));
    expect(first,findsOneWidget);expect(next,findsOneWidget);
    await tester.tap(first);await tester.pump();
    expect(requested,['a']);
    await tester.tap(next,warnIfMissed:false);await tester.pump();
    gate.complete(jsonEncode(edit));await tester.pumpAndSettle();
    expect(requested,['a'],reason:'Only the first project should prepare until its actions are shown');
    expect(find.text('First study'),findsWidgets);
    expect(find.text('Second study').hitTestable(),findsNothing);
    expect(find.text('Edit').hitTestable(),findsOneWidget);
    await tester.tap(find.text('Edit').hitTestable());await tester.pumpAndSettle();
    expect(opened,['a']);
    expect(find.byTooltip('Tools'),findsOneWidget);
    expect(find.text('Library').hitTestable(),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
