// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final language in ['en','ar']){
    testWidgets('Windows history naming is keyboard reachable and stays session-only ($language)',(tester)async{
      const wide=Size(1440,960);
      f.size(tester,wide);
      f.mock(code:language,animationMode:'Off',proEdit:true);
      addTearDown(()=>app.selectAppLanguage('en'));
      Finder by(String key)=>find.byKey(ValueKey(key));
      final form=by('windows-form-dialog'),field=by('windows-metadata-name'),
        cancel=by('windows-metadata-cancel'),save=by('windows-metadata-save');
      final past=by('windows-history-stage-0'),name=by('windows-history-name-0'),
        current=by('windows-history-stage-1');
      Finder editable()=>find.descendant(of:field,matching:find.byType(EditableText));
      TextEditingController controller()=>tester.widget<EditableText>(editable()).controller;
      String title(Finder row)=>(tester.widget<ListTile>(row).title! as Text).data!;
      int calls(String method)=>f.calls.where((c)=>c.method==method).length;
      Map recipe()=>Map.of(f.calls.lastWhere((c)=>c.method=='render').arguments as Map);
      Future<void> show(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
      }
      Future<void> tap(Finder target)async{
        await show(target);await tester.tap(target);await tester.pumpAndSettle();
      }
      Future<void> open(String initial)async{
        await tap(name);
        expect(form,findsOneWidget);
        expect(controller().text,initial);
        expect(controller().selection,TextSelection(baseOffset:0,extentOffset:initial.length));
        expect(tester.widget<EditableText>(editable()).focusNode.hasFocus,isTrue);
        expect(find.descendant(of:field,matching:find.text(app.tr('Name'))),findsOneWidget);
      }
      try{
        app.main();await tester.pumpAndSettle();
        await tap(by('home-choose-photo'));
        final initial=recipe();
        await tap(by('windows-section-Adjust'));
        await tap(find.byTooltip('${app.tr('Brightness')} +1'));
        final edited=recipe();
        await tap(by('windows-history-toggle'));
        await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
        final renders=calls('render'),writes=calls('saveProject');
        expect(tester.widget<ListTile>(current).selected,isTrue);
        final original=title(past);
        expect(tester.widget<IconButton>(name).tooltip,app.tr('Name this history step (this session)'));
        await open('');
        await tester.enterText(editable(),'Cancelled label');await tester.pumpAndSettle();
        tester.view.physicalSize=const Size(460,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        for(final target in [field,cancel,save])await show(target);
        expect(tester.takeException(),isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
        expect(form,findsNothing);
        tester.view.physicalSize=wide;tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
        expect(title(past),original);
        await open('');
        await tester.enterText(editable(),'  First proof  ');
        await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();
        expect(form,findsNothing);expect(title(past),'First proof');
        expect(tester.widget<ListTile>(current).selected,isTrue);
        await open('First proof');
        await tester.enterText(editable(),'');await tester.pumpAndSettle();
        await tap(save);
        expect(title(past),original);
        expect(recipe(),edited);expect(calls('render'),renders);expect(calls('saveProject'),writes);
        await tap(by('windows-history-undo'));expect(recipe(),initial);
        await tap(by('windows-history-latest'));expect(recipe(),edited);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());app.selectAppLanguage('en');
      }
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
