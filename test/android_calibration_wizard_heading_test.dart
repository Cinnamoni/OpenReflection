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
      'Guided calibration keeps its enlarged title and safe actions ($code)',(tester)async{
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
        'appearance':'Dark','languageCode':code,'animationMode':'Off','banks':[]};
      if(call.method=='setting')return true;
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,
        child:child!),home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    final category=find.byKey(const ValueKey('settings-category-camera'));
    await tester.ensureVisible(category);await tester.pumpAndSettle();
    await tester.tap(category);await tester.pumpAndSettle();
    final start=find.text(app.tr('Start calibration wizard'));
    await tester.ensureVisible(start);await tester.pumpAndSettle();
    await tester.tap(start);await tester.pumpAndSettle();
    final bar=find.byType(AppBar);
    final heading=app.tr('Camera calibration');
    final title=find.descendant(of:bar,matching:find.text(heading));
    final back=find.descendant(of:bar,matching:find.byType(BackButton));
    final restart=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==app.tr('Restart calibration'));
    final next=find.ancestor(of:find.text(app.tr('Continue')),matching:find.byWidgetPredicate((w)=>w is FilledButton));
    expect(title,findsOneWidget);
    expect(restart,findsOneWidget);
    expect(next,findsOneWidget);
    expect(tester.getSize(bar).height,kToolbarHeight);
    final stable=List<String>.of(calls);
    const inset=FakeViewPadding(left:18,top:32,right:10,bottom:24);
    tester.view.physicalSize=const Size(320,780);
    tester.view.padding=inset;tester.view.viewPadding=inset;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    final paragraph=tester.renderObject<RenderParagraph>(title);
    final bounds=tester.getRect(title),toolbar=tester.getRect(bar);
    expect(paragraph.textScaler.scale(20),closeTo(40,.01));
    expect(paragraph.didExceedMaxLines,isFalse);
    // Flutter includes unpainted trailing spaces in full-selection boxes:
    // at a word wrap their advance can extend beyond the paragraph even
    // when every visible glyph is inside it. Measure all non-space runs.
    final glyphs=[
      for(final word in RegExp(r'\S+').allMatches(heading))
        ...paragraph.getBoxesForSelection(TextSelection(baseOffset:word.start,extentOffset:word.end)),
    ];
    expect(glyphs,isNotEmpty);
    print('Calibration $code title=$bounds toolbar=$toolbar glyphs=$glyphs');
    for(final box in glyphs){
      expect(box.left,greaterThanOrEqualTo(-.5));
      expect(box.right,lessThanOrEqualTo(bounds.width+.5));
      expect(box.top,greaterThanOrEqualTo(-.5));
      expect(box.bottom,lessThanOrEqualTo(bounds.height+.5));
    }
    expect(toolbar.height,greaterThan(kToolbarHeight+inset.top));
    for(final control in [back,restart]){
      final target=tester.getRect(control);
      print('Calibration $code control=$target');
      expect(control.hitTestable(),findsOneWidget);
      expect(target.width,greaterThanOrEqualTo(48));
      expect(target.height,greaterThanOrEqualTo(48));
      expect(target.overlaps(bounds),isFalse);
      expect(target.top,greaterThanOrEqualTo(inset.top));
      expect(target.left,greaterThanOrEqualTo(inset.left));
      expect(target.right,lessThanOrEqualTo(320-inset.right));
    }
    expect(bounds.left,greaterThanOrEqualTo(inset.left));
    expect(bounds.right,lessThanOrEqualTo(320-inset.right));
    expect(bounds.top,greaterThanOrEqualTo(inset.top));
    expect(bounds.bottom,lessThanOrEqualTo(toolbar.bottom));
    expect(next.hitTestable(),findsOneWidget);
    expect(tester.getRect(next).height,greaterThanOrEqualTo(52));
    expect(tester.getRect(next).bottom,lessThanOrEqualTo(780-inset.bottom));
    expect(Directionality.of(tester.element(title)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
    expect(calls,stable);
    // The existing pending progress indicator continues behind this
    // confirmation; settle its finite route transition, not the spinner.
    await tester.tap(restart);await tester.pump();
    await tester.pump(const Duration(milliseconds:350));
    expect(find.byType(AlertDialog),findsOneWidget);
    final cancel=find.text(app.tr('Cancel'));
    expect(cancel.hitTestable(),findsOneWidget);
    await tester.tap(cancel);await tester.pumpAndSettle();
    expect(title,findsOneWidget);
    expect(calls,stable,reason:'Cancellation must not alter measured colours or the draft.');
    expect(tester.takeException(),isNull);
    await tester.tap(back);await tester.pumpAndSettle();
    expect(start,findsOneWidget);
    expect(calls.where((m)=>['calibrationDraft','apply','applyProfessional','chart','camera',
      'sample','panelSave','render','draft','saveProject'].contains(m)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
