// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (language,starred) in [('en',false),('ar',true)]){
    testWidgets('Windows Home removal identifies the exact project and waits for confirmation ($language)',(tester)async{
      const wide=Size(1280,850);
      f.size(tester,wide);
      const projectName='Long landscape study – first proof';
      f.mock(code:language,animationMode:'Full',removeProjectSucceeds:true,
        customTags:{'a':{'name':projectName,if(starred)'star':true}});
      addTearDown(()=>app.selectAppLanguage('en'));
      Finder by(String key)=>find.byKey(ValueKey(key));
      final form=by('windows-form-dialog'),name=by('windows-home-delete-name'),
        detail=by('windows-home-delete-detail'),cancel=by('windows-home-delete-cancel'),
        remove=by('windows-home-delete-confirm'),menu=by('home-project-actions-a');
      int calls(String method)=>f.calls.where((c)=>c.method==method).length;
      Future<void> show(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
      }
      Future<void> tap(Finder target)async{
        await show(target);await tester.tap(target);await tester.pumpAndSettle();
      }
      Future<void> open()async{
        await tap(menu);
        await tap(find.text(app.tr('Delete')));
        expect(form,findsOneWidget);
        expect(tester.widget<Text>(name).data,projectName);
        expect(tester.widget<Text>(detail).data,app.tr(starred?
          'This includes favourite projects. Saved images remain available.':
          'The photo in your gallery stays unchanged.'));
        expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
        expect(calls('removeProject'),0);expect(calls('projectTags'),0);
      }
      try{
        app.main();await tester.pumpAndSettle();
        await open();
        tester.view.physicalSize=const Size(460,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        for(final target in [name,detail,cancel,remove])await show(target);
        expect(tester.takeException(),isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
        expect(form,findsNothing);expect(calls('removeProject'),0);expect(calls('projectTags'),0);
        tester.view.physicalSize=wide;tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
        expect(by('home-open-project-a'),findsOneWidget);
        expect(by('home-open-project-b'),findsOneWidget);
        await open();
        final route=ModalRoute.of(tester.element(form))!;
        bool dismissed=false;
        route.completed.then((_)=>dismissed=true);
        await tester.tap(remove);await tester.pump();
        for(int i=0;i<40&&!dismissed;i++){
          expect(calls('removeProject'),0,reason:'No deletion while confirmation exits');
          await tester.pump(const Duration(milliseconds:10));
        }
        await tester.pumpAndSettle();
        expect(dismissed,isTrue);expect(form,findsNothing);
        expect(f.calls.where((c)=>c.method=='removeProject').map((c)=>c.arguments),['a']);
        expect(by('home-open-project-a'),findsNothing);
        expect(by('home-open-project-b'),findsOneWidget);
        expect(f.calls.where((c)=>['render','saveProject','remove','libraryPurge'].contains(c.method)),isEmpty);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());app.selectAppLanguage('en');
      }
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
