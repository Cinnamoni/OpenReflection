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
  for(final hardware in ['other','skipper']){
    testWidgets('Review image settings cannot leave a pending share ($hardware)',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng(),share=Completer<bool>();
      int shares=0,sends=0,renders=0;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {
            'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':[
              'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':'en',
            'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
            'projectTags':'{}',
          };
          case 'settings':return {'hardware':hardware,'appearance':'Dark','presets':'{}','confirmSend':true};
          case 'projects':return [];
          case 'pick':return true;
          case 'source':return [11,800,1000,1];
          case 'render':renders++;return {'texture':33,'thumb':png};
          case 'draft':return {'texture':22};
          case 'snapshot':return png;
          case 'saveProject':case 'releaseSource':return true;
          case 'sharePhoto':shares++;expect(call.arguments,false);return share.future;
          case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('gallery-send')));await tester.pumpAndSettle();
      expect(find.byType(app.Review),findsOneWidget);
      final summary=find.byTooltip('Image settings');
      expect(summary.hitTestable(),findsOneWidget);
      final before=renders;
      await tester.tap(find.byKey(ValueKey(hardware=='other'?'transfer-primary':'transfer-share')));
      await tester.pumpAndSettle();
      expect(shares,1);
      expect(sends,0);
      // The share encoder is still running. The review already blocks Back
      // and Send/Share; image settings must not provide a way around that.
      await tester.tap(summary,warnIfMissed:false);await tester.pumpAndSettle();
      final opened=find.byType(BottomSheet).evaluate().isNotEmpty;
      if(opened){
        await tester.tap(find.text('Strength'));await tester.pumpAndSettle();
      }
      expect(find.byType(app.Review),findsOneWidget,
        reason:'Image settings must not navigate away while the native share is pending');
      expect(opened,isFalse,reason:'The settings chooser must be disabled while sharing');
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.byType(app.Review),findsOneWidget);
      expect(renders,before);
      expect(shares,1);
      share.complete(hardware=='other');await tester.pumpAndSettle();
      if(hardware=='skipper'){
        expect(find.text('Could not share image. Try again.'),findsOneWidget);
        await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      }
      // Restore the actual editable entry point immediately on completion.
      await tester.tap(summary);await tester.pumpAndSettle();
      expect(find.byType(BottomSheet),findsOneWidget);
      await tester.tap(find.text('Strength'));await tester.pumpAndSettle();
      expect(find.byType(app.Review),findsNothing);
      expect(find.byTooltip('Pattern intensity −1'),findsOneWidget);
      await tester.tap(find.byTooltip('Pattern intensity −1'));await tester.pumpAndSettle();
      expect(renders,before+1);
      expect(shares,1);
      expect(sends,0);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
