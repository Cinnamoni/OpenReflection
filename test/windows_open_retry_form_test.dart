// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final language in ['en','ar'])for(final failure in ['picker','source','project']){
    testWidgets('Windows $failure recovery has bounded feedback and explicit retry ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      const wide=Size(1280,850);
      f.size(tester,wide);
      f.mock(code:language,animationMode:'Full',
        photoPickFailure:failure=='picker'?'throw':null,
        photoSourceFailure:failure=='source'?'invalid':null,
        projectReadFailure:failure=='project'?'throw':null);
      Finder by(String key)=>find.byKey(ValueKey(key));
      final form=by('windows-form-dialog'),detail=by('windows-open-retry-detail'),
        cancel=by('windows-open-retry-cancel'),retry=by('windows-open-retry-confirm');
      int calls(String method)=>f.calls.where((c)=>c.method==method).length;
      final entry=failure=='project'?by('home-open-project-a'):by('windows-home-drop');
      final request=failure=='picker'?'pick':failure=='source'?'source':'openProject';
      final message=failure=='picker'?'Try choosing the photo again. Your library has not changed.':
        failure=='source'?'Try loading the selected image again. Your library has not changed.':
          'Try opening this saved project again. Your library has not changed.';
      Future<void> show(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
      }
      try{
        app.main();await tester.pumpAndSettle();
        await show(entry);await tester.tap(entry);await tester.pumpAndSettle();
        expect(form,findsOneWidget);
        expect(find.descendant(of:form,matching:find.text(app.tr(
          failure=='project'?'Could not open project':'Could not open photo'))),findsOneWidget);
        expect(tester.widget<Text>(detail).data,app.tr(message));
        expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
        expect(calls(request),1);
        expect(calls('render'),0);expect(calls('saveProject'),0);
        tester.view.physicalSize=const Size(460,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        for(final target in [detail,cancel,retry])await show(target);
        expect(tester.takeException(),isNull);
        expect(calls(request),1,reason:'No retry is allowed during resize or focus');
        final route=ModalRoute.of(tester.element(form))!;
        bool dismissed=false;
        route.completed.then((_)=>dismissed=true);
        if(failure=='picker'){
          // Escape is a cancellation, not a second native file-picker request.
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(dismissed,isTrue);expect(form,findsNothing);expect(calls('pick'),1);
          expect(calls('source'),0);expect(calls('render'),0);expect(calls('saveProject'),0);
          tester.view.physicalSize=wide;tester.platformDispatcher.textScaleFactorTestValue=1;
          await tester.pumpAndSettle();
          expect(by('home-open-project-a'),findsOneWidget);
          await show(entry);await tester.tap(entry);await tester.pumpAndSettle();
          expect(calls('pick'),2,reason:'The next explicit choice can open normally');
        }else{
          await tester.tap(retry);await tester.pump();
          for(int i=0;i<40&&!dismissed;i++){
            expect(calls(request),1,reason:'Wait for the error form to exit before retrying');
            await tester.pump(const Duration(milliseconds:10));
          }
          tester.view.physicalSize=wide;tester.platformDispatcher.textScaleFactorTestValue=1;
          await tester.pumpAndSettle();
          expect(dismissed,isTrue);expect(calls(request),2);
          if(failure=='source')expect(calls('pick'),1,reason:'Read the selected source again, not another picker');
          if(failure=='project')expect(f.calls.where((c)=>c.method=='openProject').map((c)=>c.arguments),['a','a']);
        }
        expect(form,findsNothing);
        expect(find.text(app.tr('Done')),findsWidgets);
        expect(calls('render'),greaterThan(0));
        expect(f.calls.where((c)=>['removeProject','libraryTrash','projectTags'].contains(c.method)),isEmpty);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
      }
    });
  }
}
