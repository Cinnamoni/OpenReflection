// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final language in ['en','ar'])
    testWidgets('Windows Variations chooser keeps full names and opens only the selected edit ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      f.size(tester,const Size(1280,800));
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const title='A long studio reference name for the second edit of the same source';
      const album='Long album name with its own identifying context';
      final tags={'p1':{'name':'First unrelated proof'},
        'p2':{'name':title,'album':album},'p3':{'name':'Current cover proof','album':'Studio'}};
      final prepared=<String>[],writes=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'languageCode':language,'projectTags':jsonEncode(tags)};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
          case 'projects':return [for(var i=1;i<=3;i++)['p$i',1700000000000+i,f.png,1048576,1]];
          case 'list':return [];
          case 'projectThumb':case 'homeOriginal':case 'thumb':return f.png;
          case 'libraryEdit':prepared.add(call.arguments as String);return jsonEncode(app.editorDefaults(1));
          case 'libraryIndex':return jsonEncode({'stacks':{},'originals':{'p2':'p3','p3':'p3'},
            'tags':tags,'trash':[],'photos':[]});
          case 'libraryStacks':case 'libraryTrash':case 'libraryAlbum':case 'saveProject':case 'render':case 'draft':
            writes.add(call.method);return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('windows-home-library')));await tester.pumpAndSettle();
      final cover=find.byKey(const ValueKey('record-project/p3'));
      final dialog=find.byKey(const ValueKey('windows-tool-dialog'));
      final row=find.byKey(const ValueKey('variation-project/p2'));
      final name=find.byKey(const ValueKey('windows-variation-name-project/p2'));
      final detail=find.byKey(const ValueKey('windows-variation-detail-project/p2'));
      final thumbnail=find.byKey(const ValueKey('windows-variation-thumb-project/p2'));
      Future<void> open()async{
        await tester.ensureVisible(cover);await tester.pumpAndSettle();
        await tester.tap(cover);await tester.pumpAndSettle();
        expect(dialog,findsOneWidget);expect(find.text(app.tr('Variations')),findsOneWidget);
      }
      await open();
      expect(row,findsOneWidget);expect(tester.widget<Text>(name).data,contains(title));
      expect(tester.widget<Text>(detail).data,contains(album));
      expect(tester.widget<Text>(name).maxLines,isNull);
      expect(tester.widget<Text>(detail).maxLines,isNull);
      expect(tester.getSize(thumbnail),const Size(64,80));
      final normalHeight=tester.getSize(row).height;
      tester.view.physicalSize=const Size(540,380);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      final list=find.byKey(const ValueKey('windows-variation-list'));
      if(row.evaluate().isEmpty)await tester.scrollUntilVisible(row,100,
        scrollable:find.descendant(of:list,matching:find.byType(Scrollable)).first);
      expect(tester.getSize(row).height,greaterThan(normalHeight));
      expect(tester.getRect(name).left,greaterThanOrEqualTo(0));
      expect(tester.getRect(name).right,lessThanOrEqualTo(540));
      expect(tester.widget<Text>(name).data,contains(title));
      expect(Directionality.of(tester.element(name)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
      expect(prepared,isEmpty);expect(writes,isEmpty);expect(tester.takeException(),isNull);
      final close=find.descendant(of:dialog,matching:find.byTooltip(app.tr('Close')));
      await tester.ensureVisible(close);await tester.pumpAndSettle();await tester.tap(close);await tester.pumpAndSettle();
      expect(dialog,findsNothing);expect(prepared,isEmpty);expect(writes,isEmpty);
      tester.view.physicalSize=const Size(1280,800);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      await open();await tester.ensureVisible(row);await tester.pumpAndSettle();
      expect(row.hitTestable(),findsOneWidget);await tester.tap(row);await tester.pumpAndSettle();
      expect(prepared,['p2']);expect(writes,isEmpty);
      expect(find.text(app.tr('Edit')),findsWidgets);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
      app.selectAppLanguage('en');
    });
}
