// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Fluent icons keep original roles and Shared theme glyphs',(){
    final pairs={
      Icons.home_outlined:FluentIcons.home_24_regular,
      Icons.add_photo_alternate_outlined:FluentIcons.image_add_24_regular,
      Icons.settings_outlined:FluentIcons.settings_24_regular,
      Icons.favorite_border:FluentIcons.heart_24_regular,
      Icons.favorite:FluentIcons.heart_24_filled,
      Icons.fullscreen:FluentIcons.full_screen_maximize_24_regular,
      Icons.fullscreen_exit:FluentIcons.full_screen_minimize_24_regular,
      Icons.undo:FluentIcons.arrow_undo_24_regular,
      Icons.undo_outlined:FluentIcons.arrow_undo_24_regular,
      Icons.redo:FluentIcons.arrow_redo_24_regular,
      Icons.redo_outlined:FluentIcons.arrow_redo_24_regular,
    };
    for(final entry in pairs.entries){
      expect(app.desktopIconFor(entry.key,fluent:true),entry.value);
      expect(app.desktopIconFor(entry.key,fluent:false),entry.key);
    }
    expect(app.desktopIconFor(Icons.nfc,fluent:true),Icons.nfc);
    expect(app.desktopIconFor(Icons.nfc_outlined,fluent:true),Icons.nfc_outlined);
    expect(app.desktopIconFor(null,fluent:true),isNull);
  });
  test('desktop presentation preferences are bounded and resolve system brightness',(){
    final prefs=app.DesktopVisualSettings.fromJson({'style':'Fluent System','density':'Compact','systemAccent':true});
    expect(prefs.mica,isFalse);
    expect(app.DesktopVisualSettings.fromJson({'mica':'true'}).mica,isFalse);
    expect(app.DesktopVisualSettings.fromJson(prefs.copyWith(mica:true).toJson()).mica,isTrue);
    expect(prefs.brightness(Brightness.dark,Brightness.light),Brightness.light);
    expect(prefs.brightness(Brightness.light,Brightness.dark),Brightness.dark);
    expect(app.DesktopVisualSettings.fromJson(prefs.toJson()).toJson(),prefs.toJson());
    expect(app.DesktopVisualSettings.fromJson({'style':'unsupported','density':1}).toJson(),
      const app.DesktopVisualSettings().toJson());
    expect(prefs.copyWith(style:'Fluent Dark').brightness(Brightness.light,Brightness.light),Brightness.dark);
    expect(prefs.copyWith(style:'Fluent Light').brightness(Brightness.dark,Brightness.dark),Brightness.light);
  });
  test('system accent remains readable on selected desktop button text',(){
    for(final light in [false,true]){
      final text=(light?Colors.white:Colors.black).computeLuminance();
      for(final input in [Colors.black,Colors.white,Colors.red,Colors.green,Colors.blue,Colors.yellow]){
        final output=app.desktopAccessibleAccent(input,light?Brightness.light:Brightness.dark).computeLuminance();
        final ratio=light?(text+.05)/(output+.05):(output+.05)/(text+.05);
        expect(ratio,greaterThanOrEqualTo(4.5));
      }
    }
  });
  for(final desktop in [true,false])testWidgets('desktop visual preference is isolated from Android ($desktop)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    var reads=0,accentReads=0;
    final frames=<Object?>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'desktopVisual':reads++;return jsonEncode({'style':'Fluent Light','density':'Compact','systemAccent':false,'mica':true});
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='windowAppearance'){
        frames.add(call.arguments);
        return {'variable':true,'mica':true};
      }
      if(call.method=='systemAccent')accentReads++;
      return 0xff00ff00;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    app.main();await tester.pumpAndSettle();
    final theme=Theme.of(tester.element(find.byKey(const ValueKey('home-choose-photo'))));
    expect(reads,desktop?1:0);
    if(desktop){
      expect(frames.last,{'mica':true,'dark':false});
      expect(theme.filledButtonTheme.style!.minimumSize!.resolve({})!.height,38);
      expect(theme.inputDecorationTheme.contentPadding,const EdgeInsets.symmetric(horizontal:12,vertical:8));
      expect(theme.textTheme.bodyMedium?.fontFamily,'Segoe UI Variable');
      expect(theme.primaryTextTheme.titleLarge?.fontFamily,'Segoe UI Variable');
      expect(theme.listTileTheme.titleTextStyle?.fontFamily,'Segoe UI Variable');
    }else{
      expect(frames,isEmpty);
      expect(theme.textTheme.bodyMedium?.fontFamily,isNot('Segoe UI Variable'));
    }
    expect(theme.brightness,desktop?Brightness.light:Brightness.dark);
    expect(theme.colorScheme.primary,desktop?const Color(0xff005fb8):app.accent);
    expect(theme.visualDensity.vertical,desktop?-1:0);
    final choose=find.byKey(const ValueKey('home-choose-photo'));
    final glyph=desktop?FluentIcons.image_add_24_regular:Icons.add_photo_alternate_outlined;
    final chosenIcon=find.descendant(of:choose,matching:find.byIcon(glyph));
    expect(chosenIcon,findsOneWidget);
    // Shared callers and accessibility tests can inspect the actual Icon
    // contract, including the runtime-resolved glyph.
    expect(tester.widget<Icon>(chosenIcon).icon,glyph);
    expect(find.descendant(of:choose,matching:find.byIcon(desktop?
      Icons.add_photo_alternate_outlined:FluentIcons.image_add_24_regular)),findsNothing);
    if(desktop){
      await messenger.handlePlatformMessage(WindowsFileActions.picker.name,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('systemAccentChanged')),(_){});
      await tester.pumpAndSettle();
      expect(accentReads,0,reason:'Live notifications must respect opt-out');
      expect(Theme.of(tester.element(find.byKey(const ValueKey('home-choose-photo')))).colorScheme.primary,
        const Color(0xff005fb8));
    }else{
      expect(accentReads,0);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });

  testWidgets('Windows accent changes live without focus loss or renderer mutations',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final workerCalls=<String>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      workerCalls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'desktopVisual':return jsonEncode({'style':'Fluent Light','systemAccent':true});
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    var reads=0;
    const first=0xff006600,second=0xffa00027,third=0xff4433bb;
    Future<int?> Function() answer=()async=>first;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='windowAppearance')return {'variable':false,'mica':false};
      if(call.method=='systemAnimationsEnabled')return true;
      expect(call.method,'systemAccent');reads++;return answer();
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    Future<void> notify()async{
      await messenger.handlePlatformMessage(WindowsFileActions.picker.name,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('systemAccentChanged')),(_){});
      await tester.pump();
    }
    Color current()=>Theme.of(tester.element(find.byKey(const ValueKey('home-choose-photo')))).colorScheme.primary;
    Color expected(int value)=>app.desktopAccessibleAccent(Color(value),Brightness.light);
    app.main();await tester.pumpAndSettle();
    expect(reads,greaterThan(0));expect(current(),expected(first));
    expect(Theme.of(tester.element(find.byKey(const ValueKey('home-choose-photo')))).textTheme.bodyMedium?.fontFamily,'Segoe UI');
    final baselineReads=reads;
    workerCalls.clear();
    answer=()async=>second;
    await notify();await tester.pumpAndSettle();
    expect(reads,baselineReads+1);expect(current(),expected(second));
    await notify();await tester.pumpAndSettle();
    expect(current(),expected(second));

    // Simulate two native notifications with out-of-order async replies.
    final stale=Completer<int?>();
    answer=()=>stale.future;
    await notify();
    answer=()async=>third;
    await notify();await tester.pumpAndSettle();
    expect(current(),expected(third));
    stale.complete(first);
    await tester.pumpAndSettle();
    expect(current(),expected(third));

    answer=()async=>0x100000000;
    await notify();await tester.pumpAndSettle();
    expect(current(),const Color(0xff005fb8));
    answer=()async=>throw PlatformException(code:'accent-unavailable');
    await notify();await tester.pumpAndSettle();
    expect(current(),const Color(0xff005fb8));
    answer=()async=>second;
    await notify();await tester.pumpAndSettle();
    expect(current(),expected(second));
    expect(workerCalls.where((method)=>['render','draft','saveProject','saveDesktopVisual'].contains(method)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
