// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Synthetic desktop Home and Library workload',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tester.view.physicalSize=const Size(1440,900);
    tester.view.devicePixelRatio=1;
    addTearDown((){
      messenger.setMockMethodCallHandler(app.bridge,null);
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      debugDefaultTargetPlatformOverride=null;
    });
    final rows=[for(int i=0;i<1000;i++)['${1700000000000000+i}',1700000000000+i,null,1024]];
    bool library=false;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':return library?rows:[];
        case 'list':return [];
        case 'libraryIndex':return '{"photos":[],"tags":{},"trash":[],"stacks":[]}';
      }
      return null;
    });
    final watch=Stopwatch()..start();
    app.main();
    await tester.pumpAndSettle();
    final home=watch.elapsedMicroseconds/1000;
    library=true;
    watch.reset();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey<int>(0)).evaluate().where((e)=>e.widget is GridView).single.widget as GridView;
    final controller=grid.controller!;
    expect(controller.position.maxScrollExtent,greaterThan(5000));
    final load=watch.elapsedMicroseconds/1000;
    final scroll=<double>[];
    for(int i=1;i<=20;i++){
      watch.reset();
      controller.jumpTo(i*240.0);
      await tester.pump(const Duration(milliseconds:16));
      scroll.add(watch.elapsedMicroseconds/1000);
    }
    print('OR_UI ${jsonEncode({'home_widget_ms':[home],'library1000_ms':[load],'scroll_step_ms':scroll})}');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
