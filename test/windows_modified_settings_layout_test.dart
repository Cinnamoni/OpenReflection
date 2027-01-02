// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  final windows=TargetPlatformVariant.only(TargetPlatform.windows);
  for(final language in ['en','ar'])testWidgets('Windows modified settings align value and reset columns without changing the edit ($language)',(tester)async{
    fixture.size(tester,const Size(1440,960));
    fixture.mock(code:language,animationMode:'Off',proEdit:true);
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.byKey(const ValueKey('windows-section-Adjust')));
    await tap(find.byTooltip('${app.tr('Brightness')} +1'));
    await tap(find.byTooltip('${app.tr('Contrast')} +1'));
    Map recipe()=>Map.of(fixture.calls.lastWhere((c)=>c.method=='render').arguments as Map);
    final edited=recipe(),renders=fixture.calls.where((c)=>c.method=='render').length;
    final modified=find.byKey(const ValueKey('windows-modified-only'));
    await tap(modified);
    Finder row(String k)=>find.byKey(ValueKey('windows-modified-row-$k'));
    Finder amount(String k)=>find.byKey(ValueKey('windows-modified-value-$k'));
    Finder slot(String k)=>find.byKey(ValueKey('windows-modified-slot-$k'));
    Finder reset(String k)=>find.byKey(ValueKey('windows-modified-reset-$k'));
    void aligned(){
      final a=tester.getRect(slot('Brightness')),b=tester.getRect(slot('Contrast'));
      expect(a.size,b.size);expect(a.left,b.left);
      expect(a.width,anyOf(30,38));
      for(final field in ['Brightness','Contrast']){
        final value=tester.getRect(amount(field)),button=tester.getRect(slot(field));
        expect(language=='ar'?value.left-button.right:button.left-value.right,greaterThanOrEqualTo(8));
        expect(tester.getRect(row(field)).contains(button.center),isTrue);
        final before=find.byKey(ValueKey('windows-modified-default-$field'));
        final current=find.byKey(ValueKey('windows-modified-current-$field'));
        expect(tester.widget<Text>(before).data,app.editorDefaults(1)[field].toString());
        expect(tester.widget<Text>(current).data,edited[field].toString());
        expect(tester.widget<Text>(before).textDirection,TextDirection.ltr);
        expect(tester.widget<Text>(current).textDirection,TextDirection.ltr);
        expect(find.descendant(of:amount(field),matching:find.text(app.tr('Default'))),findsOneWidget);
        expect(find.descendant(of:amount(field),matching:find.text(app.tr('Current'))),findsOneWidget);
        final originalRect=tester.getRect(before),currentRect=tester.getRect(current);
        expect(value.contains(originalRect.center),isTrue);
        expect(value.contains(currentRect.center),isTrue);
        if((originalRect.top-currentRect.top).abs()<1){
          expect(language=='ar'?originalRect.left-currentRect.right:currentRect.left-originalRect.right,
            greaterThanOrEqualTo(8));
        }else{
          expect(currentRect.top,greaterThan(originalRect.bottom));
        }
        expect(tester.widget<IconButton>(reset(field)).onPressed,isNotNull);
      }
    }
    aligned();
    expect(recipe(),edited);expect(fixture.calls.where((c)=>c.method=='render').length,renders);
    tester.platformDispatcher.textScaleFactorTestValue=1.25;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize=const Size(1300,820);
    await tester.pumpAndSettle();
    aligned();expect(tester.takeException(),isNull);
    expect(recipe(),edited);expect(fixture.calls.where((c)=>c.method=='render').length,renders);
    tester.platformDispatcher.textScaleFactorTestValue=1;
    tester.view.physicalSize=const Size(1440,960);
    await tester.pumpAndSettle();
    await tap(reset('Brightness'));
    expect(row('Brightness'),findsNothing);expect(row('Contrast'),findsOneWidget);
    final after=recipe();
    expect(after['Brightness'],app.editorDefaults(1)['Brightness']);
    for(final key in app.editorDefaults(1).keys){
      if(key!='Brightness'&&edited.containsKey(key))expect(after[key],edited[key],reason:'Preserve $key');
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:windows);
}
