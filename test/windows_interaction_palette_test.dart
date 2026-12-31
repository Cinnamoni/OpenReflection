// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Windows commands distinguish hover, focus, press and disabled',(tester)async{
    final old=app.contrastMode.value;
    addTearDown(()=>app.contrastMode.value=old);
    for(final contrast in [false,true]){
      app.contrastMode.value=contrast;
      for(final brightness in Brightness.values){
        final theme=app.studioTheme(brightness);
        final row=theme.listTileTheme;
        expect(row.selectedTileColor,isNot(theme.colorScheme.surface));
        expect(row.titleTextStyle!.color,theme.colorScheme.onSurface);
        expect(row.horizontalTitleGap,8);
        for(final style in [theme.textButtonTheme.style!,theme.outlinedButtonTheme.style!,
          theme.filledButtonTheme.style!,theme.iconButtonTheme.style!,theme.elevatedButtonTheme.style!]){
          final ink=style.overlayColor!;
          final hover=ink.resolve({WidgetState.hovered})!;
          final focus=ink.resolve({WidgetState.focused,WidgetState.hovered})!;
          final press=ink.resolve({WidgetState.pressed,WidgetState.focused})!;
          expect(press.alpha,greaterThan(focus.alpha));
          expect(focus.alpha,greaterThan(hover.alpha));
          expect(ink.resolve({WidgetState.pressed,WidgetState.disabled}),Colors.transparent);
          expect(style.side!.resolve({WidgetState.focused})!.width,2);
        }
      }
    }
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
