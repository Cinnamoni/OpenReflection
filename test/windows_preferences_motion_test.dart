// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final mode in ['Off','Full'])testWidgets('Windows Preferences respects $mode and stays bounded on resize',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,const Size(1440,960));
    f.mock(recent:false,saved:false,animationMode:mode);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SubmenuButton,'Tools'));await tester.pumpAndSettle();
    await tester.tap(find.text('Settings').last);await tester.pumpAndSettle();
    final dialog=find.byKey(const ValueKey('windows-preferences-dialog'));
    final workspace=find.descendant(of:dialog,matching:find.byType(app.Workspace));
    expect(workspace,findsOneWidget);
    final route=ModalRoute.of(tester.element(workspace))!;
    expect(route.transitionDuration==Duration.zero,mode=='Off');
    expect(tester.getSize(workspace).width,lessThanOrEqualTo(1000));
    expect(tester.getSize(workspace).height,lessThanOrEqualTo(780));
    tester.view.physicalSize=const Size(760,540);
    await tester.pumpAndSettle();
    expect(workspace,findsOneWidget);
    expect(tester.getSize(workspace).width,lessThanOrEqualTo(712));
    expect(tester.getSize(workspace).height,lessThanOrEqualTo(492));
    final search=find.descendant(of:dialog,matching:find.byKey(const ValueKey('settings-search')));
    await tester.enterText(search,'smaller drafts');await tester.pumpAndSettle();
    final result=find.descendant(of:dialog,matching:find.text('Power saving'));
    expect(result,findsOneWidget);
    await tester.tap(result);await tester.pumpAndSettle();
    expect(find.descendant(of:dialog,matching:find.widgetWithText(RadioListTile<String>,'Power saving')).hitTestable(),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(dialog,findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
