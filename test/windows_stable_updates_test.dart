// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_updates.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';

Map<String,dynamic> release(String version,{bool draft=false,bool preview=false,bool windows=true}){
  final name='OpenReflection-$version-Windows-x64.zip';
  return {'tag_name':'v$version','draft':draft,'prerelease':preview,
    'html_url':'https://github.com/Cinnamoni/OpenReflection/releases/tag/v$version',
    'assets':[
      if(windows){'name':name,'size':20,'state':'uploaded',
        'browser_download_url':'https://github.com/Cinnamoni/OpenReflection/releases/download/v$version/$name'},
      {'name':'OpenReflection-$version.apk'},
      {'name':'OpenReflection-Windows-x64.zip'},
    ]};
}
WindowsUpdateResponse response(List data)=>WindowsUpdateResponse(200,jsonEncode(data));
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('accept only stable numeric tags and genuine versioned Windows assets',()async{
    Future<WindowsUpdateResult> check(List releases,[String installed='3.99.0'])=>
      WindowsUpdateService(installed:installed,request:()async=>response(releases)).check();
    final stable=release('4.01');
    final candidate=await check([release('4.99',draft:true),release('4.98',preview:true),
      release('4.97',windows:false),release('3.99'),stable]);
    expect(candidate.status,WindowsUpdateStatus.available);
    expect(candidate.release!.version.toString(),'4.01');
    expect(candidate.release!.portable,true);
    expect(candidate.release!.installer,false);
    expect(candidate.release!.url,'https://github.com/Cinnamoni/OpenReflection/releases/tag/v4.01');
    expect((await check([stable],'4.01.0')).status,WindowsUpdateStatus.current);
    expect((await check([stable],'4.02.0')).status,WindowsUpdateStatus.current);
    expect((await check([stable],'unknown')).status,WindowsUpdateStatus.unknownVersion);
    expect((await check([release('4.99',windows:false)])).status,WindowsUpdateStatus.unavailable);
    expect((await check([release('4.99',draft:true)])).status,WindowsUpdateStatus.unavailable);
    final wrong=release('4.01');
    (wrong['assets'] as List).first['browser_download_url']='https://github.com.evil.invalid/file.zip';
    expect((await check([wrong])).status,WindowsUpdateStatus.invalid);
    final wrong2=release('4.01')..['html_url']='https://github.com/other/repo/releases/tag/v4.01';
    expect((await check([wrong2])).status,WindowsUpdateStatus.invalid);
    expect(WindowsReleaseVersion.parse('4.01.0')!.toString(),'4.01');
    for(final tag in ['v4.1','v4.01-beta','v4.01\n','v4.01.0','v04.01','v4.01/../../']) {
      expect(WindowsReleaseVersion.parse(tag,tag:true),isNull,reason:tag);
    }
    final setup=release('4.02');
    final name='OpenReflection-4.02-Windows-x64-Setup.exe';
    (setup['assets'] as List).add({'name':name,'size':21,'state':'uploaded',
      'browser_download_url':'https://github.com/Cinnamoni/OpenReflection/releases/download/v4.02/$name'});
    expect((await check([setup])).release!.installer,true);
  });
  test('unavailable, malformed, and transport errors never report current',()async{
    for(final status in [401,403,404,429]){
      final result=await WindowsUpdateService(request:()async=>WindowsUpdateResponse(status,'')).check();
      expect(result.status,WindowsUpdateStatus.unavailable);
    }
    for(final body in ['{}','not JSON','[{}]']){
      final result=await WindowsUpdateService(request:()async=>WindowsUpdateResponse(200,body)).check();
      expect(result.status,WindowsUpdateStatus.invalid);
    }
    expect((await WindowsUpdateService(request:()async=>throw TimeoutException('network')).check()).status,WindowsUpdateStatus.failed);
    expect((await WindowsUpdateService(request:()async=>const WindowsUpdateResponse(500,'')).check()).status,WindowsUpdateStatus.failed);
  });
  testWidgets('Windows Settings checks stable only and opens the official page explicitly; no stale results',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int checks=0,androidCalls=0;
    bool opened=true;
    final links=<String>[],credentialWrites=<String>[];
    var pending=Completer<WindowsUpdateResponse>();
    WindowsUpdateService.debugOverride=WindowsUpdateService(installed:'4.00.0',request:(){
      checks++;return pending.future;
    });
    addTearDown(()=>WindowsUpdateService.debugOverride=null);
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='openStableWindowsRelease'){links.add(call.arguments as String);return opened;}
      if(call.method=='hasWindowsReleaseAccess')return false;
      if(call.method=='saveWindowsReleaseAccess'||call.method=='removeWindowsReleaseAccess'){
        credentialWrites.add(call.method);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async{androidCalls++;return {};});
    addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.comma);await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('settings-category-updates'));
    final check=find.byKey(const ValueKey('windows-updates-check'));
    final open=find.byKey(const ValueKey('windows-updates-open'));
    Future<void> enter()async{
      await tester.ensureVisible(tile);await tester.pump();
      await tester.tap(tile);await tester.pumpAndSettle();
    }
    await enter();
    expect(find.text('4.00'),findsOneWidget);
    expect(tester.widget<Text>(find.text('4.00')).style?.fontWeight,FontWeight.w600);
    expect(checks,0);expect(links,isEmpty);expect(androidCalls,0);
    // The private access dialog uses a bounded readable line length, retains
    // an obscured input and scrolls at magnified RTL without credential writes.
    final access=find.byKey(const ValueKey('windows-release-access'));
    await tester.ensureVisible(access);await tester.tap(access);await tester.pumpAndSettle();
    final dialog=find.byKey(const ValueKey('windows-release-access-dialog'));
    final token=find.byKey(const ValueKey('windows-release-token'));
    expect(dialog,findsOneWidget);expect(tester.widget<TextField>(token).obscureText,isTrue);
    expect(tester.getSize(token).width,lessThanOrEqualTo(420));
    app.selectAppLanguage('ar');
    tester.view.physicalSize=const Size(640,720);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(dialog)),TextDirection.rtl);
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    expect(cancel.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.tap(cancel);await tester.pumpAndSettle();
    app.selectAppLanguage('en');
    tester.platformDispatcher.textScaleFactorTestValue=1;
    tester.view.physicalSize=const Size(1280,900);
    await tester.pumpAndSettle();
    if(check.evaluate().isEmpty)await enter();
    expect(credentialWrites,isEmpty);expect(checks,0);
    await tester.ensureVisible(check);await tester.tap(check);await tester.pump();
    expect(find.text('Checking for updates…'),findsOneWidget);expect(checks,1);
    pending.complete(response([release('4.99',preview:true),release('4.01')]));
    await tester.pumpAndSettle();
    expect(find.text('Update available'),findsOneWidget);
    expect(find.text('OpenReflection 4.01'),findsOneWidget);
    expect(find.text('Portable ZIP'),findsOneWidget);
    final installed=find.byKey(const ValueKey('windows-installed-version'));
    final latest=find.byKey(const ValueKey('windows-latest-version'));
    expect(installed,findsOneWidget);expect(latest,findsOneWidget);
    final oldA=tester.getRect(installed),oldB=tester.getRect(latest);
    expect(oldA.top,closeTo(oldB.top,1));
    expect(oldB.left-oldA.right,closeTo(16,1));
    tester.view.physicalSize=const Size(960,720);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    final a=tester.getRect(installed),b=tester.getRect(latest);
    expect(Directionality.of(tester.element(latest)),TextDirection.ltr);
    expect(b.top-a.bottom,closeTo(8,1));
    expect(find.descendant(of:installed,matching:find.text('4.00')),findsOneWidget);
    expect(find.descendant(of:latest,matching:find.text('OpenReflection 4.01')),findsOneWidget);
    expect(checks,1);expect(links,isEmpty);expect(credentialWrites,isEmpty);
    expect(tester.takeException(),isNull);
    tester.view.physicalSize=const Size(1280,900);
    tester.platformDispatcher.textScaleFactorTestValue=1;
    await tester.pumpAndSettle();
    expect(links,isEmpty);
    await tester.ensureVisible(open);await tester.pump();await tester.tap(open);await tester.pumpAndSettle();
    expect(links,['https://github.com/Cinnamoni/OpenReflection/releases/tag/v4.01']);
    pending=Completer();await tester.ensureVisible(check);await tester.pump();await tester.tap(check);await tester.pump();
    expect(find.text('OpenReflection 4.01'),findsNothing);
    pending.complete(const WindowsUpdateResponse(404,''));await tester.pumpAndSettle();
    expect(find.textContaining('No accessible stable Windows release'),findsOneWidget);
    opened=false;
    await tester.ensureVisible(open);await tester.pump();await tester.tap(open);await tester.pumpAndSettle();
    expect(links.last,WindowsUpdateService.releasePage);
    expect(find.text('Could not open the browser. Try again.'),findsOneWidget);
    final old=Completer<WindowsUpdateResponse>();pending=old;
    await tester.ensureVisible(check);await tester.pump();await tester.tap(check);await tester.pump();
    final appearance=find.byKey(const ValueKey('settings-category-appearance'));
    expect(tester.widget<ListTile>(tile).selected,isTrue);
    await tester.ensureVisible(appearance);await tester.pump();
    await tester.tap(appearance);await tester.pumpAndSettle();
    expect(check,findsNothing);
    pending=Completer();await enter();old.complete(response([release('4.88')]));await tester.pumpAndSettle();
    expect(find.text('No update check yet'),findsOneWidget);
    expect(find.text('OpenReflection 4.88'),findsNothing);
    expect(androidCalls,0);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Windows version summary stays readable in Arabic at 200% without rechecking',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage('ar');addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1100,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var checks=0;final external=<String>[];
    WindowsUpdateService.debugOverride=WindowsUpdateService(installed:'4.00.0',request:()async{
      checks++;return response([release('4.01')]);
    });
    addTearDown(()=>WindowsUpdateService.debugOverride=null);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='hasWindowsReleaseAccess')return false;
      if(['openStableWindowsRelease','saveWindowsReleaseAccess','removeWindowsReleaseAccess'].contains(call.method))
        external.add(call.method);
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      builder:(_,child)=>Directionality(textDirection:TextDirection.rtl,child:child!),
      home:const app.SoftwareUpdates()));
    await tester.pumpAndSettle();
    final check=find.byKey(const ValueKey('windows-updates-check'));
    await tester.tap(check);await tester.pumpAndSettle();
    final installed=find.byKey(const ValueKey('windows-installed-version'));
    final latest=find.byKey(const ValueKey('windows-latest-version'));
    final a=tester.getRect(installed),b=tester.getRect(latest);
    expect(a.left-b.right,closeTo(16,1));
    expect(a.top,closeTo(b.top,1));
    tester.view.physicalSize=const Size(500,600);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.getRect(latest).top-tester.getRect(installed).bottom,closeTo(8,1));
    expect(find.descendant(of:installed,matching:find.text('4.00')),findsOneWidget);
    expect(find.descendant(of:latest,matching:find.text('OpenReflection 4.01')),findsOneWidget);
    expect(checks,1);expect(external,isEmpty);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
  testWidgets('Android SoftwareUpdates retains the native APK interface',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int status=0;
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async{
      if(call.method=='status')status++;
      return {'installed':'4.00','automatic':false};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
    await tester.pumpWidget(const MaterialApp(home:app.SoftwareUpdates()));
    await tester.pumpAndSettle();
    expect(status,1);
    expect(find.byKey(const ValueKey('updates-primary')),findsOneWidget);
    expect(find.byKey(const ValueKey('windows-updates-check')),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
