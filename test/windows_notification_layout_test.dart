// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'package:openreflection_flutter/desktop_notifications.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows notification status and controls remain readable at double text ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    await DesktopNotifications.restore(()async=>false);
    addTearDown(()=>DesktopNotifications.restore(()async=>false));
    tester.view.physicalSize=const Size(1200,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final writes=<bool>[];
    final pending=Completer<String>();
    Future<String> reply=pending.future;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='nativeNotificationCapability')return reply;
      if(call.method=='notifyExportComplete'||call.method=='notifyBatchComplete')fail('Unexpected notification submission');
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','languageCode':language,'animationMode':'Off'};
        case 'saveDesktopNotifications':writes.add(call.arguments as bool);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,initialCategory:'appearance')));
    await tester.pumpAndSettle();
    final entry=find.byKey(const ValueKey('windows-notifications-setting'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final toggle=find.byKey(const ValueKey('windows-notifications-toggle'));
    final status=find.byKey(const ValueKey('windows-notifications-status'));
    final privacy=find.text(app.tr('Notifications are generic and never include image names or file paths.'));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    final apply=find.byKey(const ValueKey('windows-notifications-apply'));
    Future<void> tap(Finder target)async{
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,125,scrollable:find.byType(Scrollable).last);
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    void checkStatus(String key){
      expect(tester.widget<Text>(status).data,app.tr(key));
      expect(find.ancestor(of:status,matching:find.byWidgetPredicate((w)=>w is Semantics&&w.properties.liveRegion==true)),findsWidgets);
      final a=tester.getRect(status),b=tester.getRect(privacy);
      expect(language=='ar'?a.right:a.left,closeTo(language=='ar'?b.right:b.left,.01));
    }
    await tap(entry);expect(dialog,findsOneWidget);
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    checkStatus('Checking Windows notification availability');
    pending.complete('blocked');await tester.pumpAndSettle();
    checkStatus('Windows is currently blocking notifications.');
    tester.view.physicalSize=const Size(440,350);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();checkStatus('Windows is currently blocking notifications.');
    expect(tester.takeException(),isNull);
    await tap(toggle);await tap(cancel);
    expect(writes,isEmpty);expect(DesktopNotifications.enabled,isFalse);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();reply=Future.value('ready');await tap(entry);
    checkStatus('Windows notifications available. Delivery depends on Windows settings.');
    expect(tester.widget<SwitchListTile>(toggle).value,isFalse);
    tester.view.physicalSize=const Size(500,420);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tap(toggle);await tap(apply);expect(writes,[true]);expect(DesktopNotifications.enabled,isTrue);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();reply=Future.value('unavailable');await tap(entry);
    checkStatus('Windows notifications unavailable. Use the installed app with its Start menu shortcut.');
    await tap(toggle);await tap(apply);expect(writes,[true,false]);expect(DesktopNotifications.enabled,isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
