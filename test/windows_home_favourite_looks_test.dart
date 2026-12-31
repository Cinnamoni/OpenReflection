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
  Finder look(String name)=>find.byKey(ValueKey('windows-home-look-$name'));
  final wrap=find.byKey(const ValueKey('windows-home-favourite-looks'));

  for(final (code,density) in [('en','Comfortable'),('ar','Compact')]){
    testWidgets('Windows Home favourite looks inherit the desktop alternate command style: $code $density',(tester)async{
      f.size(tester,const Size(1440,960),scale:1);
      tester.view.devicePixelRatio=1.25;
      tester.view.physicalSize=const Size(1440,960)*1.25;
      final names=code=='ar'?
        ['نور','ليل','إضاءة المساء الهادئة مع درجات ألوان زرقاء ناعمة وتفاصيل دقيقة']:
        ['Dawn','Dusk','Soft evening light with cool blue shadows and delicate detail'];
      final calls=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'desktopVisual':return jsonEncode({'style':'Shared','density':density});
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'projectTags':'{}','languageCode':code};
          case 'settings':return {'presets':jsonEncode({for(final name in names)name:{'Color':1}}),
            'hardware':'skipper','animationMode':'Off'};
          case 'claimLaunchAnimation':return false;
          case 'projects':return [['a',1700000000000,f.png],['b',1699990000000,f.png]];
          case 'list':return [];
          case 'pick':return false;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      final a=look(names[0]),b=look(names[1]),long=look(names[2]);
      final minimum=density=='Compact'?34.0:38.0;
      Future<void> verify()async{
        // At 200% text the rail lazily mounts its lower items. Browse it as
        // a real user would before measuring the saved-look commands.
        if(wrap.evaluate().isEmpty){
          final rail=find.byKey(const PageStorageKey('windows-home-actions'));
          await tester.scrollUntilVisible(wrap,220,
            scrollable:find.descendant(of:rail,matching:find.byType(Scrollable)).first);
        }
        await tester.ensureVisible(wrap);await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(wrap)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
        expect(tester.widget<Wrap>(wrap).spacing,8);
        expect(tester.widget<Wrap>(wrap).runSpacing,8);
        final style=Theme.of(tester.element(a)).outlinedButtonTheme.style!;
        final shape=style.shape!.resolve({})! as RoundedRectangleBorder;
        expect(shape.borderRadius.resolve(TextDirection.ltr).topLeft,const Radius.circular(6));
        expect(style.minimumSize!.resolve({})!.height,38);
        expect(style.side!.resolve({WidgetState.focused})!.width,2);
        for(final target in [a,b,long]){
          expect(tester.widget(target),isA<OutlinedButton>());
          expect(tester.getSize(target).height,greaterThanOrEqualTo(minimum-.01));
          final bounds=tester.getRect(target);
          expect(bounds.left,greaterThanOrEqualTo(tester.getRect(wrap).left-1));
          expect(bounds.right,lessThanOrEqualTo(tester.getRect(wrap).right+1));
        }
        final ar=tester.getRect(a),br=tester.getRect(b),lr=tester.getRect(long);
        expect(ar.top,closeTo(br.top,1));
        expect(code=='ar'?ar.left-br.right:br.left-ar.right,closeTo(8,1));
        expect(lr.top,greaterThanOrEqualTo(ar.bottom+7));
        expect(tester.takeException(),isNull);
      }
      await verify();
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      await verify();
      expect(tester.getSize(long).height,greaterThan(tester.getSize(a).height));
      expect(tester.getSize(find.byKey(const ValueKey('home-project-gallery'))).width,greaterThanOrEqualTo(640));
      calls.clear();
      await tester.ensureVisible(a);await tester.pumpAndSettle();
      await tester.tap(a,kind:PointerDeviceKind.mouse);await tester.pumpAndSettle();
      expect(calls.where((m)=>m=='pick'),hasLength(1));
      await tester.ensureVisible(b);await tester.pumpAndSettle();
      final label=find.descendant(of:b,matching:find.text(names[1]));
      final focus=Focus.of(tester.element(label));
      focus.requestFocus();await tester.pump();
      expect(focus.hasFocus,isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      expect(calls.where((m)=>m=='pick'),hasLength(2));
      expect(calls.where((m)=>['render','draft','saveProject','openProject','libraryEdit'].contains(m)),isEmpty);

      tester.view.physicalSize=const Size(700,850)*1.25;
      await tester.pumpAndSettle();
      if(long.evaluate().isEmpty){
        await tester.scrollUntilVisible(long,220,scrollable:find.descendant(
          of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      }
      await tester.ensureVisible(long);await tester.pumpAndSettle();
      expect(long.hitTestable(),findsOneWidget);
      expect(tester.widget(long),isA<OutlinedButton>());
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }

  testWidgets('Android Home favourite looks retain the touch chip and cancelled import',(tester)async{
    f.size(tester,const Size(393,851),scale:2);
    final calls=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
          'Filter':['Natural'],'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{"Dawn":{"Color":1}}','hardware':'skipper','animationMode':'Off'};
        case 'claimLaunchAnimation':return false;
        case 'projects':case 'list':return [];
        case 'pick':return false;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    final chip=find.widgetWithText(ActionChip,'Dawn');
    if(chip.evaluate().isEmpty){
      await tester.scrollUntilVisible(chip,220,scrollable:find.descendant(
        of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    }
    await tester.ensureVisible(chip);await tester.pumpAndSettle();
    expect(wrap,findsNothing);expect(look('Dawn'),findsNothing);
    expect(chip.hitTestable(),findsOneWidget);
    calls.clear();
    await tester.tap(chip);await tester.pumpAndSettle();
    expect(calls.where((m)=>m=='pick'),hasLength(1));
    expect(calls.where((m)=>['render','draft','saveProject','openProject','libraryEdit'].contains(m)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
}
