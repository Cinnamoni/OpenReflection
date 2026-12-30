// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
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
  testWidgets('Phone tap does not queue more status calls while a worker reply is held',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),frame=fullFrame();
    final saved=<String,String>{};
    final held=Completer<String>(),lastReply=Completer<String>();
    var epoch=0,reads=0,starts=0,stops=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':return [for(final id in saved.keys)[id,1700000000000,png]];
        case 'list':case 'smartImage':return [];
        case 'pick':epoch++;return true;
        case 'source':return [77,800,1000,epoch];
        case 'snapshot':return frame;
        case 'saveProject':
          final data=call.arguments as Map;
          saved[data['id'] as String]=data['state'] as String;
          return true;
        case 'draft':return {'texture':300};
        case 'render':return {'texture':1200,'thumb':png};
        case 'tapPaired':return true;
        case 'tapAddresses':return '192.168.1.10';
        case 'tapStartFast':starts++;return true;
        case 'tapStatus':
          reads++;
          if(reads==1)return 'Waiting for phone tap';
          return reads==2?held.future:lastReply.future;
        case 'tapStop':stops++;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> settle()async{
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds:400));
      await tester.pumpAndSettle();
    }
    Future<void> shortcut(LogicalKeyboardKey key)async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle();
    }
    app.main();await settle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await settle();
    expect(saved,isNotEmpty);
    await shortcut(LogicalKeyboardKey.enter);
    await shortcut(LogicalKeyboardKey.keyK);
    await tester.enterText(find.descendant(of:find.byType(app.DesktopCommandPalette),matching:find.byType(TextField)),'Send to Skipper via phone NFC');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await settle();
    expect(find.text('Wait for tap'),findsOneWidget);
    await tester.tap(find.text('Wait for tap'));await tester.pumpAndSettle();
    expect(starts,1);
    expect(find.text('Waiting for phone tap'),findsOneWidget);
    // The first periodic check is deliberately held. Further ticks must
    // not create more worker requests while it remains outstanding.
    for(var i=0;i<6;i++)await tester.pump(const Duration(milliseconds:600));
    expect(reads,2);
    held.complete('Looking for the tapped frame');await tester.pumpAndSettle();
    expect(find.text('Looking for the tapped frame'),findsOneWidget);
    await tester.pump(const Duration(milliseconds:600));await tester.pump();
    expect(reads,3,reason:'Polling resumes once a reply settles');
    await tester.tap(find.text('Stop and close'));await tester.pumpAndSettle();
    expect(stops,1);
    lastReply.complete('Late status after close');await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:3));
    expect(find.text('Late status after close'),findsNothing);
    expect(reads,3);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
