// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (language,mode,throws) in [('en','Full',false),('ar','Off',true)]){
    testWidgets('Windows Home saved photo recovery retains the shelf ($language, $mode)',(tester)async{
      const wide=Size(1280,850);
      f.size(tester,wide);
      addTearDown(()=>app.selectAppLanguage('en'));
      f.mock(code:language,animationMode:mode,failedSavedReads:2,throwSavedRead:throws);
      Finder by(String key)=>find.byKey(ValueKey(key));
      final form=by('windows-form-dialog'),detail=by('windows-open-retry-detail'),
        cancel=by('windows-open-retry-cancel'),retry=by('windows-open-retry-confirm');
      final photo=by('home-saved-photo-a.e13');
      int calls(String method)=>f.calls.where((c)=>c.method==method).length;
      Future<void> show(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
      }
      Future<void> openFailure()async{
        await show(photo);await tester.tap(photo);await tester.pumpAndSettle();
        expect(form,findsOneWidget);
        expect(tester.widget<Text>(detail).data,app.tr('Try opening this saved photo again.'));
        expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
        expect(find.byType(app.Review),findsNothing);
      }
      try{
        app.main();await tester.pumpAndSettle();
        await tester.tap(by('home-favourites'));await tester.pumpAndSettle();
        final lists=calls('list');
        await openFailure();
        tester.view.physicalSize=const Size(460,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        for(final target in [detail,cancel,retry])await show(target);
        expect(calls('saved'),1);
        expect(tester.takeException(),isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
        expect(form,findsNothing);expect(calls('saved'),1);
        tester.view.physicalSize=wide;tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
        final thumbs=calls('thumb');
        await openFailure();
        expect(calls('saved'),2);
        final route=ModalRoute.of(tester.element(form))!;
        expect(route.transitionDuration==Duration.zero,mode=='Off');
        bool dismissed=false;
        route.completed.then((_)=>dismissed=true);
        await tester.tap(retry);await tester.pump();
        for(int i=0;i<40&&!dismissed;i++){
          expect(calls('saved'),2,reason:'Do not read the photo until the error form has exited');
          await tester.pump(const Duration(milliseconds:10));
        }
        await f.settleSavedReview(tester);
        expect(dismissed,isTrue);
        expect(form,findsNothing);
        expect(f.calls.where((c)=>c.method=='saved').map((c)=>c.arguments),
          List.filled(3,{'name':'a.e13','stars':true}));
        final back=find.descendant(of:find.byType(app.Review),matching:find.byType(BackButton));
        expect(back.hitTestable(),findsOneWidget);
        await tester.tap(back);await tester.pumpAndSettle();
        expect(photo,findsOneWidget);expect(calls('list'),lists);expect(calls('thumb'),thumbs);
        expect(f.calls.where((c)=>['remove','libraryTrash','projectTags','saveProject','render'].contains(c.method)),isEmpty);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());app.selectAppLanguage('en');
      }
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
