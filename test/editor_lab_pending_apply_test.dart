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
  for(final compact in [false,true]){
    testWidgets('Lab Apply only commits the current verified panel (compact=$compact)',(tester)async{
      tester.view.physicalSize=compact?const Size(320,780):const Size(360,740);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final pending=Completer<Uint8List?>();
      final proofs=<Map>[];
      int renders=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
            'defaultColor':1,'Color':['Off','Skipper','Amber Light'],'Dither':['Profile default','Adaptive',
              'Adaptive ordered','No Dithering'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'optionPreview':case 'snapshot':return png;
          case 'inkProof':
            if(call.arguments['labIndex']!=0)return png;
            proofs.add(Map.of(call.arguments as Map));
            return proofs.length==2?pending.future:png;
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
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
      await tap(find.byTooltip('Tools'));
      final lab=find.text('Lab');
      if(lab.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(lab,150,scrollable:find.byType(Scrollable).last);
      }
      await tap(lab);
      final route=find.widgetWithText(AppBar,'Lab');
      expect(route,findsOneWidget);
      expect(proofs,hasLength(1));
      Finder use(String label)=>compact?find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==label):
        find.widgetWithText(TextButton,label);
      VoidCallback? callback(String label){
        final widget=tester.widget(use(label));
        return widget is IconButton?widget.onPressed:(widget as TextButton).onPressed;
      }
      final before=Map.of(last),count=renders;
      final oldApply=callback('Use A')!;
      // Select a different colour and invoke the still-enabled callback
      // before the loading state paints. The native proof is held.
      tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>).at(1)).onChanged!(2);
      oldApply();
      await tester.pump();await tester.pump(const Duration(milliseconds:150));
      expect(route,findsOneWidget,reason:'A panel with an unavailable new proof must stay in Lab');
      expect(last,before);
      expect(renders,count);
      expect(proofs,hasLength(2));
      expect(proofs.last['Color'],2);
      expect(callback('Use A'),isNull);
      pending.complete(null);await tester.pumpAndSettle();
      final retry=find.byTooltip('Retry preview');
      expect(retry,findsOneWidget);
      oldApply();await tester.pumpAndSettle();
      expect(route,findsOneWidget);
      expect(callback('Use A'),isNull);
      expect(last,before);
      await tap(retry);await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
      expect(proofs,hasLength(3));
      expect(proofs.last,proofs[1]);
      final verifiedA=callback('Use A')!;
      // A callback from the old proof cannot approve a later proof, even
      // when the latest one is now ready.
      oldApply();await tester.pumpAndSettle();
      expect(route,findsOneWidget);
      expect(last,before);
      final grid=tester.getRect(find.byType(GridView));
      await tester.tapAt(grid.topLeft+Offset(grid.width*.75,grid.height*.25));
      await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
      expect(callback('Use B'),isNotNull);
      verifiedA();await tester.pumpAndSettle();
      expect(route,findsOneWidget);
      expect(last,before);
      await tester.tapAt(grid.topLeft+Offset(grid.width*.25,grid.height*.25));
      await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
      await tap(use('Use A'));
      expect(route,findsNothing);
      expect(last['Color'],2);
      expect(renders,count+1);
      for(final entry in before.entries){
        if(entry.key!='Color')expect(last[entry.key],entry.value);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
