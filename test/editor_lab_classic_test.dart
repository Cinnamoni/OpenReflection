// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final uncalibrated in [false,true])
  testWidgets('Lab Classic and the Looks picker apply identical neutral recipes (uncalibrated=$uncalibrated)',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final previews=<Map>[];
    final labProofs=<Map>[];
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'defaultProfile':'Anime'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return png;
        case 'optionPreview':previews.add(Map.of(call.arguments as Map));return png;
        case 'inkProof':
          final args=Map.of(call.arguments as Map);
          if(args.containsKey('labIndex'))labProofs.add(args);
          return png;
        case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    expect(last['Profile'],1);
    if(uncalibrated){
      await tap(find.text(app.tr('Color')));
      await tap(find.byTooltip('Colour options'));
      await tap(find.byKey(const ValueKey('option-choice-Color')));
      await tap(find.text('Uncalibrated'));
      await tap(find.byKey(const ValueKey('option-done')));
    }
    expect(last['Color'],uncalibrated?0:1);
    if(uncalibrated)await tap(find.text('Frame'));
    await tap(find.text('Fill'));
    await tap(find.byTooltip('Rotate'));
    await tap(find.byTooltip('Frame options'));
    await tap(find.text('Border'));
    await tap(find.byTooltip('Border +1'));
    expect(last['Border'],1);
    await tap(find.byTooltip('Tools'));
    final simulation=find.text('Simulation');
    if(simulation.hitTestable().evaluate().isEmpty){
      await tester.scrollUntilVisible(simulation,150,scrollable:find.byType(Scrollable).last);
    }
    await tap(simulation);
    await tap(find.text('Warm'));
    await tap(find.text('1 m'));
    await tap(find.text('Preview on frame'));
    expect(last['paper'],1);
    expect(last['light'],1);
    expect(last['distanceSim'],2);
    await tap(find.text('Adjust'));
    await tap(find.byTooltip('Brightness +1'));
    expect(last['Brightness'],1);
    final before=Map.of(last);
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Lab'));
    expect(find.widgetWithText(AppBar,'Lab'),findsOneWidget);
    await tap(find.byType(DropdownButton<int>).first);
    await tap(find.text('Profile · Classic'));
    final proof=Map.of(labProofs.last);
    expect(proof['labIndex'],0);
    expect(proof['Profile'],0);
    await tap(find.text('Use A'));
    final fromLab=Map.of(last);
    expect(fromLab['Profile'],0);
    await tap(find.byTooltip('Undo'));
    expect(last,before);
    await tap(find.text('Looks'));
    await tap(find.byTooltip('Looks options'));
    await tap(find.byKey(const ValueKey('option-choice-Profile')));
    final classic=find.text('Classic');
    if(classic.hitTestable().evaluate().isEmpty){
      await tester.scrollUntilVisible(classic,150,scrollable:find.byType(Scrollable).last);
    }
    await tap(classic);
    expect(previews.where((p)=>p['Profile']==0).isNotEmpty,isTrue);
    for(final proof in previews.where((p)=>p['Profile']==0)){
      expect(proof['Border'],before['Border']);
      expect(proof['light'],before['light']);
      expect(proof['distanceSim'],before['distanceSim']);
    }
    await tap(find.byKey(const ValueKey('option-done')));
    expect(last['Profile'],0);
    expect(last['Brightness'],0);
    expect(last['Color'],uncalibrated?0:1);
    expect(fromLab['Brightness'],last['Brightness'],reason:'Classic in Lab must reset neutral adjustments just like the Looks picker');
    expect(proof['paper'],0,reason:'Lab intentionally uses a standard-palette proof');
    for(final entry in last.entries){
      expect(fromLab[entry.key],entry.value,reason:'Applied Lab recipe ${entry.key}');
      if(entry.key!='paper'&&entry.key!='deferThumbnail'){
        expect(proof[entry.key],entry.value,reason:'Lab proof recipe ${entry.key}');
      }
    }
    for(final key in ['x','y','zoom','rotation','flip','fill','Border','paper','light','distanceSim']){
      expect(last[key],before[key],reason:'Classic changes the look, not the selected frame setting $key');
    }
    await tap(find.byTooltip('Undo'));
    expect(last,before);
    await tap(find.byTooltip('Redo'));
    expect(last['Profile'],0);
    expect(last['Border'],before['Border']);
    expect(last['light'],before['light']);
    expect(last['distanceSim'],before['distanceSim']);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
