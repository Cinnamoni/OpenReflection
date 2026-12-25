// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('A/B cannot interrupt a tool opened while its proof is pending',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<Uint8List?>();
    int snapshots=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'draft':return {'texture':22};
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'snapshot':
          snapshots++;
          if(snapshots==2)return pending.future;
          return png;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
      await tester.tap(finder.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Pin A'));
    expect(find.text('Clear A'),findsOneWidget);
    expect(snapshots,1);
    await tap(find.text('Fill'));
    final before=Map.of(last);
    expect(before['fill'],1);
    final comparison=find.widgetWithText(AppBar,'Compare');
    await tap(find.text('A/B'));
    expect(snapshots,2);
    expect(comparison,findsNothing);
    // This is a route change, not a photo/edit change. The older request
    // must not put an A/B screen over the user's new Tools sheet.
    await tap(find.byTooltip('Tools'));
    expect(find.text('History'),findsOneWidget);
    pending.complete(png);
    await tester.pumpAndSettle();
    expect(comparison,findsNothing);
    expect(find.text('History'),findsOneWidget);
    expect(last,before);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(find.text('Clear A'),findsOneWidget);
    // A fresh tap can use the already valid cached snapshot.
    await tap(find.text('A/B'));
    expect(comparison,findsOneWidget);
    expect(snapshots,2);
    await tap(find.text('Use A'));
    expect(last['fill'],0);
    expect(find.text('Pin A'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
