// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown((){
    messenger.setMockMethodCallHandler(app.bridge,null);
    app.selectAppLanguage('en');
  });
  const cases=[
    ('ar','؜−١٢','١٢٫٥','٩٩٩',-12),
    ('ar','-۱۲','۱۲٫۵','۹۹۹',-12),
    ('hi','-१२','१२.५','९९९',-12),
    ('ja','－１２','１２．５','９９９',-12),
  ];
  for(final (locale,entered,decimal,outOfRange,expected) in cases){
    testWidgets('Exact editor values accept localized whole numbers ($locale: $entered)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      Map last={};int renders=0;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {
            'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':[
              'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':locale,
            'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
            'projectTags':'{}',
          };
          case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}','proEdit':true};
          case 'projects':return [];
          case 'pick':return true;
          case 'source':return [11,800,1000,1];
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
          case 'draft':return {'texture':22};
          case 'snapshot':return png;
          case 'saveProject':return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      expect(app.currentLanguage.code,locale);
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text(app.tr('Adjust')));
      final field=find.byType(TextFormField);
      final value=find.byTooltip('${app.tr('Brightness')} · ${app.tr('Enter value')}');
      final before=Map.of(last),count=renders;
      await tap(value);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
      expect(field,findsOneWidget);
      final apply=find.widgetWithText(FilledButton,app.tr('Apply'));
      for(final invalid in [decimal,outOfRange,'0x10']){
        await tester.enterText(field,invalid);
        await tap(apply);
        expect(field,findsOneWidget);
        expect(find.text(app.tr('Enter a whole number in range')),findsOneWidget);
        expect(last,before);expect(renders,count);
      }
      await tester.enterText(field,entered);
      await tap(apply);
      expect(field,findsNothing,reason:'Whole numbers entered through local keyboards should be accepted');
      expect(last['Brightness'],expected);expect(renders,count+1);
      for(final e in before.entries)if(e.key!='Brightness')expect(last[e.key],e.value);
      await tap(find.byTooltip(app.tr('Undo')));
      expect(last,before);expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
