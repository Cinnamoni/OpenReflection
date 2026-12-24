// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  for(final previous in [false,true]){
    testWidgets(previous?
      'Empty draft and final PNG fallbacks retain the previous preview and retry':
      'Empty initial PNG fallback reports failure without endless loading and retries',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final empty=Uint8List(0);
      bool fail=!previous;
      Completer<dynamic>? finalReply;
      int renders=0,drafts=0,sends=0;
      Map last={};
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
          case 'source':return [-1,800,1000,1];
          case 'render':
            renders++;last=Map.of(call.arguments as Map);
            if(finalReply!=null)return finalReply!.future;
            return fail?{'bytes':empty,'thumb':png}:previous?{'texture':33,'thumb':png}:{'bytes':png,'thumb':png};
          case 'draft':
            drafts++;
            return fail?(previous?{'bytes':empty}:null):{'texture':22};
          case 'snapshot':return png;
          case 'saveProject':case 'releaseSource':return true;
          case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.pump();await tester.pump(const Duration(milliseconds:400));await tester.pump();
      final oldFrame=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==33);
      final done=find.widgetWithText(TextButton,'Done');
      if(previous){
        await tester.pumpAndSettle();
        expect(oldFrame,findsOneWidget);
        final count=drafts;
        finalReply=Completer<dynamic>();fail=true;
        await tester.tap(find.text('Fill'));await tester.pump();
        await tester.pump(const Duration(milliseconds:200));await tester.pump();
        expect(drafts,greaterThan(count));
        expect(oldFrame,findsOneWidget,reason:'Bad drafts must not replace a good visible frame');
        expect(last['fill'],1);
        finalReply!.complete({'bytes':empty,'thumb':png});finalReply=null;
        await tester.pump();await tester.pump(const Duration(milliseconds:300));await tester.pump();
      }
      expect(find.text('Retry preview'),findsOneWidget,reason:'An empty final PNG is not a successful preview');
      expect(tester.widget<TextButton>(done).onPressed,isNull);
      if(previous){
        expect(oldFrame,findsOneWidget);
      }else{
        expect(find.text('Preview unavailable'),findsOneWidget);
        expect(find.byType(CircularProgressIndicator),findsNothing);
      }
      expect(sends,0);
      // Clear the error snackbar before retrying via the real editor action.
      await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      final count=renders;
      fail=false;
      await tester.tap(find.text('Retry preview'));await tester.pumpAndSettle();
      expect(renders,count+1);
      expect(last['fill'],previous?1:0);
      if(previous){
        expect(oldFrame,findsOneWidget);
      }else{
        expect(find.byWidgetPredicate((w)=>w is Image&&w.image is MemoryImage&&
            (w.image as MemoryImage).bytes.length==png.length),findsOneWidget);
      }
      expect(find.text('Retry preview'),findsNothing);
      expect(tester.widget<TextButton>(done).onPressed,isNotNull);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
