// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'package:openreflection_flutter/desktop_notifications.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced) in [('Full',false),('Off',false),('Full',true)]){
    testWidgets('Windows notification preferences respect modal motion ($mode, reduced $reduced)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage('en');
      await DesktopNotifications.restore(()async=>false);
      addTearDown(()=>DesktopNotifications.restore(()async=>false));
      tester.view.physicalSize=const Size(1200,850);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final writes=<bool>[];
      bool exited=false,overlap=false;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
        if(call.method=='nativeNotificationCapability')return 'ready';
        if(call.method=='notifyExportComplete'||call.method=='notifyBatchComplete')fail('Unexpected notification submission');
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'settings':return {'hardware':'skipper','presets':'{}','languageCode':'en','animationMode':mode};
          case 'saveDesktopNotifications':
            overlap=overlap||!exited;
            writes.add(call.arguments as bool);return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        home:const app.Workspace(null,null,initialCategory:'appearance')));
      await tester.pumpAndSettle();
      final entry=find.byKey(const ValueKey('windows-notifications-setting'));
      final dialog=find.byKey(const ValueKey('windows-form-dialog'),skipOffstage:false);
      final toggle=find.byKey(const ValueKey('windows-notifications-toggle'));
      final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,'Cancel'));
      final apply=find.byKey(const ValueKey('windows-notifications-apply'));
      Future<void> tap(Finder item)async{
        await tester.ensureVisible(item);await tester.pumpAndSettle();
        expect(item.hitTestable(),findsOneWidget);
        await tester.tap(item);await tester.pumpAndSettle();
      }
      Future<void> open()async{
        await tap(entry);expect(dialog,findsOneWidget);
        exited=false;
        final route=ModalRoute.of(tester.element(dialog))!;
        route.completed.then((_)=>exited=true);
        final animate=mode=='Full'&&!reduced;
        expect(route.transitionDuration==Duration.zero,!animate);
        expect(route.reverseTransitionDuration==Duration.zero,!animate);
      }
      await open();await tap(toggle);await tap(cancel);
      expect(exited,isTrue);expect(writes,isEmpty);expect(DesktopNotifications.enabled,isFalse);
      await open();expect(tester.widget<SwitchListTile>(toggle).value,isFalse);
      await tap(toggle);await tap(apply);
      expect(exited,isTrue);expect(overlap,isFalse);expect(writes,[true]);expect(DesktopNotifications.enabled,isTrue);
      await open();expect(tester.widget<SwitchListTile>(toggle).value,isTrue);
      await tap(toggle);await tap(apply);
      expect(writes,[true,false]);expect(overlap,isFalse);expect(DesktopNotifications.enabled,isFalse);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
