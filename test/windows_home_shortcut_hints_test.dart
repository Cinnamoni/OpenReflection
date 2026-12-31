// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (code,density) in [('en','Comfortable'),('ar','Compact')]){
    testWidgets('Windows Home chord uses a second line only at enlarged text: $code $density',(tester)async{
      f.size(tester,const Size(1440,960),scale:1);
      tester.view.devicePixelRatio=1.25;
      tester.view.physicalSize=const Size(1440,960)*1.25;
      final calls=<String>[];
      const chord='Ctrl+Shift+F12';
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'desktopVisual':return jsonEncode({'style':'Shared','density':density});
          case 'desktopShortcuts':return jsonEncode({'paste':chord});
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'projectTags':'{}','languageCode':code};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'claimLaunchAnimation':return false;
          case 'projects':return [['a',1700000000000,f.png],['b',1699990000000,f.png]];
          case 'list':return [];
          case 'pastePhoto':return false;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      final action=find.byKey(const ValueKey('windows-home-paste'));
      final grid=find.byKey(const ValueKey('home-project-gallery'));
      final label=find.descendant(of:action,matching:find.text(app.tr('Paste from clipboard')));
      final hint=find.descendant(of:action,matching:find.text(chord));
      expect(action,findsOneWidget);
      expect(label,findsOneWidget);expect(hint,findsOneWidget);
      expect(tester.widget<ListTile>(action).trailing,isNotNull);
      expect(tester.widget<ListTile>(action).subtitle,isNull);
      expect(find.ancestor(of:action,matching:find.byTooltip('${app.tr('Paste from clipboard')} ($chord)')),findsOneWidget);
      final normalRailWidth=tester.getSize(find.byKey(const PageStorageKey('windows-home-actions'))).width;
      expect(normalRailWidth,272);
      calls.clear();

      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();await tester.ensureVisible(action);await tester.pumpAndSettle();
      expect(Directionality.of(tester.element(action)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
      expect(tester.widget<ListTile>(action).trailing,isNull);
      expect(tester.widget<ListTile>(action).subtitle,isNotNull);
      expect(tester.widget<Text>(hint).textDirection,TextDirection.ltr);
      expect(tester.getRect(hint).top,greaterThanOrEqualTo(tester.getRect(label).bottom-1));
      expect(tester.getRect(hint).width,closeTo(tester.getRect(label).width,1));
      expect(action.hitTestable(),findsOneWidget);
      expect(tester.getSize(grid).width,greaterThanOrEqualTo(640));
      expect(tester.takeException(),isNull);
      expect(calls.where((m)=>['pastePhoto','render','draft','saveProject','libraryEdit','saveDesktopShortcuts'].contains(m)),isEmpty);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f12);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(calls.where((m)=>m=='pastePhoto'),hasLength(1));
      expect(calls.where((m)=>['render','draft','saveProject','libraryEdit','saveDesktopShortcuts'].contains(m)),isEmpty);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      expect(tester.widget<ListTile>(action).trailing,isNotNull);
      expect(tester.widget<ListTile>(action).subtitle,isNull);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
  testWidgets('Android Home does not surface desktop shortcut hints',(tester)async{
    f.size(tester,const Size(393,851),scale:2);
    f.mock(animationMode:'Off');
    app.main();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-home-paste')),findsNothing);
    expect(find.byKey(const ValueKey('home-choose-photo')).hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
}
