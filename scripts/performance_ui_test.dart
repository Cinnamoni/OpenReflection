// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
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
    expect(find.byType(app.Studio),findsOneWidget);
    final home=watch.elapsedMicroseconds/1000;
    library=true;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last,'Library');
    await tester.pumpAndSettle();
    final action=find.byKey(const ValueKey('windows-palette-library'));
    expect(action,findsOneWidget);
    watch.reset();
    await tester.tap(action);
    await tester.pumpAndSettle();
    final grids=tester.widgetList<GridView>(find.byType(GridView)).where((grid)=>
        grid.childrenDelegate.estimatedChildCount==1000&&grid.controller?.hasClients==true);
    expect(grids,isNotEmpty,reason:'Expected an attached 1,000-item Library grid');
    final grid=grids.first;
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
    debugDefaultTargetPlatformOverride=null;
  });
}
