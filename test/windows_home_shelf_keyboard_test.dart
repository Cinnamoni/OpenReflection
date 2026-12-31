// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  Finder tab(String id)=>find.byKey(ValueKey('home-$id'));
  Finder ink(String id)=>find.descendant(of:tab(id),matching:find.byType(InkWell));
  FocusNode focus(WidgetTester tester,String id)=>tester.widget<InkWell>(ink(id)).focusNode!;
  bool selected(WidgetTester tester,String id)=>tester.widget<Semantics>(tab(id)).properties.selected==true;

  for(final (code,density) in [('en','Comfortable'),('ar','Compact')]){
    testWidgets('Windows Home shelf keyboard selection follows focus and reading direction: $code $density',(tester)async{
      f.size(tester,const Size(1440,960),scale:2);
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
          case 'list':return [call.arguments==true?'f.e13':'s.e13'];
          case 'thumb':return f.png;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      final forward=code=='ar'?LogicalKeyboardKey.arrowLeft:LogicalKeyboardKey.arrowRight;
      final backward=code=='ar'?LogicalKeyboardKey.arrowRight:LogicalKeyboardKey.arrowLeft;
      Future<void> key(LogicalKeyboardKey logical)async{
        await tester.sendKeyEvent(logical);await tester.pumpAndSettle();
      }
      expect(Directionality.of(tester.element(tab('recent'))),code=='ar'?TextDirection.rtl:TextDirection.ltr);
      expect(selected(tester,'recent'),isTrue);
      expect(find.byKey(const ValueKey('home-project-gallery')),findsOneWidget);
      focus(tester,'recent').requestFocus();await tester.pump();
      expect(focus(tester,'recent').hasPrimaryFocus,isTrue);
      await key(LogicalKeyboardKey.tab);
      expect(focus(tester,'favourites').hasPrimaryFocus,isTrue);
      expect(selected(tester,'recent'),isTrue);
      calls.clear();
      await key(forward);
      expect(selected(tester,'sent'),isTrue);
      expect(focus(tester,'sent').hasPrimaryFocus,isTrue);
      expect(find.byKey(const ValueKey('home-saved-photo-s.e13')),findsOneWidget);
      await key(forward);
      expect(selected(tester,'recent'),isTrue);
      expect(focus(tester,'recent').hasPrimaryFocus,isTrue);
      await key(backward);
      expect(selected(tester,'sent'),isTrue);
      expect(focus(tester,'sent').hasPrimaryFocus,isTrue);
      await key(LogicalKeyboardKey.home);
      expect(selected(tester,'recent'),isTrue);
      await key(LogicalKeyboardKey.end);
      expect(selected(tester,'sent'),isTrue);
      await key(backward);
      expect(selected(tester,'favourites'),isTrue);
      expect(focus(tester,'favourites').hasPrimaryFocus,isTrue);
      expect(find.byKey(const ValueKey('home-saved-photo-f.e13')),findsOneWidget);
      expect(tester.takeException(),isNull);

      // The compact fallback remains a keyboard surface, not a touch-only one.
      tester.view.physicalSize=const Size(700,850)*1.25;
      await tester.pumpAndSettle();
      await tester.ensureVisible(tab('favourites'));await tester.pumpAndSettle();
      focus(tester,'favourites').requestFocus();await tester.pump();
      await key(LogicalKeyboardKey.home);
      expect(selected(tester,'recent'),isTrue);
      expect(focus(tester,'recent').hasPrimaryFocus,isTrue);
      await tester.ensureVisible(tab('sent'));
      await tester.tap(tab('sent'),kind:PointerDeviceKind.mouse);await tester.pumpAndSettle();
      expect(selected(tester,'sent'),isTrue);
      expect(tester.takeException(),isNull);
      expect(calls.where((m)=>['pick','openProject','render','draft','saveProject','libraryEdit'].contains(m)),isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }

  for(final code in ['en','ar'])testWidgets('Windows narrow Home reflow keeps the unselected focused shelf visible ($code)',(tester)async{
    f.size(tester,const Size(393,900),scale:2);
    f.mock(animationMode:'Off',code:code);
    app.main();await tester.pumpAndSettle();
    final strip=find.byKey(const ValueKey('home-library-tab-scroll'));
    expect(strip,findsOneWidget);
    bool visible(String id){
      final bounds=tester.getRect(strip),target=tester.getRect(tab(id));
      return target.left>=bounds.left-.5&&target.right<=bounds.right+.5;
    }
    await tester.ensureVisible(tab('recent'));await tester.pumpAndSettle();
    focus(tester,'recent').requestFocus();await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);await tester.pumpAndSettle();
    expect(focus(tester,'favourites').hasPrimaryFocus,isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);await tester.pumpAndSettle();
    expect(focus(tester,'sent').hasPrimaryFocus,isTrue);
    expect(selected(tester,'recent'),isTrue);
    expect(visible('sent'),isTrue,reason:'Tab traversal reveals the focused shelf before resizing');
    f.calls.clear();

    // Remain in the compact horizontal shelf and resize its viewport.
    tester.view.physicalSize=const Size(360,900)*tester.view.devicePixelRatio;
    await tester.pumpAndSettle();
    expect(strip,findsOneWidget);
    expect(focus(tester,'sent').hasPrimaryFocus,isTrue);
    expect(selected(tester,'recent'),isTrue);
    expect(visible('sent'),isTrue,reason:'Reflow must not hide focus by restoring the selected shelf');

    // An explicit selection still takes priority and reveals its own shelf.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
    expect(selected(tester,'sent'),isTrue);
    expect(visible('sent'),isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);await tester.pumpAndSettle();
    expect(selected(tester,'recent'),isTrue);
    expect(visible('recent'),isTrue);
    expect(f.calls.where((c)=>['pick','openProject','render','draft','saveProject','libraryEdit'].contains(c.method)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('Android Home tabs retain their existing touch actions',(tester)async{
    f.size(tester,const Size(393,851),scale:2);
    f.mock(animationMode:'Off');
    app.main();await tester.pumpAndSettle();
    for(final id in ['recent','favourites','sent']){
      expect(tester.widget<InkWell>(ink(id)).focusNode,isNull);
    }
    await tester.ensureVisible(tab('favourites'));await tester.pumpAndSettle();
    await tester.tap(tab('favourites'));await tester.pumpAndSettle();
    expect(selected(tester,'favourites'),isTrue);
    expect(find.byKey(const ValueKey('home-saved-gallery')),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
}
