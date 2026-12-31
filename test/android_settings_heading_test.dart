// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  for(final code in ['en','ar'])testWidgets(
      'Android Settings title retains the full enlarged category and safe back target ($code)',(tester)async{
    tester.view.physicalSize=const Size(393,851);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    app.selectAppLanguage(code);
    addTearDown(()=>app.selectAppLanguage('en'));
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}',
        'appearance':'Dark','languageCode':code,'animationMode':'Off','renderBudget':'Balanced'};
      if(call.method=='setting')return true;
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(
        textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    final editor=find.byKey(const ValueKey('settings-category-editor'));
    final search=find.byKey(const ValueKey('settings-search'));
    final heading=app.tr('Editor & rendering');
    final bar=find.byType(AppBar);
    final back=find.byType(BackButton);
    final title=find.descendant(of:bar,matching:find.text(heading));
    final detail=find.byKey(const PageStorageKey('settings-editor'));
    expect(tester.getSize(bar).height,kToolbarHeight);
    Future<void> enterEditor()async{
      await tester.ensureVisible(editor);await tester.pumpAndSettle();
      await tester.tap(editor);await tester.pumpAndSettle();
      expect(title,findsOneWidget);
      expect(search,findsNothing);
      expect(detail,findsOneWidget);
    }
    await enterEditor();
    expect(tester.getSize(bar).height,kToolbarHeight,
      reason:'The normal phone toolbar keeps its existing artwork-adjacent space.');
    final stable=List<String>.of(calls);
    expect(stable.where((m)=>m=='settings'),hasLength(1));

    const inset=FakeViewPadding(left:18,top:32,right:10,bottom:24);
    tester.view.physicalSize=const Size(320,780);
    tester.view.padding=inset;tester.view.viewPadding=inset;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(title,findsOneWidget);
    final paragraph=tester.renderObject<RenderParagraph>(title);
    final bounds=tester.getRect(title),toolbar=tester.getRect(bar),backBounds=tester.getRect(back);
    expect(paragraph.textScaler.scale(20),closeTo(40,.01),
      reason:'Do not silently cap Android accessibility text at the AppBar multiplier.');
    expect(paragraph.didExceedMaxLines,isFalse);
    final glyphs=paragraph.getBoxesForSelection(TextSelection(baseOffset:0,extentOffset:heading.length));
    expect(glyphs,isNotEmpty);
    for(final box in glyphs){
      expect(box.left,greaterThanOrEqualTo(-.5));
      expect(box.right,lessThanOrEqualTo(bounds.width+.5));
      expect(box.top,greaterThanOrEqualTo(-.5));
      expect(box.bottom,lessThanOrEqualTo(bounds.height+.5));
    }
    expect(toolbar.height,greaterThan(kToolbarHeight+inset.top));
    expect(bounds.left,greaterThanOrEqualTo(inset.left));
    expect(bounds.right,lessThanOrEqualTo(320-inset.right));
    expect(bounds.top,greaterThanOrEqualTo(inset.top));
    expect(bounds.bottom,lessThanOrEqualTo(toolbar.bottom));
    expect(back.hitTestable(),findsOneWidget);
    expect(backBounds.width,greaterThanOrEqualTo(48));
    expect(backBounds.height,greaterThanOrEqualTo(48));
    expect(backBounds.overlaps(bounds),isFalse);
    expect(tester.getRect(detail).top,greaterThanOrEqualTo(toolbar.bottom));
    expect(tester.getRect(detail).height,greaterThan(200));
    expect(Directionality.of(tester.element(title)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
    expect(calls,stable);
    expect(tester.takeException(),isNull);

    // Return from the category while enlarged, not only after shrinking.
    await tester.tap(back);await tester.pumpAndSettle();
    expect(title,findsNothing);
    final index=find.byKey(const PageStorageKey('settings-index'));
    expect(index,findsOneWidget);
    // Back intentionally restores the index scroll offset from the selected
    // category. At 200% the search can be above the fold; scroll it into
    // reach instead of asserting an unrelated reset of that saved offset.
    if(search.evaluate().isEmpty)await tester.scrollUntilVisible(search,-140,
      scrollable:find.descendant(of:index,matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(search);await tester.pumpAndSettle();
    expect(search.hitTestable(),findsOneWidget);
    expect(calls,stable);
    tester.view.physicalSize=const Size(393,851);
    tester.view.resetPadding();tester.view.resetViewPadding();
    tester.platformDispatcher.textScaleFactorTestValue=1;
    await tester.pumpAndSettle();
    await enterEditor();
    expect(tester.getSize(bar).height,kToolbarHeight);
    expect(calls,stable);
    expect(calls.where((m)=>['setting','render','draft','saveProject'].contains(m)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
