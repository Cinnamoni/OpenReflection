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
  for(final language in ['en','ar'])testWidgets('Windows output review aligns the proof and keeps cancellation safe ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),frame=fullFrame(),calls=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'desktopOutputProof':return frame;
        case 'draft':return {'texture':300};
        case 'render':return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.selectAppLanguage(language);
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final preview=find.byKey(const ValueKey('windows-output-preview'));
    final details=find.byKey(const ValueKey('windows-output-details'));
    Finder action(String name)=>find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr(name)));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    Future<void> open(String command)async{
      await tap(find.widgetWithText(SubmenuButton,app.tr('File')));
      await tap(find.widgetWithText(MenuItemButton,app.tr(command)));
      expect(dialog,findsOneWidget);
      expect((tester.widget<Image>(preview).image as MemoryImage).bytes,orderedEquals(frame));
    }
    calls.clear();
    await open('Export PNG');
    final p=tester.getRect(preview),d=tester.getRect(details);
    expect(p.top,closeTo(d.top,1));
    expect(p.overlaps(d),isFalse);
    expect(language=='ar'?p.left-d.right:d.left-p.right,closeTo(16,1));
    expect(action('Export PNG').hitTestable(),findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
    expect(dialog,findsNothing,reason:'Cancel is the initial keyboard action.');
    await open('Send to Skipper via phone NFC');
    tester.view.physicalSize=const Size(500,370);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.getRect(details).top,greaterThanOrEqualTo(tester.getRect(preview).bottom));
    expect(tester.takeException(),isNull);
    await tester.ensureVisible(action('Send to Skipper'));await tester.pumpAndSettle();
    expect(action('Send to Skipper').hitTestable(),findsOneWidget);
    await tap(cancel);
    expect(dialog,findsNothing);
    expect(calls.where((c)=>c=='desktopOutputProof'),hasLength(2));
    expect(calls.where((c)=>['render','draft','saveProject','export','tapAddresses','tapPaired','tapStart'].contains(c)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
