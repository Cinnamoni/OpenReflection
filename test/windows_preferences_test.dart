// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  testWidgets('Wide Windows settings uses a dedicated bounded shared Workspace dialog',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,const Size(1440,960));
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'Dither':['Profile default'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SubmenuButton,'Tools'));await tester.pumpAndSettle();
    await tester.tap(find.text('Settings').last);await tester.pumpAndSettle();
    final dialog=find.byKey(const ValueKey('windows-preferences-dialog'));
    expect(dialog,findsOneWidget);
    expect(find.descendant(of:dialog,matching:find.byType(app.Workspace)),findsOneWidget);
    expect(tester.getSize(find.descendant(of:dialog,matching:find.byType(app.Workspace))).width,lessThanOrEqualTo(1000));
    await tester.tap(find.descendant(of:dialog,matching:find.byKey(const ValueKey('settings-category-appearance'))));
    await tester.pumpAndSettle();
    expect(dialog,findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.descendant(of:dialog,matching:find.byKey(const ValueKey('settings-category-appearance'))),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(dialog,findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
