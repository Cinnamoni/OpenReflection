// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  for(final leave in [false,true])testWidgets(leave?
      'A pending Settings snapshot cannot reopen Settings after Home':
      'Repeated Settings taps while preparing open only one workspace',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Completer<dynamic>? gate;
    int snapshots=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {
          'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':[
            'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':'en',
          'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
          'projectTags':'{}',
        };
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}'};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'render':return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'snapshot':snapshots++;return gate==null?png:gate!.future;
        case 'saveProject':case 'releaseSource':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pumpAndSettle();
    expect(find.text('Send photo'),findsOneWidget);
    gate=Completer<dynamic>();
    final count=snapshots;
    final settings=find.text('Settings');
    if(settings.hitTestable().evaluate().isEmpty)await tester.ensureVisible(settings);
    await tester.pumpAndSettle();
    expect(settings.hitTestable(),findsOneWidget);
    await tester.tap(settings);await tester.pump();
    expect(snapshots,count+1);
    if(leave){
      await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    }else{
      await tester.tap(settings,warnIfMissed:false);await tester.pump();
    }
    gate!.complete(png);gate=null;
    await tester.pumpAndSettle();
    if(leave){
      expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
      expect(find.byType(app.Workspace),findsNothing);
      await tester.tap(find.byTooltip('Settings'));await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar,'Settings'),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    }else{
      expect(find.widgetWithText(AppBar,'Settings'),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.text('Send photo'),findsOneWidget,reason:'One Back should return to the photo, not another Settings page');
      expect(snapshots,count+1);
      expect(find.byType(app.Workspace,skipOffstage:false),findsNothing);
      // A completed visit must not prevent reopening Settings.
      if(settings.hitTestable().evaluate().isEmpty)await tester.ensureVisible(settings);
      await tester.pumpAndSettle();
      expect(settings.hitTestable(),findsOneWidget);
      await tester.tap(settings);await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar,'Settings'),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.text('Send photo'),findsOneWidget);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
