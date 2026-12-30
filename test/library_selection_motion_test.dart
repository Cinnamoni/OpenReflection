// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (reduced,power,mode) in [(false,false,null),(true,false,null),(false,true,null),(false,false,'Off'),(false,false,'Minimal'),(false,true,'Full')])testWidgets('Library selection and native refresh keep artwork stationary (reduced=$reduced,power=$power,mode=$mode)',(tester)async{
    final conserve=reduced||mode=='Off'||mode=='Minimal'||(power&&mode==null);
    f.size(tester,reduced?const Size(320,780):const Size(390,844));
    tester.platformDispatcher.textScaleFactorTestValue=reduced?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    f.mock();
    final gate=Completer<String>();
    int indexReads=0,summaryReads=0,projectReads=0;
    final writes=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':reduced?'Light':'Dark',if(power)'renderBudget':'Power saving',if(mode!=null)'animationMode':mode};
        case 'projects':projectReads++;return [for(int i=0;i<30;i++)['p$i',1700000000000-i,f.png,100,1]];
        case 'libraryIndex':indexReads++;return jsonEncode({'tags':{},'photos':[],'trash':[]});
        case 'librarySummaries':summaryReads++;return gate.future;
        case 'list':return <String>[];
        default:writes.add(call.method);return null;
      }
    });
    app.main();await tester.pumpAndSettle();
    final manage=find.text('Manage');
    await tester.ensureVisible(manage);await tester.pumpAndSettle();
    expect(manage.hitTestable(),findsOneWidget);
    await tester.tap(manage);await tester.pumpAndSettle();
    final a=find.byKey(const ValueKey('record-project/p0')),
      b=find.byKey(const ValueKey('record-project/p1'));
    final top=tester.getRect(a),second=tester.getRect(b);
    final previousReads=indexReads,previousProjects=projectReads;
    expect(find.text('30 projects'),findsOneWidget);
    await tester.longPress(a);await tester.pump();
    expect(tester.takeException(),isNull,reason:'Entering selection');
    expect(find.text('1 selected'),findsOneWidget);
    print('LIBRARY reduced=$reduced before=$top selection=${tester.getRect(a)}');
    expect(tester.getRect(a),top,reason:'Selecting an artwork should not move it under the finger');
    expect(tester.getRect(b),second);
    expect(find.text('30 projects'),findsOneWidget);
    final dock=find.byKey(const ValueKey('library-selection-dock-motion'));
    double dockOffset()=>tester.widget<Transform>(dock).transform.storage[13];
    if(conserve){expect(dockOffset(),0);}
    else{
      expect(dockOffset(),closeTo(6,.01));
      await tester.pump(const Duration(milliseconds:50));
      expect(dockOffset(),inExclusiveRange(0,6));
    }
    await tester.pumpAndSettle();
    expect(dockOffset(),0);
    expect(tester.getRect(a),top);
    await tester.tap(b);await tester.pumpAndSettle();
    expect(tester.takeException(),isNull,reason:'Selecting second tile');
    expect(find.text('2 selected'),findsOneWidget);
    expect(dockOffset(),0,reason:'Changing selection must not replay the dock entrance');
    expect(tester.getRect(b),second);
    // Android Back clears selection, not the Library.
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(tester.takeException(),isNull,reason:'Leaving selection');
    expect(find.text('Library').hitTestable(),findsOneWidget);
    expect(find.text('30 projects'),findsOneWidget);
    expect(tester.getRect(a),top);
    // The first filter opening requests native recipe summaries. Keep the
    // old artwork and collection summary fixed until the real reply.
    await tester.tap(find.byTooltip('Sort and filter'));await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(tester.takeException(),isNull,reason:'Waiting for summaries');
    expect(summaryReads,1);
    expect(tester.getRect(a),top);
    expect(tester.getRect(b),second);
    expect(find.byType(LinearProgressIndicator),findsOneWidget);
    expect(find.text('30 projects'),findsOneWidget);
    gate.complete('{}');await tester.pumpAndSettle();
    expect(tester.takeException(),isNull,reason:'Displaying filter sheet');
    expect(find.text('Sort and filter'),findsOneWidget);
    // Inspect the real sheet controller: Flutter's route duration getter
    // remains the framework default even when AnimationStyle overrides it.
    final controller=tester.widget<BottomSheet>(find.byType(BottomSheet)).animationController!;
    expect(controller.duration,conserve?Duration.zero:const Duration(milliseconds:180));
    expect(controller.reverseDuration,conserve?Duration.zero:const Duration(milliseconds:140));
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(tester.getRect(a),top);
    expect(tester.getRect(b),second);
    expect(indexReads,previousReads);
    expect(projectReads,previousProjects);
    expect(writes.where((m)=>['removeProject','libraryTrash','libraryPurge','libraryPin','saveProject','projectTags'].contains(m)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
