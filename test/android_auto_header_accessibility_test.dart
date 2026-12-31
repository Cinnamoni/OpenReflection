// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  for(final language in ['ja','ar']){
    testWidgets('Android Auto fits its translated label and keeps its touch target ($language)',(tester)async{
      fixture.size(tester,const Size(393,851));
      fixture.mock(code:language,recent:false,saved:false,animationMode:'Off');
      addTearDown(()=>app.selectAppLanguage('en'));
      app.main();await tester.pumpAndSettle();
      final choose=find.byKey(const ValueKey('home-choose-photo'));
      await tester.ensureVisible(choose);
      await tester.tap(choose);await tester.pumpAndSettle();
      final button=find.byKey(const ValueKey('android-editor-auto'));
      final label=app.tr('Auto');
      expect(app.currentLanguage.code,language);
      expect(label,isNot('Auto'));
      final visibleLabel=find.descendant(of:button,matching:find.text(label));
      void checkTarget(){
        expect(button.hitTestable(),findsOneWidget);
        final rect=tester.getRect(button);
        expect(rect.height,greaterThanOrEqualTo(48));
        expect(rect.width,greaterThanOrEqualTo(48));
        expect(tester.widget<TextButton>(button).onPressed,isNotNull);
      }
      void checkLabel(){
        if(visibleLabel.evaluate().isEmpty){
          expect(find.ancestor(of:button,matching:find.byTooltip(label)),findsOneWidget);
        }else{
          expect(visibleLabel,findsOneWidget);
          expect(tester.renderObject<RenderParagraph>(visibleLabel).didExceedMaxLines,isFalse);
        }
      }
      checkTarget();checkLabel();
      // pumpAndSettle advances animations but can finish before the
      // existing 320 ms deferred project save (and 750 ms suggestions timer).
      // Capture the stable post-open baseline, not an in-flight normal save.
      await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
      List<String> proofCalls()=>fixture.calls.where((c)=>
        ['render','draft','saveProject','refreshProof'].contains(c.method)).map((c)=>c.method).toList();
      final initialCalls=proofCalls();
      expect(fixture.calls.where((c)=>c.method=='render'),isNotEmpty);
      final semantics=tester.ensureSemantics();
      try{
        tester.view.physicalSize=const Size(320,780);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        checkTarget();checkLabel();
        if(language=='ja'){
          expect(visibleLabel,findsNothing);
          expect(find.ancestor(of:button,matching:find.byTooltip(label)),findsOneWidget);
        }
        final actionSemantics=tester.getSemantics(button).getSemanticsData();
        expect(actionSemantics.label,label);
        expect(actionSemantics.hasAction(SemanticsAction.tap),isTrue);
        expect(Directionality.of(tester.element(button)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        tester.view.physicalSize=const Size(393,851);
        tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
        checkTarget();checkLabel();
        await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
        expect(proofCalls(),initialCalls);
        expect(tester.takeException(),isNull);
      }finally{semantics.dispose();}
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
