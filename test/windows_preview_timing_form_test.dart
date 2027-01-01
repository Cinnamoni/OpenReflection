// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final language in ['en','ar'])testWidgets(
    'Windows preview timing keeps a selectable, readable complete report ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      f.size(tester,const Size(1280,900));
      final draft=Completer<Map?>()..complete({'texture':22,'width':300,
        'resize':'cached','prepared':true,'processing':12,'display':3});
      final render=Completer<Map?>()..complete({'texture':33,'thumb':f.png,'width':1200,
        'resize':'10 ms','processing':31,'display':4});
      f.mock(code:language,animationMode:'Off',draftReply:draft,renderReply:render);
      Finder by(String key)=>find.byKey(ValueKey(key));
      final form=by('windows-form-dialog'),report=by('windows-preview-timing-report'),
        close=by('windows-preview-timing-close');
      int calls(String method)=>f.calls.where((c)=>c.method==method).length;
      String text()=>tester.widget<SelectableText>(report).textSpan!.toPlainText();
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      try{
        app.main();await tester.pumpAndSettle();await tap(by('home-choose-photo'));
        final auto=by('windows-run-auto');
        await tester.ensureVisible(auto);await tester.pumpAndSettle();
        expect(auto.hitTestable(),findsOneWidget);
        final renders=calls('render'),drafts=calls('draft'),scored=calls('scorePreview'),smart=calls('smartImage');
        expect(renders,greaterThan(0));
        debugPrint('Timing fixture before opening: renders=$renders drafts=$drafts scored=$scored auto=$smart');
        final gesture=await tester.startGesture(tester.getCenter(auto));
        await tester.pump(const Duration(milliseconds:200));
        debugPrint('Timing fixture 200ms: auto=${calls('smartImage')}');
        await tester.pump(const Duration(milliseconds:350));
        debugPrint('Timing fixture held: auto=${calls('smartImage')}');
        await gesture.up();await tester.pumpAndSettle();
        expect(form,findsOneWidget);expect(report,findsOneWidget);
        expect(calls('smartImage'),smart,reason:'Opening timing must not start Auto');
        final original=text();
        expect(original,startsWith(app.tr('Last completed requests, including queue time. Screen refresh is excluded.')));
        expect(original,contains('\n\n${app.tr('Draft')}\n'));
        expect(original,contains('\n\n${app.tr('Final')}\n1200 px wide'));
        expect(original,contains('Processing 31 ms · Output 4 ms'));
        final span=tester.widget<SelectableText>(report).textSpan!;
        final headings=span.children!.whereType<TextSpan>().expand((s)=>s.children??const <InlineSpan>[])
          .whereType<TextSpan>().where((s)=>s.style!=null).map((s)=>s.text).toList();
        expect(headings,containsAll([app.tr('Draft'),app.tr('Final')]));
        expect(tester.widget<TextButton>(close).autofocus,isTrue);
        tester.view.physicalSize=const Size(460,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        expect(text(),original,reason:'Resizing must not alter any diagnostic data');
        await tester.ensureVisible(report);await tester.pumpAndSettle();
        expect(tester.getRect(report).overlaps(tester.getRect(form)),isTrue);
        expect(tester.takeException(),isNull);
        await tap(close);
        expect(form,findsNothing);
        expect(calls('render'),renders);expect(calls('draft'),drafts);
        expect(calls('scorePreview'),scored);expect(calls('smartImage'),smart,
          reason:'Closing or resizing timing must not start Auto');
        tester.view.physicalSize=const Size(1280,900);
        tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
        expect(auto,findsOneWidget);expect(tester.takeException(),isNull);
        await tap(auto);
        expect(calls('smartImage'),smart+1,reason:'An explicit Auto click after closing still works');
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
      }
    });
}
