// SPDX-License-Identifier: GPL-3.0-only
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
  for(final direct in [false,true]){
    for(final empty in [false,true]){
      testWidgets('${direct?'Editor Tools Send':'Ready Send'} retries a ${empty?'zero-length':'missing'} snapshot without starting a transfer',(tester)async{
        tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final png=onePixelPng();
        bool fail=true;
        int snapshots=0,sends=0;
        messenger.setMockMethodCallHandler(app.bridge,(call)async{
          switch(call.method){
            case 'catalog':return {
              'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':[
                'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':'en',
              'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
              'projectTags':'{}',
            };
            case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}','confirmSend':false};
            case 'projects':return [];
            case 'pick':return true;
            case 'source':return [11,800,1000,1];
            case 'render':return {'texture':33,'thumb':png};
            case 'draft':return {'texture':22};
            case 'snapshot':snapshots++;return fail?(empty?Uint8List(0):null):png;
            case 'saveProject':case 'releaseSource':return true;
            case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
          }
          return null;
        });
        app.main();await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
        if(!direct){
          await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pumpAndSettle();
          expect(find.text('Send photo'),findsOneWidget);
        }
        Future<void> send()async{
          if(direct){
            await tester.tap(find.byTooltip('Tools'));await tester.pumpAndSettle();
            await tester.tap(find.text('Send'));await tester.pumpAndSettle();
          }else{
            await tester.tap(find.byKey(const ValueKey('gallery-send')));await tester.pumpAndSettle();
          }
        }
        final count=snapshots;
        await send();
        expect(sends,0,reason:'A missing image must not auto-start a transfer');
        expect(find.byType(app.Review),findsNothing);
        expect(find.text('Preview unavailable'),findsOneWidget);
        expect(snapshots,count+1);
        // A failed/empty snapshot must never be cached. Retrying the same
        // editor state should make a fresh native request and send once.
        fail=false;
        // Let the error banner leave the bottom action area.
        await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
        await send();
        expect(snapshots,count+2);
        expect(find.byType(app.Review),findsOneWidget);
        expect(sends,1);
        expect(tester.takeException(),isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
