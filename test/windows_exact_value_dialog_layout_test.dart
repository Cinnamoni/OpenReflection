// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])
    testWidgets('Windows numeric entry uses a bounded form and preserves explicit values ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=const Size(800,760);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng();Map last={};int renders=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
          case 'projects':case 'list':case 'smartImage':return [];
          case 'pick':case 'saveProject':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return png;
          case 'draft':return {'texture':300};
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target.last);await tester.pumpAndSettle();
        expect(target.last.hitTestable(),findsOneWidget);await tester.tap(target.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text(app.tr('Adjust')));
      final entry=find.byTooltip('${app.tr('Brightness')} · ${app.tr('Enter value')}');
      final before=Map.of(last),count=renders;
      final dialog=find.byKey(const ValueKey('windows-form-dialog'));
      final field=find.byKey(const ValueKey('windows-exact-value-field'));
      final bounds=find.byKey(const ValueKey('windows-exact-value-range'));
      final def=find.byKey(const ValueKey('windows-exact-value-default'));
      final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
      final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Apply')));
      await tap(entry);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
      expect(dialog,findsOneWidget);expect(field,findsOneWidget);
      expect(tester.widget<Text>(bounds).data,'-60 – 60');
      expect(tester.widget<Text>(def).data,'0');
      expect(tester.widget<TextFormField>(field).initialValue,'0');
      final input=find.descendant(of:field,matching:find.byType(TextField));
      expect(tester.widget<TextField>(input).textDirection,TextDirection.ltr);
      expect(tester.widget<TextField>(input).decoration!.labelText,app.tr('Enter value'));
      tester.view.physicalSize=const Size(640,400);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();expect(dialog,findsOneWidget);
      await tester.ensureVisible(field);await tester.pumpAndSettle();
      expect(field.hitTestable(),findsOneWidget);
      await tester.enterText(field,'999');await tap(apply);
      expect(dialog,findsOneWidget);
      expect(find.descendant(of:field,matching:find.text(app.tr('Enter a whole number in range'))),findsOneWidget);
      expect(last,before);expect(renders,count);
      await tap(cancel);
      expect(dialog,findsNothing);expect(last,before);expect(renders,count);
      tester.view.physicalSize=const Size(800,760);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      await tap(entry);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
      await tester.enterText(field,language=='ar'?'؜−١٢':'-12');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(dialog,findsNothing);expect(last['Brightness'],-12);expect(renders,count+1);
      for(final e in before.entries)if(e.key!='Brightness')expect(last[e.key],e.value);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
