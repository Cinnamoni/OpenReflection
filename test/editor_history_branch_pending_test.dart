// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('History branch protects its original project while copy is pending',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<bool>();
    final saves=<Map>[],copies=<Map>[];
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'optionPreview':return png;
        case 'saveProject':saves.add(Map.of(call.arguments as Map));return true;
        case 'copyProject':copies.add(Map.of(call.arguments as Map));return pending.future;
        case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{await tester.ensureVisible(f.last);await tester.pumpAndSettle();await tester.tap(f.last);await tester.pumpAndSettle();}
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Fill'));
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    final source=saves.last['id'],before=Map.of(last);
    final tools=find.byTooltip('Tools');
    Future<void> branch()async{
      await tap(tools);await tap(find.text('History'));
      await tap(find.text('1 · Start'));await tap(find.text('Branch into new project'));
    }
    await branch();
    expect(copies,hasLength(1));expect(copies.first['id'],source);
    expect(last,before);
    // A previous asynchronous branch must not leave the history action
    // available to create another copy of the same source (and prune more
    // saved projects). Try the actual entry point a second time if enabled.
    final toolsButton=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Tools');
    if(tester.widget<IconButton>(toolsButton).onPressed!=null)await branch();
    expect(copies,hasLength(1),reason:'Only one history copy may be in flight');
    expect(tester.widget<IconButton>(toolsButton).onPressed,isNull);
    expect(find.text('Saving…'),findsOneWidget);
    expect(last,before);
    pending.complete(true);await tester.pumpAndSettle();
    expect(last['fill'],0);
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    expect(saves.last['id'],copies.single['next']);
    expect(saves.last['id'],isNot(source));
    expect(tester.widget<IconButton>(toolsButton).onPressed,isNotNull);
    expect(find.text('Saving…'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
