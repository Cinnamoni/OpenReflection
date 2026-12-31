// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  final windows=TargetPlatformVariant.only(TargetPlatform.windows);
  testWidgets('A failed project list can be retried without opening a photo',(tester)async{
    fixture.size(tester,const Size(1280,800));
    fixture.calls.clear();
    fixture.mock(failProjectListCall:1,animationMode:'Off');
    app.main();
    await tester.pumpAndSettle();
    final error=find.byKey(const ValueKey('home-project-error'));
    expect(error,findsOneWidget);
    await tester.tap(find.descendant(of:error,matching:find.text(app.tr('Retry'))));
    await tester.pumpAndSettle();
    expect(error,findsNothing);
    expect(find.byKey(const ValueKey('home-open-project-a')),findsOneWidget);
    expect(fixture.calls.where((c)=>c.method=='openProject'),isEmpty);
  },variant:windows);

  testWidgets('An empty search offers a way back without invoking the command',(tester)async{
    var invoked=false;
    await tester.pumpWidget(MaterialApp(home:app.DesktopCommandPalette(
      favourites:const [],recent:const [],commands:[
        app.DesktopCommand('one','File','Choose photo',run:()=>invoked=true),
      ])));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'zzzz');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-clear-empty-search')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-palette-one')),findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,isTrue);
    expect(invoked,isFalse);
  },variant:windows);

  testWidgets('Windows errors stay longer and retry only on explicit action',(tester)async{
    var attempts=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(ctx)=>
      TextButton(onPressed:()=>app.notice(ctx,'Copy failed',failure:true,retry:(){attempts++;}),
        child:const Text('Copy'))))));
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    final bar=tester.widget<SnackBar>(find.byType(SnackBar));
    expect(bar.duration,const Duration(seconds:8));
    expect(bar.showCloseIcon,isTrue);
    expect(attempts,0);
    await tester.tap(find.byType(SnackBarAction));
    await tester.pumpAndSettle();
    expect(attempts,1);
    expect(find.byType(SnackBar),findsNothing);
  },variant:windows);
}
