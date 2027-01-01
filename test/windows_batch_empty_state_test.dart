// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (language,fail) in [('en',false),('ar',true)])
    testWidgets('Windows batch queue distinguishes loading, empty and unavailable ($language, fail=$fail)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final held=Completer<String?>(),calls=<String>[];
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
          case 'projects':case 'list':return [];
          case 'desktopBatchQueue':return held.future;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last,app.tr('Batch processing'));await tester.pumpAndSettle();
      await tester.tap(find.text(app.tr('Batch processing')).last);
      final loading=find.byKey(const ValueKey('windows-batch-loading'));
      // The palette dismisses before launching Batch. The subsequent held
      // queue read leaves the busy bar animating, so pump the route handoff
      // explicitly rather than using pumpAndSettle on that busy state.
      for(int i=0;i<20&&loading.evaluate().isEmpty;i++){
        await tester.pump(const Duration(milliseconds:100));
      }
      final empty=find.byKey(const ValueKey('windows-batch-empty'));
      final error=find.byKey(const ValueKey('windows-batch-error'));
      final status=find.byKey(const ValueKey('windows-batch-status'));
      final add=find.byKey(const ValueKey('windows-batch-add'));
      expect(loading,findsOneWidget);expect(empty,findsNothing);expect(error,findsNothing);
      expect(find.descendant(of:status,matching:find.text(app.tr('Checking…'))),findsOneWidget);
      expect(tester.widget<FilledButton>(add).onPressed,isNull);
      expect(calls.where((c)=>c=='desktopBatchQueue'),hasLength(1));
      if(fail)held.completeError(PlatformException(code:'desktop',message:'Batch queue is too large. Existing file retained.'));
      else held.complete(null);
      await tester.pumpAndSettle();
      expect(loading,findsNothing);
      expect(empty,fail?findsNothing:findsOneWidget);
      expect(error,fail?findsOneWidget:findsNothing);
      expect(tester.widget<FilledButton>(add).onPressed,fail?isNull:isNotNull);
      if(fail){
        expect(find.descendant(of:error,matching:find.textContaining('Existing file retained.')),findsOneWidget);
        expect(find.descendant(of:status,matching:find.text(app.tr('Unavailable'))),findsOneWidget);
      }
      tester.view.physicalSize=const Size(500,320);tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      final state=fail?error:empty;
      if(state.evaluate().isEmpty)await tester.scrollUntilVisible(state,80,
        scrollable:find.descendant(of:find.byKey(const PageStorageKey('batch-compact')),matching:find.byType(Scrollable)).first,
        maxScrolls:40);
      await tester.ensureVisible(state);await tester.pumpAndSettle();
      expect(tester.getRect(state).overlaps(const Rect.fromLTWH(0,0,500,320)),isTrue);
      expect(tester.takeException(),isNull);
      expect(calls.where((c)=>['saveDesktopBatchQueue','chooseBatchPhotos','renderBatchItem'].contains(c)),isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
