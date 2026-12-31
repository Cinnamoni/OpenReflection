// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Windows context entries keep action keys and separate deletion',(tester)async{
    final items=app.desktopContextItems(['Open','Delete','Rename']);
    expect(items.whereType<PopupMenuItem<String>>().map((e)=>e.value),['Open','Rename','Delete']);
    expect(items[2],isA<PopupMenuDivider>());
    final theme=app.studioTheme(Brightness.dark);
    expect(theme.tooltipTheme.waitDuration,const Duration(milliseconds:450));
    for(final style in [theme.textButtonTheme.style!,theme.iconButtonTheme.style!]){
      expect(style.mouseCursor!.resolve({}),SystemMouseCursors.click);
      expect(style.mouseCursor!.resolve({WidgetState.disabled}),SystemMouseCursors.basic);
    }
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
