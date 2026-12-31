// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows initial simulation chooser aligns options and preserves selection when resized ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1100,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final saves=<Object?>[];String? hardware;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':hardware,'animationMode':'Off','languageCode':language};
        case 'projects':case 'list':return [];
        case 'setHardware':saves.add(call.arguments);hardware=call.arguments as String;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Finder by(String value)=>find.byKey(ValueKey(value));
    final picker=by('windows-frame-picker'),save=by('windows-frame-save');
    final skipper=by('windows-frame-skipper'),ringlet=by('windows-frame-ringlet'),other=by('windows-frame-other');
    expect(picker,findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed,isNull);
    final first= tester.getRect(skipper),second=tester.getRect(ringlet),third=tester.getRect(other);
    expect(first.left,second.left);expect(second.left,third.left);
    expect(first.right,second.right);expect(second.right,third.right);
    expect(second.top-first.bottom,closeTo(8,.01));
    expect(third.top-second.bottom,closeTo(8,.01));
    final action=tester.getRect(save);
    if(language=='en')expect(action.right,closeTo(third.right,.01));
    else expect(action.left,closeTo(third.left,.01));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);await tester.pumpAndSettle();
    expect(tester.widget<RadioListTile<String>>(skipper).groupValue,'skipper');
    await tester.tap(ringlet);
    // The desktop double-click shortcut defers a single click until its gesture timeout.
    await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
    expect(tester.widget<RadioListTile<String>>(ringlet).groupValue,'ringlet');
    expect(saves,isEmpty);
    tester.view.physicalSize=const Size(400,380);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    final scrollable=find.descendant(of:picker,matching:find.byType(Scrollable));
    if(save.evaluate().isEmpty)await tester.scrollUntilVisible(save,120,scrollable:scrollable);
    await tester.ensureVisible(save);await tester.pumpAndSettle();
    expect(save.hitTestable(),findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed,isNotNull);
    expect(saves,isEmpty);
    await tester.tap(save);
    tester.view.physicalSize=const Size(1100,800);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();
    expect(saves,['ringlet']);expect(picker,findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
  testWidgets('Android initial frame chooser retains touch choices and full-width action',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(480,840);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'','animationMode':'Off','languageCode':'en'};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    expect(find.text(app.tr('Choose your frame')),findsOneWidget);
    expect(find.byKey(const ValueKey('windows-frame-picker')),findsNothing);
    final tiles=find.byType(RadioListTile<String>);
    expect(tiles,findsNWidgets(3));
    final action=find.widgetWithText(FilledButton,app.tr('Continue'));
    expect(tester.getSize(action).width,closeTo(tester.getSize(tiles.first).width,.01));
    await tester.tap(tiles.at(1));await tester.pumpAndSettle();
    expect(find.text(app.tr('Ringlet transfers have not been verified on a physical frame.')),findsOneWidget);
    expect(tester.widget<FilledButton>(action).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
