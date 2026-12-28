// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final background in [false,true])for(final fail in [false,true])testWidgets(
      'Delayed Saved looks ${fail?"failure":"result"} cannot interrupt another tool or backgrounded editor (background=$background)',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final png=onePixelPng();
    final pending=Completer<Map<String,dynamic>>();
    final settings={'presets':jsonEncode({'Warm proof':{'Brightness':13}}),
      'hardware':'skipper','proEdit':true};
    bool hold=false;
    int requests=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':
          if(hold){hold=false;requests++;return pending.future;}
          return settings;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'draft':return {'texture':22};
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'snapshot':case 'optionPreview':return png;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
      await tester.tap(finder.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    final before=Map.of(last);
    Future<void> openLooks()async{
      await tap(find.text('Looks'));
      await tap(find.byTooltip('Looks options'));
      final item=find.text('Saved looks');
      final panel=find.byKey(const ValueKey('option-panel-Looks'));
      if(item.hitTestable().evaluate().isEmpty){
        final scroll=find.descendant(of:panel,matching:find.byType(Scrollable)).first;
        for(int i=0;i<6&&item.hitTestable().evaluate().isEmpty;i++){
          await tester.drag(scroll,const Offset(0,-180));
          await tester.pumpAndSettle();
        }
      }
      await tap(item);
    }
    hold=true;
    await openLooks();
    expect(requests,1);
    expect(find.text('Warm proof'),findsNothing);
    if(background){
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);await tester.pump();
    }else{
      await tap(find.byTooltip('Tools'));
      expect(find.text('History'),findsOneWidget);
    }
    if(fail){pending.completeError(StateError('Settings unavailable'));}
    else{pending.complete(settings);}
    await tester.pumpAndSettle();
    expect(find.text('Warm proof'),findsNothing);
    expect(find.textContaining('Settings unavailable'),findsNothing);
    expect(last,before);
    if(background){
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
      expect(find.text('Warm proof'),findsNothing);
      expect(find.textContaining('Settings unavailable'),findsNothing);
    }else{
      expect(find.text('History'),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    }
    await openLooks();
    await tap(find.text('Warm proof'));
    expect(last['Brightness'],13);
    expect(last['Color'],before['Color']);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
