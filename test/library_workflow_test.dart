// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  testWidgets('Manager selects two deliveries, compares them and keeps one thumbnail per raster',(tester)async{
    f.size(tester,const Size(390,844));
    f.mock();
    app.main();await tester.pumpAndSettle();
    var thumbs=0,proofs=0;
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'projects':return [];
        case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
          for(final i in [1,2]){'kind':'sent','id':'s$i','date':i,'hash':'same','size':100}
        ]});
        case 'thumb':thumbs++;return f.png;
        case 'libraryProof':proofs++;return f.png;
        default:return null;
      }
    });
    await tester.tap(find.byTooltip('Manage library'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    expect(thumbs,1);
    await tester.longPress(find.byKey(const ValueKey('record-sent/s1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('record-sent/s2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Actions'));await tester.pumpAndSettle();
    await tester.tap(find.text('Compare'));await tester.pumpAndSettle();
    expect(proofs,2);
    expect(find.byType(InteractiveViewer),findsNWidgets(2));
    await tester.tap(find.byIcon(Icons.compare));await tester.pumpAndSettle();
    expect(find.byType(Slider),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
