// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'profile_recipe_guidance_test.dart' show catalogue,profiles;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows catalogue recipe reflows without changing or rerendering the selected proof ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final c={...catalogue(),'languageCode':language},png=onePixelPng();
    int proofs=0,renders=0,thumbs=0;
    Map<String,num>? inspected;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return c;
        case 'settings':return {'hardware':'skipper','presets':'{}','animationMode':'Off','languageCode':language};
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'render':renders++;return {'texture':33,'thumb':png};
        case 'draft':return {'texture':30};
        case 'snapshot':return png;
        case 'optionPreview':
          final args=call.arguments as Map;
          if(args['previewWidth']==600){proofs++;inspected={for(final e in args.entries)
            if(e.key is String&&e.value is num)e.key as String:e.value as num};}
          else{thumbs++;}
          return png;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.byKey(const ValueKey('windows-browse-Profile')));
    final browser=find.byKey(const ValueKey('option-list'));
    final candidate=find.descendant(of:browser,matching:find.byKey(ValueKey(profiles.indexOf('Skipper Refined'))));
    if(candidate.evaluate().isEmpty)await tester.scrollUntilVisible(candidate,160,
      scrollable:find.descendant(of:browser,matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(candidate);await tester.pumpAndSettle();
    await tester.longPress(candidate);await tester.pump();await tester.pump(const Duration(milliseconds:350));
    await settleCatalogueProof(tester);
    final dialog=find.byType(Dialog),recipe=find.byKey(const ValueKey('profile-recipe'));
    final heading=find.descendant(of:recipe,matching:find.text(app.tr('Profile recipe')));
    expect(proofs,1);expect(inspected,isNotNull);
    final startRenders=renders,startThumbs=thumbs;
    await tap(heading);
    final rows=app.profileRecipeRows(c,inspected!);
    Finder label(String key)=>find.byKey(ValueKey('windows-profile-recipe-label-$key'));
    Finder value(String key)=>find.byKey(ValueKey('windows-profile-recipe-value-$key'));
    for(final entry in rows.entries){
      expect(tester.widget<Text>(value(entry.key)).data,entry.value);
      final a=tester.getRect(label(entry.key)),b=tester.getRect(value(entry.key));
      expect(language=='ar'?a.left-b.right:b.left-a.right,closeTo(8,1));
      expect(a.top,closeTo(b.top,1));
    }
    final frame=find.descendant(of:dialog,matching:find.byType(AspectRatio));
    expect(frame,findsOneWidget);
    tester.view.physicalSize=const Size(760,520);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    for(final entry in rows.entries){
      expect(tester.widget<Text>(value(entry.key)).data,entry.value);
      expect(tester.getRect(value(entry.key)).top,greaterThanOrEqualTo(tester.getRect(label(entry.key)).bottom+3.9));
    }
    expect(tester.takeException(),isNull);
    final back=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Back')));
    final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Apply')));
    expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
    expect(proofs,1);expect(renders,startRenders);expect(thumbs,startThumbs);
    await tap(back);
    expect(dialog,findsNothing);expect(renders,startRenders);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
