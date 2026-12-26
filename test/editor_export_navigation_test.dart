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
  for(final review in [false,true]){
    testWidgets('${review?'Review':'Ready'} keeps the exported photo unchanged until PNG export returns',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng(),export=Completer<bool>(),star=Completer<bool>();
      int batches=0,exports=0,sends=0,renders=0,releases=0,stars=0;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {
            'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':[
              'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':'en',
            'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
            'projectTags':'{}',
          };
          case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}','confirmSend':true};
          case 'projects':return [];
          case 'pick':return true;
          case 'source':return [11,800,1000,1];
          case 'render':renders++;return {'texture':33,'thumb':png};
          case 'draft':return {'texture':22};
          case 'snapshot':return png;
          case 'saveProject':return true;
          case 'releaseSource':releases++;return true;
          case 'star':stars++;return star.future;
          case 'batchZip':
            batches++;
            final recipe=call.arguments as Map;
            expect(recipe['zoom'],1);
            expect(recipe['rotation'],0);
            expect(recipe.keys.where((k)=>k.toString().startsWith('@')),isEmpty);
            return 2;
          case 'export':
            exports++;expect(call.arguments,false);
            return exports==1?export.future:true;
          case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pumpAndSettle();
      if(review){await tester.tap(find.byKey(const ValueKey('gallery-send')));await tester.pumpAndSettle();}
      final renderCount=renders;
      final menu=find.byType(PopupMenuButton<String>);
      expect(menu,findsOneWidget);
      Future<void> startAction(String label)async{
        await tester.tap(menu);await tester.pumpAndSettle();
        await tester.tap(find.text(label));await tester.pumpAndSettle();
      }
      if(!review){
        await startAction('Batch export');
        await tester.tap(find.descendant(of:find.byType(AlertDialog),matching:find.byType(FilledButton)));
        await tester.pumpAndSettle();
        expect(batches,1);expect(renders,renderCount);expect(sends,0);
      }
      await startAction('Export PNG');
      expect(exports,1);
      if(review){
        await tester.tap(find.byTooltip('Image settings'),warnIfMissed:false);await tester.pumpAndSettle();
        if(find.byType(BottomSheet).evaluate().isNotEmpty){
          await tester.tap(find.text('Strength'));await tester.pumpAndSettle();
        }
        expect(find.byType(app.Review),findsOneWidget,
          reason:'Review must not navigate away from the image being exported');
        expect(find.byType(BottomSheet),findsNothing);
        expect(tester.widget<FilledButton>(find.byKey(const ValueKey('transfer-primary'))).onPressed,isNull);
      }else{
        await tester.tap(find.text('Edit'),warnIfMissed:false);await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('gallery-send')),findsOneWidget,
          reason:'Do not reopen editable controls while native export is pending');
        expect(find.byTooltip('Undo'),findsNothing);
        expect(tester.widget<FilledButton>(find.byKey(const ValueKey('gallery-send'))).onPressed,isNull);
        expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Home')).onPressed,isNull);
      }
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isFalse);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      if(review){expect(find.byType(app.Review),findsOneWidget);}
      else{expect(find.text('Send photo'),findsOneWidget);}
      expect(renders,renderCount);expect(releases,0);expect(sends,0);expect(stars,0);
      // A cancelled file picker must release the gate without reporting success.
      export.complete(false);await tester.pumpAndSettle();
      expect(find.text('PNG exported'),findsNothing);
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
      await startAction('Export PNG');
      expect(exports,2);expect(find.text('PNG exported'),findsOneWidget);
      await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      // Saving a rendered favourite uses the same approved-raster gate.
      await startAction('Save to Favourites');
      expect(stars,1);
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isFalse);
      final primary=find.byKey(ValueKey(review?'transfer-primary':'gallery-send'));
      expect(tester.widget<FilledButton>(primary).onPressed,isNull);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      if(review){expect(find.byType(app.Review),findsOneWidget);}
      else{expect(find.byKey(const ValueKey('gallery-send')),findsOneWidget);}
      star.complete(true);await tester.pumpAndSettle();
      expect(find.text('Saved to Favourites'),findsOneWidget);
      await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
      if(review){
        await tester.tap(find.byTooltip('Image settings'));await tester.pumpAndSettle();
        await tester.tap(find.text('Strength'));await tester.pumpAndSettle();
        expect(find.byType(app.Review),findsNothing);
        expect(find.byTooltip('Pattern intensity −1'),findsOneWidget);
      }else{
        final edit=find.widgetWithText(TextButton,'Edit');
        expect(tester.widget<TextButton>(edit).onPressed,isNotNull);
        await tester.ensureVisible(edit);await tester.pumpAndSettle();
        expect(edit.hitTestable(),findsOneWidget);
        await tester.tap(edit);await tester.pumpAndSettle();
        expect(find.byTooltip('Undo'),findsOneWidget);
      }
      expect(exports,2);expect(sends,0);expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  for(final arrivingDuring in [false,true])
  testWidgets(arrivingDuring?'An automatic update cannot navigate over a pending batch export':
      'An existing update notification respects a pending batch export',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),batch=Completer<int>(),check=Completer<Map>();
    int batches=0,releases=0,updatePages=0;
    final update={'automatic':true,'supported':true,'installed':'3.27','version':'3.28','phase':'idle'};
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async{
      if(call.method=='check')return check.future;
      if(call.method=='status')updatePages++;
      return update;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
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
        case 'snapshot':return png;
        case 'saveProject':return true;
        case 'releaseSource':releases++;return true;
        case 'batchZip':batches++;return batch.future;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pumpAndSettle();
    if(!arrivingDuring){
      check.complete(update);await tester.pumpAndSettle();
      expect(find.text('View update'),findsOneWidget);
    }
    await tester.tap(find.byType(PopupMenuButton<String>));await tester.pumpAndSettle();
    await tester.tap(find.text('Batch export'));await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photos'));await tester.pumpAndSettle();
    expect(batches,1);
    if(arrivingDuring){check.complete(update);await tester.pumpAndSettle();}
    // An earlier notification may still be visible when ZIP work is pending.
    final action=find.text('View update');
    if(arrivingDuring){
      expect(action,findsNothing);
    }else{
      expect(action,findsOneWidget);
      await tester.tap(action);await tester.pumpAndSettle();
    }
    expect(updatePages,0);
    expect(find.byType(app.SoftwareUpdates),findsNothing);
    expect(find.text('Send photo'),findsOneWidget);
    expect(tester.widget<PopupMenuButton<String>>(find.byType(PopupMenuButton<String>)).enabled,isFalse);
    expect(releases,0);
    batch.complete(2);await tester.pumpAndSettle();
    expect(find.text('2 PNG · ZIP'),findsOneWidget);
    expect(tester.widget<PopupMenuButton<String>>(find.byType(PopupMenuButton<String>)).enabled,isTrue);
    // A subsequent foreground check can announce the same release once the gate clears.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    expect(find.text('View update'),findsOneWidget);
    await tester.tap(find.text('View update'));await tester.pumpAndSettle();
    expect(updatePages,1);expect(find.byType(app.SoftwareUpdates),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
