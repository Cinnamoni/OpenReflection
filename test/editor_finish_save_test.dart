// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  for(final action in ['Done','compact Done','Android Back'])testWidgets(
      '$action keeps the editor open until the edited project is saved',(tester)async{
    tester.view.physicalSize=action=='compact Done'?const Size(320,780):const Size(360,740);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=action=='compact Done'?2:1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng();
    final writes=<Map>[];
    Map? saved,heldEdit;
    Map last={};
    Completer<bool>? gate;
    Completer<List<dynamic>>? autoGate;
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
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
        case 'smartImage':return autoGate==null?null:autoGate!.future;
        case 'saveProject':
          final edit=Map.of(call.arguments as Map);writes.add(edit);
          if(gate!=null){heldEdit=edit;if(!await gate!.future)return false;}
          saved=edit;return true;
        case 'releaseSource':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('home-choose-photo')));
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    expect(saved,isNotNull);
    expect(jsonDecode(saved!['state'])['edit']['fill'],0);
    final id=saved!['id'];
    if(action=='Android Back'){
      // Back must still cancel Auto first, without navigating or saving.
      final before=Map.of(last),count=writes.length;
      autoGate=Completer<List<dynamic>>();
      await tester.tap(find.text('Auto'));await tester.pump();
      await tester.pump(const Duration(milliseconds:100));
      expect(find.byTooltip('Cancel Auto'),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.byTooltip('Cancel Auto'),findsNothing);
      expect(find.text('Send photo'),findsNothing);
      autoGate!.complete([{'profile':'Anime','color':'Skipper','Brightness':8}]);
      await tester.pumpAndSettle();
      expect(last,before);
      expect(writes.length,count);
      autoGate=null;
    }
    final initial=writes.length;
    // Deliberately change an already saved edit. Let the final preview settle,
    // but do not advance to the 320ms debounce.
    await tester.tap(find.text('Fill'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:150));
    await tester.pump();
    expect(last['fill'],1);
    expect(writes.length,initial);
    final done=action=='compact Done'?find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Done'):find.widgetWithText(TextButton,'Done');
    Future<void> finish()async{
      if(action=='Android Back'){await tester.binding.handlePopRoute();}
      else{expect(done.hitTestable(),findsOneWidget);await tester.tap(done);}
      await tester.pump();
    }
    gate=Completer<bool>();
    await finish();
    expect(heldEdit,isNotNull);
    expect(heldEdit!['id'],id);
    expect(jsonDecode(heldEdit!['state'])['edit']['fill'],1);
    expect(find.text('Send photo'),findsNothing,reason:'Stay in the editor while the flush is unresolved');
    expect(find.byTooltip('Undo'),findsOneWidget);
    expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Undo')).onPressed,isNull);
    final doneWidget=tester.widget(done);
    expect(doneWidget is IconButton?doneWidget.onPressed:(doneWidget as TextButton).onPressed,isNull);
    // Back and Done cannot trigger another navigation/save while waiting.
    await tester.binding.handlePopRoute();await tester.pump();
    expect(writes.length,initial+1);
    expect(find.text('Send photo'),findsNothing);
    gate!.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Could not save project. Please try again.'),findsOneWidget);
    expect(find.text('Send photo'),findsNothing);
    expect(find.byTooltip('Undo'),findsOneWidget);
    expect(last['fill'],1);
    expect(jsonDecode(saved!['state'])['edit']['fill'],0);
    // Successful retry saves the same unsaved edit and transitions once.
    gate=null;
    await finish();await tester.pumpAndSettle();
    expect(find.text('Send photo'),findsOneWidget);
    expect(writes.length,initial+2);
    expect(saved!['id'],id);
    expect(jsonDecode(saved!['state'])['edit']['fill'],1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
