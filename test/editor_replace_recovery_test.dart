// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  for(final recoveryFails in [false,true])
  testWidgets('Failed Replace restores the saved source or safely returns Home ($recoveryFails)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final sourceReply=Completer<List<dynamic>>();
    final savedState=jsonEncode({'edit':{...app.editorDefaults(1),'Brightness':14},
      'past':[],'future':[]});
    final renders=<({String source,Map edit})>[];
    final writes=<Map>[];
    int epoch=0,opens=0,picks=0;
    String nativeSource='';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'languageCode':'en','Dither':['Profile default'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'projectTags':'{}'};
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}','confirmSend':true};
        case 'projects':return [['a',1700000000000,png]];
        case 'openProject':
          expect(call.arguments,'a');opens++;
          if(recoveryFails&&opens==2)throw PlatformException(code:'restore_failed');
          nativeSource='original';epoch++;return savedState;
        case 'pick':
          // Like FlutterHome.readPhoto(), true means the native source has
          // already changed and the previously approved raster is invalidated.
          picks++;nativeSource='replacement';epoch++;return true;
        case 'source':
          if(nativeSource=='replacement')return sourceReply.future;
          return [11,800,1000,epoch];
        case 'render':
          renders.add((source:nativeSource,edit:Map.of(call.arguments as Map)));
          return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
        case 'saveProject':
          final args=Map.of(call.arguments as Map);
          writes.add(args);
          return args['epoch']==epoch&&nativeSource=='original';
        case 'releaseSource':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));await tester.pumpAndSettle();
    expect(renders.last.source,'original');
    expect(renders.last.edit['Brightness'],14);
    final before=renders.length;
    await tester.tap(find.text('Replace'));await tester.pump();
    expect(picks,1);expect(nativeSource,'replacement');
    final edit=find.widgetWithText(TextButton,'Edit');
    // A pending replacement cannot expose the old editor over the new native source.
    final editEnabledWhilePending=tester.widget<TextButton>(edit).onPressed!=null;
    sourceReply.complete([11,0,1000,epoch]);await tester.pumpAndSettle();
    expect(find.text('Could not open photo'),findsOneWidget);
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(opens,2,reason:'cancel must reload the previously saved native source');
    expect(editEnabledWhilePending,isFalse);
    if(recoveryFails){
      expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
      expect(find.byKey(const ValueKey('gallery-send')),findsNothing);
      expect(renders.length,before,reason:'never render the old edit on the replacement');
      await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
      expect(opens,3);expect(find.text('Done'),findsOneWidget);
    }else{
      expect(nativeSource,'original');
      expect(renders.length,before+1);
      expect(find.text('Final frame preview'),findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const ValueKey('gallery-send'))).onPressed,isNotNull);
    }
    expect(renders.last.source,'original');
    expect(renders.last.edit['Brightness'],14);
    expect(writes.last['id'],'a');expect(writes.last['epoch'],epoch);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
