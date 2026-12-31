// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Windows inset badges centre glyphs and chrome uses consistent edges',(tester)async{
    for(final dpr in [1.0,1.25,1.5,1.75,2.0]){
      final pixels=app.desktopRuleWidth(dpr)*dpr;
      expect(pixels,closeTo(dpr.round(),.001));
    }
    final theme=app.studioTheme(Brightness.light);
    expect(theme.dividerTheme.color,theme.dividerColor);
    expect(theme.popupMenuTheme.elevation,4);
    expect(theme.dialogTheme.elevation,8);
    await tester.pumpWidget(MaterialApp(theme:theme,home:const Center(
      child:app.DesktopArtworkBadge(Icons.favorite))));
    final badge=find.byType(app.DesktopArtworkBadge);
    expect(tester.getSize(badge),const Size.square(20));
    expect(tester.getCenter(badge),tester.getCenter(find.byIcon(Icons.favorite)));
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
