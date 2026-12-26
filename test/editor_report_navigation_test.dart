// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  testWidgets('Late rendering diagnostics cannot interrupt Lab and can retry a missing report',
      (tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<Map?>();
    final report={'image':png,'accuracy':png,'crop':png,'bands':[60000,30000,18000,12000],'counts':[320000,320000,320000,320000,320000,320000],
      'outside':10000,'black':100,'white':100,'changes':20000,'error':.123};
    int reports=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','advanced':true,
          'Profile':['Default','Anime','Manga','People'],'defaultColor':1,
          'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive',
          'Adaptive ordered','No Dithering'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':case 'inkProof':return png;
        case 'renderReport':
          reports++;
          if(reports==1)return pending.future;
          if(reports==2)return null;
          return report;
        case 'render':case 'draft':return {'texture':1200,'width':1200,'resize':'cached',
          'prepared':true,'processing':10,'display':1};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
      await tester.tap(finder.last);await tester.pumpAndSettle();
    }
    Future<void> tool(String name)async{
      await tap(find.byTooltip('Tools'));
      final target=find.text(name);
      if(target.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(target,150,scrollable:find.byType(Scrollable).last);
      }
      await tap(target);
    }
    await tap(find.text('Choose photo'));
    await tool('Report');expect(reports,1);
    // Report computation can be slow. The editor remains usable while it
    // runs, so a later navigation must take precedence over its response.
    await tap(find.byTooltip('Tools'));
    final reportTile=find.widgetWithText(ListTile,'Report');
    if(reportTile.hitTestable().evaluate().isEmpty){
      await tester.scrollUntilVisible(reportTile,150,scrollable:find.byType(Scrollable).last);
    }
    await tester.ensureVisible(reportTile);await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(reportTile).onTap,isNull);
    expect(find.text('Preparing…'),findsOneWidget);
    if(find.text('Lab').hitTestable().evaluate().isEmpty){
      await tester.scrollUntilVisible(find.text('Lab'),-150,scrollable:find.byType(Scrollable).last);
    }
    await tap(find.text('Lab'));
    final lab=find.widgetWithText(AppBar,'Lab');
    expect(lab,findsOneWidget);
    pending.complete(report);await tester.pumpAndSettle();
    expect(lab.hitTestable(),findsOneWidget);
    expect(find.textContaining('Mean weighted OKLab error'),findsNothing);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tool('Report');expect(reports,2);
    expect(find.text('Preview unavailable'),findsOneWidget);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    await tool('Report');expect(reports,3);
    expect(find.textContaining('Mean weighted OKLab error'),findsOneWidget);
    await tap(find.text('Colour accuracy'));
    expect(find.text('Very large'),findsOneWidget);
    expect(find.text('50.0%'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
