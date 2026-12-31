// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Clearing a temporary command search restores the selected row and scroll',(tester)async{
    await tester.pumpWidget(MaterialApp(home:app.DesktopCommandPalette(
      favourites:const [],recent:const [],commands:[
        for(int i=0;i<50;i++)app.DesktopCommand('c$i','View','Task $i',run:(){}),
      ])));
    await tester.pumpAndSettle();
    for(int i=0;i<12;i++){
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
    }
    final row=find.byKey(const ValueKey('windows-palette-c11'));
    expect(tester.widget<ListTile>(row).selected,isTrue);
    final before=tester.getRect(row);
    await tester.enterText(find.byType(TextField),'no matches anywhere');
    await tester.pumpAndSettle();
    expect(row,findsNothing);
    await tester.enterText(find.byType(TextField),'');
    await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(row).selected,isTrue);
    expect(tester.getRect(row),before);
    expect(tester.takeException(),isNull);
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
