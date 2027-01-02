// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])
  for(final size in [const Size(480,320),const Size(320,240)])
  testWidgets('Windows Auto preferences remain usable when the window is resized ($language, $size)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1100,760);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=const FakeAccessibilityFeatures(disableAnimations:true);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),saves=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':language};
        case 'settings':return {'hardware':'skipper','presets':'{}','appearance':'Light','animationMode':'Off','learnAuto':false};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'saveProject':return true;
        case 'render':return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'snapshot':case 'optionPreview':return png;
        case 'setAutoPreferences':saves.add(Map.of(call.arguments as Map));return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    final button=find.byKey(const ValueKey('windows-auto-preferences'));
    expect(button.hitTestable(),findsOneWidget);
    await tester.tap(button);await tester.pumpAndSettle();
    final form=find.byKey(const ValueKey('windows-form-dialog'));
    expect(form,findsOneWidget);
    expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
    final general=find.byKey(const ValueKey('windows-auto-preference-general'));
    final locks=find.byKey(const ValueKey('windows-auto-preference-locks'));
    expect(find.byKey(const ValueKey('windows-auto-preference-columns')),findsOneWidget);
    expect(tester.getSize(general).width,greaterThanOrEqualTo(300));
    expect(tester.getSize(locks).width,greaterThanOrEqualTo(300));
    final generalRect=tester.getRect(general),lockRect=tester.getRect(locks);
    expect(language=='ar'?generalRect.left-lockRect.right:lockRect.left-generalRect.right,closeTo(24,1));
    expect(generalRect.top,closeTo(lockRect.top,1));
    final optimise=find.byKey(const ValueKey('windows-auto-optimise-for'));
    final depth=find.byKey(const ValueKey('windows-auto-search-depth'));
    expect(tester.getRect(optimise).top,closeTo(generalRect.top,1));
    expect(tester.getRect(depth).top-tester.getRect(optimise).bottom,closeTo(8,1));
    final firstLock=find.descendant(of:locks,matching:find.byType(CheckboxListTile)).first;
    expect(tester.widget<CheckboxListTile>(firstLock).controlAffinity,ListTileControlAffinity.leading);
    expect(tester.widget<CheckboxListTile>(firstLock).contentPadding,EdgeInsets.zero);
    expect(tester.takeException(),isNull);
    tester.view.physicalSize=size;tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull,reason:'Resizing while preferences are open must not overflow');
    expect(find.byKey(const ValueKey('windows-auto-preference-stacked')),findsOneWidget);
    final scroll=find.descendant(of:form,matching:find.byType(Scrollable)).first;
    expect(tester.getSize(scroll).height,greaterThanOrEqualTo(160),
      reason:'The form must not be reduced to a narrow strip by fixed actions');
    final learn=find.descendant(of:form,matching:find.widgetWithText(SwitchListTile,app.tr('Learn from my choices')));
    final toggle=find.descendant(of:learn,matching:find.byType(Switch));
    await tester.ensureVisible(toggle);await tester.pumpAndSettle();
    expect(toggle.hitTestable(),findsOneWidget);await tester.tap(toggle);await tester.pumpAndSettle();
    final save=find.widgetWithText(FilledButton,app.tr('Save preferences'));
    await tester.ensureVisible(save);await tester.pumpAndSettle();expect(save.hitTestable(),findsOneWidget);
    await tester.tap(save);await tester.pumpAndSettle();
    expect(saves,hasLength(1));expect(saves.single['learn'],true);expect(form,findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
