// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (code,density,scale) in [('en','Comfortable',1.0),('ar','Compact',2.0)]){
    testWidgets('Windows Home rail menu and palette share resolved command labels ($code/$density)',(tester)async{
      f.size(tester,const Size(1440,960),scale:scale);
      tester.view.devicePixelRatio=1.25;
      tester.view.physicalSize=const Size(1440,960)*1.25;
      final calls=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'desktopVisual':return jsonEncode({'style':'Shared','density':density});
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
      final semantics=tester.ensureSemantics();
      try{
        app.main();await tester.pumpAndSettle();
        for(final (id,menu,label) in [
          ('folder','File','Import image folder'),
          ('paste','Edit','Paste photo'),
          ('batchWorkspace','File','Batch processing'),
        ]){
          final expected=app.tr(label);
          final rail=find.byKey(ValueKey('windows-home-$id'));
          await tester.ensureVisible(rail);await tester.pumpAndSettle();
          expect(rail.hitTestable(),findsOneWidget);
          final railLabel=(tester.widget<ListTile>(rail).title as Text).data;
          // The desktop menu intentionally hides at enlarged text; compare
          // its localized label at ordinary scale, then restore the actual
          // wide rail and searchable palette at the requested text scale.
          if(scale>1.3){
            tester.platformDispatcher.textScaleFactorTestValue=1;
            await tester.pumpAndSettle();
          }
          final menuButton=find.widgetWithText(SubmenuButton,app.tr(menu));
          await tester.tap(menuButton);await tester.pumpAndSettle();
          final menuEntry=find.widgetWithText(MenuItemButton,expected);
          expect(menuEntry,findsOneWidget,reason:'Resolved menu label for $id');
          final menuLabel=(tester.widget<MenuItemButton>(menuEntry).child as Text).data;
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
          if(scale>1.3){
            tester.platformDispatcher.textScaleFactorTestValue=scale;
            await tester.pumpAndSettle();await tester.ensureVisible(rail);await tester.pumpAndSettle();
          }
          expect((tester.widget<ListTile>(rail).title as Text).data,railLabel);

          await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
          await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField),expected);await tester.pumpAndSettle();
          final result=find.byKey(ValueKey('windows-palette-$id'));
          expect(result,findsOneWidget,reason:'Resolved palette result for $id');
          expect(find.descendant(of:result,matching:find.text(expected)),findsOneWidget);
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();

          debugPrint('Windows Home $id: rail=$railLabel menu=$menuLabel palette=$expected');
          expect(railLabel,menuLabel,reason:'Home rail must use the same resolved label as menu and palette');
          final nodes=<SemanticsNode>[];
          void walk(SemanticsNode n){
            if(n.isMergedIntoParent)return;
            nodes.add(n);n.visitChildren((c){walk(c);return true;});
          }
          // The same command intentionally exists in the menu and palette;
          // inspect the actual rail control's exposed semantic subtree.
          walk(tester.getSemantics(rail));
          expect(nodes.where((n){
            final data=n.getSemanticsData();
            return data.label.contains(expected)&&data.hasAction(SemanticsAction.tap);
          }),hasLength(1),reason:'One actionable Home rail semantic name');
        }
        expect(calls.where((m)=>['pastePhoto','render','draft','saveProject','libraryEdit','saveDesktopShortcuts'].contains(m)),isEmpty);
        expect(tester.takeException(),isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }finally{semantics.dispose();}
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
