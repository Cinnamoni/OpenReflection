// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'windows_original_render_compare_test.dart' show fullFrame;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows profile replacement review preserves explicit adjustment decisions ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),frame=fullFrame(),renders=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Photos'],'Color':['Off','Skipper','Skipper Refined'],
          'defaultColor':1,'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off',
          'defaultProfile':'Default','languageCode':language};
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return frame;
        case 'optionPreview':return png;
        case 'draft':return {'texture':300};
        case 'render':renders.add(Map.of(call.arguments as Map));return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> settle()async{
      await tester.pump();await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    }
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await settle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await settle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.byKey(const ValueKey('windows-section-Adjust')));
    await tap(find.byTooltip('${app.tr("Brightness")} +1'));
    expect(renders.last['Brightness'],1);
    expect(renders.last['Profile'],0);
    final before=renders.length;
    final browse=find.byKey(const ValueKey('windows-browse-Profile'));
    final list=find.byKey(const ValueKey('option-list'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final change=find.byKey(const ValueKey('windows-profile-change-Brightness'));
    final currentValue=find.byKey(const ValueKey('windows-profile-change-Brightness-current'));
    final selectedValue=find.byKey(const ValueKey('windows-profile-change-Brightness-selected'));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    final keep=find.descendant(of:dialog,matching:find.widgetWithText(OutlinedButton,app.tr('Keep tone adjustments')));
    final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Apply entire profile')));
    Future<void> choose(int id)async{
      if(list.evaluate().isEmpty){
        // Editing Brightness can leave the lazily built Profile group above
        // the visible inspector. Reveal it through the normal scroll lane.
        final inspector=find.byKey(const PageStorageKey('windows-adjustment-list'));
        if(browse.evaluate().isEmpty)await tester.scrollUntilVisible(browse,-160,
          scrollable:find.descendant(of:inspector,matching:find.byType(Scrollable)).first);
        // Classic is a legacy profile in the unified Editor. Opt in before
        // opening the dock, so the later full-profile choice stays available.
        final legacy=find.byKey(const ValueKey('windows-legacy-profiles'));
        if(legacy.evaluate().isEmpty)await tester.scrollUntilVisible(legacy,-160,
          scrollable:find.descendant(of:inspector,matching:find.byType(Scrollable)).first);
        if(!tester.widget<CheckboxListTile>(legacy).value!)await tap(legacy);
        expect(tester.widget<CheckboxListTile>(legacy).value,isTrue);
        await tap(browse);
      }
      await tap(find.descendant(of:list,matching:find.byKey(ValueKey(id))));
      expect(dialog,findsOneWidget);
      expect(change,findsOneWidget);
      expect(tester.widget<Text>(currentValue).data,'1');
      expect(tester.widget<Text>(selectedValue).data,'0');
      expect(tester.widget<Text>(currentValue).textDirection,TextDirection.ltr);
      expect(tester.widget<Text>(selectedValue).textDirection,TextDirection.ltr);
      expect(find.descendant(of:change,matching:find.text(app.tr('Current'))),findsOneWidget);
      expect(find.descendant(of:change,matching:find.text(app.tr('Selected'))),findsOneWidget);
      final currentRect=tester.getRect(currentValue),selectedRect=tester.getRect(selectedValue);
      expect(currentRect.top,closeTo(selectedRect.top,1));
      expect(language=='ar'?currentRect.left-selectedRect.right:selectedRect.left-currentRect.right,
        greaterThanOrEqualTo(8));
    }
    await choose(1);
    expect(renders.length,before);
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await settle();
    expect(dialog,findsNothing);expect(renders.length,before);
    await choose(1);
    tester.view.physicalSize=const Size(500,370);tester.platformDispatcher.textScaleFactorTestValue=2;
    await settle();expect(tester.takeException(),isNull);
    await tester.ensureVisible(change);await settle();
    expect(tester.widget<Text>(currentValue).data,'1');
    expect(tester.widget<Text>(selectedValue).data,'0');
    expect(tester.getRect(selectedValue).top,greaterThan(tester.getRect(currentValue).bottom));
    expect(tester.getRect(change).contains(tester.getCenter(currentValue)),isTrue);
    expect(tester.getRect(change).contains(tester.getCenter(selectedValue)),isTrue);
    await tester.ensureVisible(apply);await settle();expect(apply.hitTestable(),findsOneWidget);
    await tap(keep);
    tester.view.physicalSize=const Size(1440,900);tester.platformDispatcher.textScaleFactorTestValue=1;
    await settle();
    expect(dialog,findsNothing);
    expect(renders.length,before+1);expect(renders.last['Profile'],1);expect(renders.last['Brightness'],1);
    expect(renders.last['Color'],2);
    await choose(0);
    await tap(apply);
    expect(dialog,findsNothing);
    expect(renders.length,before+2);expect(renders.last['Profile'],0);expect(renders.last['Brightness'],0);
    expect(renders.last['Color'],1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
