// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Windows type roles and icon alignment survive text scaling',(tester)async{
    final theme=app.studioTheme(Brightness.light);
    final t=theme.textTheme;
    expect([t.headlineSmall,t.titleLarge,t.titleSmall,t.bodyMedium,t.bodySmall]
      .map((s)=>s!.fontSize),[24,18,14,14,12]);
    expect(t.labelMedium!.fontFeatures,contains(const ui.FontFeature.tabularFigures()));
    for(final scale in [1.0,2.0]){
      await tester.pumpWidget(MaterialApp(theme:theme,home:MediaQuery(
        data:MediaQueryData(textScaler:TextScaler.linear(scale)),
        child:const Scaffold(body:ListTile(leading:Icon(Icons.edit),title:Text('Edit'))))));
      expect(tester.getCenter(find.byIcon(Icons.edit)).dy,
        closeTo(tester.getCenter(find.text('Edit')).dy,1));
      expect(tester.takeException(),isNull);
    }
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
