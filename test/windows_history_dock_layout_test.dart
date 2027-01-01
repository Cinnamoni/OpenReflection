// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  final windows=TargetPlatformVariant.only(TargetPlatform.windows);
  for(final language in ['en','ar'])
  testWidgets('Windows history commands retain their slots and use the desktop list theme ($language)',(tester)async{
    fixture.size(tester,const Size(1440,960));
    fixture.mock(code:language,animationMode:'Off',proEdit:true);
    app.main();await tester.pumpAndSettle();
    Finder key(String value)=>find.byKey(ValueKey(value));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    Map recipe()=>Map.of(fixture.calls.lastWhere((c)=>c.method=='render').arguments as Map);
    int renders()=>fixture.calls.where((c)=>c.method=='render').length;
    await tap(key('home-choose-photo'));
    final initial=recipe();
    await tap(key('windows-section-Adjust'));
    await tap(find.byTooltip('${app.tr('Brightness')} +1'));
    final edited=recipe(),count=renders();
    expect(edited['Brightness'],initial['Brightness']+1);
    await tap(key('windows-history-toggle'));
    final undo=key('windows-history-undo'),redo=key('windows-history-redo');
    final latest=key('windows-history-latest'),tools=key('windows-history-tools');
    final current=key('windows-history-stage-1');
    expect(tester.widget<ListTile>(current).selected,isTrue);
    expect(tester.widget<ListTile>(current).dense,isNull);
    expect(tester.widget<ListTile>(current).selectedTileColor,isNull);
    expect(tester.widget<IconButton>(latest).onPressed,isNull);
    expect(recipe(),edited);expect(renders(),count);
    tester.platformDispatcher.textScaleFactorTestValue=1.25;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize=const Size(1300,820);
    await tester.pumpAndSettle();
    final positions=[for(final button in [undo,redo,latest,tools])tester.getRect(button)];
    expect(recipe(),edited);expect(renders(),count);
    await tap(undo);
    expect(recipe(),initial);
    expect(tester.widget<ListTile>(key('windows-history-stage-0')).selected,isTrue);
    expect(tester.widget<IconButton>(latest).onPressed,isNotNull);
    for(final (index,button) in [undo,redo,latest,tools].indexed){
      expect(tester.getRect(button),positions[index]);
    }
    await tap(latest);
    expect(recipe(),edited);
    expect(tester.widget<IconButton>(latest).onPressed,isNull);
    for(final (index,button) in [undo,redo,latest,tools].indexed){
      expect(tester.getRect(button),positions[index]);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:windows);
}
