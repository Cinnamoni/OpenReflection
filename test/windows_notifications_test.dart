// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'package:openreflection_flutter/desktop_notifications.dart';
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('notification preference fails closed and late restore cannot override explicit choice',()async{
    final read=Completer<bool?>();
    final loading=DesktopNotifications.restore(()=>read.future);
    expect(DesktopNotifications.enabled,false);
    expect(await DesktopNotifications.save(true,(_)async=>true),true);
    read.complete(false);await loading;
    expect(DesktopNotifications.enabled,true);
    expect(await DesktopNotifications.save(false,(_)async=>false),false);
    expect(DesktopNotifications.enabled,false);
    expect(DesktopNotifications.needsLocalNotice(DesktopNotificationStatus.submitted),false);
    for(final status in DesktopNotificationStatus.values.where((s)=>s!=DesktopNotificationStatus.submitted))
      expect(DesktopNotifications.needsLocalNotice(status),true);
  });
  testWidgets('Windows Ready success requests opt-in native toast and never duplicates foreground notice',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bool persisted=false,exportSuccess=true,exportError=false;
    String nativeStatus='foreground',capability='ready';
    int reads=0,exports=0,requests=0,settingsWrites=0;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      switch(call.method){
        case 'nativeNotificationCapability':return capability;
        case 'notifyExportComplete':
          requests++;
          expect(call.arguments,'en'); // only locale, no file or image information
          if(nativeStatus=='throw')throw PlatformException(code:'native');
          return nativeStatus;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','confirmSend':true};
        case 'desktopNotifications':reads++;return persisted;
        case 'saveDesktopNotifications':settingsWrites++;persisted=call.arguments as bool;return true;
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':case 'releaseSource':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return png;
        case 'draft':return {'texture':300};
        case 'render':return {'texture':1200,'thumb':png};
        case 'export':exports++;if(exportError)throw PlatformException(code:'io');return exportSuccess;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> ctrl(LogicalKeyboardKey key)async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }
    Future<void> ready()async{
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('gallery-send')),findsOneWidget);
    }
    Future<void> exportOnce({required bool local})async{
      final before=exports;
      await ctrl(LogicalKeyboardKey.keyS);
      expect(exports,before+1);
      expect(find.text('PNG exported'),local?findsOneWidget:findsNothing);
      await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    }
    Future<void> preferences(bool value)async{
      await ctrl(LogicalKeyboardKey.comma);
      final appearance=find.byKey(const ValueKey('settings-category-appearance'));
      await tester.tap(appearance);await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('windows-notifications-setting')));await tester.pumpAndSettle();
      final toggle=find.byKey(const ValueKey('windows-notifications-toggle'));
      final status=find.byKey(const ValueKey('windows-notifications-status'));
      expect(tester.widget<Text>(status).data,contains(capability=='ready'?'available':'unavailable'));
      if(tester.widget<SwitchListTile>(toggle).value!=value){await tester.tap(toggle);await tester.pump();}
      await tester.tap(find.byKey(const ValueKey('windows-notifications-apply')));await tester.pumpAndSettle();
      expect(persisted,value);expect(DesktopNotifications.enabled,value);
      await tester.pageBack();await tester.pumpAndSettle();
      await tester.pageBack();await tester.pumpAndSettle();
    }
    app.main();await tester.pumpAndSettle();
    expect(reads,1);expect(DesktopNotifications.enabled,false);
    await ready();
    await exportOnce(local:true);expect(requests,0);
    await preferences(true);expect(settingsWrites,1);
    for(final status in ['foreground','submitted','blocked','unavailable','throw']){
      nativeStatus=status;
      final before=requests;
      await exportOnce(local:status!='submitted');expect(requests,before+1);
    }
    final before=requests;exportSuccess=false;
    await exportOnce(local:false);expect(requests,before);
    exportSuccess=true;
    exportError=true;
    final priorAttempts=exports;
    await ctrl(LogicalKeyboardKey.keyS);
    expect(find.text('Retry'),findsOneWidget);
    expect(requests,before);
    exportError=false;nativeStatus='foreground';
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(exports,priorAttempts+2);
    expect(requests,before+1);
    expect(find.text('PNG exported'),findsOneWidget);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    // Fresh app instance restores the durable opt-in.
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    app.main();await tester.pumpAndSettle();expect(reads,2);expect(DesktopNotifications.enabled,true);
    await ready();nativeStatus='submitted';await exportOnce(local:false);
    // The ordinary Save to file → Review → Save flow also submits exactly
    // once, retaining its existing persistent completion state.
    final reviewRequests=requests;
    await tester.tap(find.byKey(const ValueKey('gallery-send')));await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));await tester.pumpAndSettle();
    expect(requests,reviewRequests+1);
    expect(find.text('Photo saved'),findsWidgets);
    expect(find.text('PNG exported'),findsNothing);
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));await tester.pumpAndSettle();
    capability='unavailable';
    await preferences(false);expect(settingsWrites,2);
    final after=requests;
    await exportOnce(local:true);expect(requests,after);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });

  testWidgets('Android does not read or expose Windows notification preferences',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int notificationCalls=0;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method.contains('Notification')||call.method=='notifyExportComplete')notificationCalls++;
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='desktopNotifications'||call.method=='saveDesktopNotifications')notificationCalls++;
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.pumpWidget(const MaterialApp(home:app.Workspace(null,null,initialCategory:'appearance')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-notifications-setting')),findsNothing);
    expect(notificationCalls,0);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
