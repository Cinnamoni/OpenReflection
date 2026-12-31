// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final language in ['en','ar'])testWidgets('Windows Library filter form keeps live choices and actions reachable ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    f.size(tester,const Size(1280,800));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final calls=<String>[];
    final album='Field studies – summer light and botanical drawings';
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
        case 'projects':case 'list':return [];
        case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
          {'kind':'sent','id':'a','date':1700000000000,'hash':'a','size':100,'album':album},
          {'kind':'sent','id':'b','date':1700000000001,'hash':'b','size':100,'album':'Night scenes'},
        ]});
        case 'thumb':return f.png;
        case 'libraryBrowse':return true;
      }
      return null;
    });
    app.selectAppLanguage(language);
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('windows-home-library')));
    await tap(find.byKey(const ValueKey('home-sent')));
    final a=find.byKey(const ValueKey('record-sent/a')),b=find.byKey(const ValueKey('record-sent/b'));
    expect(a,findsOneWidget);expect(b,findsOneWidget);
    final entry=find.byTooltip(app.tr('Sort and filter'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final name=find.byKey(const ValueKey('library-order-Name'));
    final recent=find.byKey(const ValueKey('library-order-Recent'));
    final field=find.byKey(ValueKey('library-filter-Album:$album'));
    final done=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Done')));
    final clear=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Clear filters')));
    Future<void> open()async{
      await tap(entry);expect(dialog,findsOneWidget);
      expect(find.descendant(of:dialog,matching:find.text(app.tr('Sort order'))),findsOneWidget);
    }
    calls.clear();
    await open();await tap(name);await tap(field);
    tester.view.physicalSize=const Size(500,370);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tap(done);
    tester.view.physicalSize=const Size(1280,800);tester.platformDispatcher.textScaleFactorTestValue=1;
    await tester.pumpAndSettle();
    expect(a,findsOneWidget);expect(b,findsNothing);
    await open();
    expect(tester.widget<ChoiceChip>(name).selected,isTrue);
    expect(tester.widget<FilterChip>(field).selected,isTrue);
    tester.view.physicalSize=const Size(500,370);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tap(clear);
    tester.view.physicalSize=const Size(1280,800);tester.platformDispatcher.textScaleFactorTestValue=1;
    await tester.pumpAndSettle();expect(a,findsOneWidget);expect(b,findsOneWidget);
    await open();
    expect(tester.widget<ChoiceChip>(recent).selected,isTrue);
    expect(tester.widget<FilterChip>(field).selected,isFalse);
    await tap(done);
    expect(calls.where((c)=>['render','draft','saveProject','libraryEdit','libraryPin','libraryAlbum','libraryTrash','libraryReview','libraryProof'].contains(c)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
