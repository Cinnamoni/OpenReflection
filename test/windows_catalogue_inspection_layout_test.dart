// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadLanguagePacks);
  for(final language in ['en','ar']){
    testWidgets('Windows catalogue inspection gives artwork room and keeps compact actions reachable ($language)',(tester)async{
      tester.view.physicalSize=const Size(1440,960);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(()=>app.selectAppLanguage('en'));
      final png=onePixelPng(),pending=Completer<Uint8List?>();
      int proofs=0,renders=0,writes=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Skipper Balanced','Skipper Refined','Skipper Ideal'],
            'Color':['Off','Skipper','Skipper Refined','Ideal'],'defaultColor':1,
            'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':language};
          case 'settings':return {'hardware':'skipper','presets':'{}','appearance':'Dark',
            'proEdit':true,'animationMode':'Off','motionConstrained':false};
          case 'projects':case 'list':case 'smartImage':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;return {'texture':33,'thumb':png};
          case 'draft':return {'texture':22};
          case 'snapshot':return png;
          case 'saveProject':writes++;return true;
          case 'optionPreview':
            if((call.arguments as Map)['previewWidth']==600){
              proofs++;if(proofs==1)return pending.future;
            }
            return png;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      Finder by(String key)=>find.byKey(ValueKey(key));
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      try{
        app.main();await tester.pumpAndSettle();await tap(by('home-choose-photo'));
        await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
        await tap(by('windows-editor-choice-Profile'));
        final field=find.descendant(of:by('option-search'),matching:find.byType(TextField));
        await tester.enterText(field,'Skipper Refined');await tester.pumpAndSettle();
        final option=find.descendant(of:find.byWidgetPredicate((w)=>w.key==const ValueKey('option-list')||
          w.key==const ValueKey('option-grid')),matching:find.byKey(const ValueKey(2)));
        expect(option,findsOneWidget);
        await tester.ensureVisible(option);await tester.pumpAndSettle();
        final beforeRenders=renders,beforeWrites=writes;
        await tester.longPress(option);await tester.pump();
        final dialog=find.ancestor(of:by('catalogue-proof-busy'),matching:find.byType(Dialog));
        expect(dialog,findsOneWidget);
        final frame=find.descendant(of:dialog,matching:find.byType(AspectRatio));
        final reading=find.descendant(of:dialog,matching:find.byType(SingleChildScrollView));
        final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Apply')));
        final back=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Back')));
        expect(proofs,1);expect(tester.widget<FilledButton>(apply).onPressed,isNull);
        final direction=language=='ar'?TextDirection.rtl:TextDirection.ltr;
        expect(Directionality.of(tester.element(dialog)),direction);
        tester.view.physicalSize=const Size(1000,760);
        await tester.pump();await tester.pump(const Duration(milliseconds:200));
        final proof=tester.getRect(frame),details=tester.getRect(reading),
          a=tester.getRect(apply),b=tester.getRect(back);
        expect(proof.height,greaterThan(400));
        expect(proof.width,greaterThan(300));
        if(direction==TextDirection.ltr){
          expect(details.right,lessThan(proof.left));expect(b.right,lessThan(a.left));
          expect(a.right,greaterThan(900));
        }else{
          expect(proof.right,lessThan(details.left));expect(a.right,lessThan(b.left));
          expect(a.left,lessThan(100));
        }
        expect(a.width,lessThan(200));expect(b.width,lessThan(200));
        expect(a.bottom,b.bottom);
        tester.view.physicalSize=const Size(480,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pump();await tester.pump(const Duration(milliseconds:200));
        List<Rect> positions()=>[tester.getRect(frame),tester.getRect(apply),tester.getRect(back)];
        final compact=positions();
        expect(compact.first.height,greaterThan(90));
        for(final r in compact){
          expect(r.left,greaterThanOrEqualTo(0));expect(r.right,lessThanOrEqualTo(480));
          expect(r.top,greaterThanOrEqualTo(0));expect(r.bottom,lessThanOrEqualTo(340));
        }
        expect(back.hitTestable(),findsOneWidget);
        expect(compact[0].overlaps(compact[1]),isFalse);
        expect(compact[0].overlaps(compact[2]),isFalse);
        pending.complete(Uint8List(0));await tester.pumpAndSettle();
        expect(positions(),compact);
        expect(tester.widget<FilledButton>(apply).onPressed,isNull);
        expect(tester.takeException(),isNull);
        final retry=find.descendant(of:dialog,matching:by('catalogue-proof-retry'));
        expect(find.descendant(of:retry,matching:find.text(app.tr('Retry preview'))),findsOneWidget);
        expect(retry.hitTestable(),findsOneWidget);
        await tester.tap(retry);await settleCatalogueProof(tester);
        expect(positions(),compact);expect(proofs,2);
        expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
        expect(apply.hitTestable(),findsOneWidget);
        expect(renders,beforeRenders);expect(writes,beforeWrites);
        await tap(back);
        expect(dialog,findsNothing);
        expect(renders,beforeRenders);expect(writes,beforeWrites);
        expect(tester.takeException(),isNull);
      }finally{
        if(!pending.isCompleted)pending.complete(null);
        await tester.pumpWidget(const SizedBox.shrink());app.selectAppLanguage('en');
      }
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
