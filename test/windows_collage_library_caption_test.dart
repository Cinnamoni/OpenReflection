// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadLanguagePacks);
  for(final language in ['en','ar']){
    testWidgets('Windows collage source captions align and retain long names ($language)',(tester)async{
      tester.view.physicalSize=const Size(1440,900);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(()=>app.selectAppLanguage('en'));
      app.selectAppLanguage(language);
      final direction=language=='ar'?TextDirection.rtl:TextDirection.ltr;
      final long=language=='ar'?'دراسة طويلة للزهور في ضوء المساء بجانب البحيرة':'Botanical study beside the lake in evening light';
      final short=language=='ar'?'البحر':'Sea';
      final png=onePixelPng();
      final writes=<String>[];
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'libraryIndex':return jsonEncode({'tags':{'a':{'name':long},'b':{'name':short}},'photos':[]});
          case 'projects':return [['a',2000,png],['b',1000,png]];
          case 'projectThumb':case 'thumb':return png;
          case 'libraryProof':case 'collageKeep':case 'design':case 'render':case 'saveProject':
            writes.add(call.method);return null;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      Finder by(String id)=>find.byKey(ValueKey(id));
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
      }
      try{
        await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
          builder:(_,child)=>Directionality(textDirection:direction,child:child!),
          home:const app.LayoutEditor(conserveMotion:true)));
        await tester.pumpAndSettle();
        await tap(by('collage-library'));
        final a=by('collage-source-project-a'),b=by('collage-source-project-b');
        final aName=find.descendant(of:a,matching:find.text(long));
        final bName=find.descendant(of:b,matching:find.text(short));
        final aKind=find.descendant(of:a,matching:find.text(app.tr('Projects')));
        final bKind=find.descendant(of:b,matching:find.text(app.tr('Projects')));
        final confirm=by('collage-library-confirm');
        expect(Directionality.of(tester.element(a)),direction);
        void assertCaptions(){
          expect(tester.widget<Text>(aName).maxLines,2);
          expect(tester.widget<Text>(bName).maxLines,2);
          expect(find.descendant(of:a,matching:find.byTooltip(long)),findsOneWidget);
          expect(tester.getRect(aName).top,closeTo(tester.getRect(bName).top,1));
          expect(tester.getRect(aName).height,closeTo(tester.getRect(bName).height,1));
          expect(tester.getRect(aKind).top,closeTo(tester.getRect(bKind).top,1));
          for(final (tile,title,kind) in [(a,aName,aKind),(b,bName,bKind)]){
            final r=tester.getRect(tile),t=tester.getRect(title),k=tester.getRect(kind);
            expect(t.top,greaterThan(r.top+48),reason:'Preserve space for the actual artwork');
            expect(t.left,greaterThanOrEqualTo(r.left));
            expect(t.right,lessThanOrEqualTo(r.right));
            expect(k.top,greaterThan(t.bottom));
            expect(k.bottom,lessThanOrEqualTo(r.bottom));
          }
          expect(tester.takeException(),isNull);
        }
        assertCaptions();
        await tap(a);expect(tester.widget<FilledButton>(confirm).onPressed,isNull);
        tester.view.physicalSize=const Size(560,550);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        assertCaptions();
        final before=tester.getRect(aName);
        await tap(b);
        expect(tester.getRect(aName),before);
        expect(tester.widget<Semantics>(a).properties.value,'1');
        expect(tester.widget<Semantics>(b).properties.value,'2');
        expect(tester.widget<FilledButton>(confirm).onPressed,isNotNull);
        expect(confirm.hitTestable(),findsOneWidget);
        expect(writes,isEmpty);
        await tester.pageBack();await tester.pumpAndSettle();
        expect(by('collage-library'),findsOneWidget);
        expect(writes,isEmpty);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());app.selectAppLanguage('en');
      }
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
