// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])
    testWidgets('Windows context Help keeps a readable comparison without changing the edit ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng();Map last={};int renders=0,saves=0,previews=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
          case 'projects':case 'list':case 'smartImage':return [];
          case 'pick':return true;
          case 'saveProject':saves++;return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return png;
          case 'optionPreview':previews++;return png;
          case 'draft':return {'texture':300};
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Finder by(String key)=>find.byKey(ValueKey(key));
      Future<void> tap(Finder target,{int buttons=kPrimaryButton})async{
        await tester.ensureVisible(target.last);await tester.pumpAndSettle();
        expect(target.last.hitTestable(),findsOneWidget);
        await tester.tap(target.last,buttons:buttons);await tester.pumpAndSettle();
      }
      await tap(by('home-choose-photo'));
      await tap(by('windows-section-Adjust'));
      await tap(find.byTooltip('${app.tr('Brightness')} +1'));
      expect(last['Brightness'],1);
      final before=Map.of(last),count=renders,saved=saves;
      Future<void> help()async{
        await tap(by('windows-label-Brightness'),buttons:kSecondaryMouseButton);
        await tap(find.widgetWithText(PopupMenuItem<String>,app.tr('Help')));
      }
      await help();
      final dialog=by('windows-form-dialog'),paired=by('windows-context-help-paired');
      final stacked=by('windows-context-help-stacked');
      final first=by('windows-context-help-preview-0'),second=by('windows-context-help-preview-1');
      final close=by('windows-context-help-close');
      expect(dialog,findsOneWidget);expect(paired,findsOneWidget);
      expect(find.descendant(of:first,matching:find.text(app.tr('Default'))),findsOneWidget);
      expect(find.descendant(of:second,matching:find.text(app.tr('Current'))),findsOneWidget);
      final a=tester.getRect(first),b=tester.getRect(second);
      expect(a.top,closeTo(b.top,1));expect(a.width,closeTo(b.width,1));
      expect(language=='ar'?a.left-b.right:b.left-a.right,closeTo(8,1));
      expect(find.descendant(of:paired,matching:find.byType(Image)),findsNWidgets(2));
      final requests=previews;
      tester.view.physicalSize=const Size(560,420);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      expect(stacked,findsOneWidget);expect(paired,findsNothing);
      expect(tester.getRect(second).top-tester.getRect(first).bottom,closeTo(16,1));
      await tester.ensureVisible(second);await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
      expect(previews,requests);
      await tap(close);
      expect(dialog,findsNothing);
      expect(last,before);expect(renders,count);expect(saves,saved);
      tester.view.physicalSize=const Size(1440,900);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      await help();expect(paired,findsOneWidget);
      expect(previews,requests,reason:'Successful comparison previews are reused');
      await tap(close);
      expect(last,before);expect(renders,count);expect(saves,saved);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
