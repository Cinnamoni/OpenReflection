// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])
    testWidgets('Windows batch queue groups run, configuration and cleanup actions ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const catalogue={'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
        'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
      final identity=jsonEncode([catalogue['Profile'],catalogue['Color'],catalogue['Dither'],
        catalogue['Mono'],null,null]);
      var saved=app.encodeDesktopBatchQueue([
        app.DesktopBatchJob('C:/photos/done.png','C:/out',identity,{'Profile':1},state:'Completed',output:'C:/out/done.png'),
        app.DesktopBatchJob('C:/photos/retry.png','C:/out',identity,{'Profile':1},state:'Failed',error:'Export failed'),
        app.DesktopBatchJob('C:/photos/old.png','C:/out','old',{'Profile':1},state:'Failed',error:'Catalogue changed'),
        app.DesktopBatchJob('C:/photos/queued.png','C:/out',identity,{'Profile':1}),
      ]);
      final initial=saved;int writes=0;final unexpected=<String>[];
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {...catalogue,'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
          case 'projects':case 'list':return [];
          case 'desktopBatchQueue':return saved;
          case 'saveDesktopBatchQueue':saved=call.arguments as String;writes++;return true;
          case 'renderBatchItem':case 'cancelBatchItem':case 'desktopBatchProgressSave':
            unexpected.add(call.method);return null;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last,app.tr('Batch processing'));await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('windows-palette-batchWorkspace')));await tester.pumpAndSettle();
      final run=find.byKey(const ValueKey('windows-batch-run-commands'));
      final config=find.byKey(const ValueKey('windows-batch-config-commands'));
      final queue=find.byKey(const ValueKey('windows-batch-queue-commands'));
      final toolbar=find.byKey(const ValueKey('windows-batch-toolbar'));
      final status=find.byKey(const ValueKey('windows-batch-status'));
      expect(find.descendant(of:run,matching:find.byKey(const ValueKey('windows-batch-add'))),findsOneWidget);
      expect(find.descendant(of:run,matching:find.text(app.tr('Start batch'))),findsOneWidget);
      expect(find.descendant(of:config,matching:find.text(app.tr('Batch rename'))),findsOneWidget);
      expect(find.descendant(of:config,matching:find.text(app.tr('Export presets'))),findsOneWidget);
      Finder housekeeping(String label)=>find.descendant(of:queue,matching:find.widgetWithText(TextButton,app.tr(label)));
      for(final label in ['Retry failed','Clear completed','Clear all'])expect(housekeeping(label),findsOneWidget);
      expect(tester.getRect(run).overlaps(tester.getRect(config)),isFalse);
      expect(tester.getRect(config).overlaps(tester.getRect(queue)),isFalse);
      expect(tester.getRect(toolbar).overlaps(tester.getRect(status)),isFalse);
      tester.view.physicalSize=const Size(640,380);tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      expect(tester.getRect(config).top,greaterThanOrEqualTo(tester.getRect(run).bottom));
      expect(tester.getRect(queue).top,greaterThanOrEqualTo(tester.getRect(config).bottom));
      expect(tester.getRect(status).top,greaterThanOrEqualTo(tester.getRect(toolbar).bottom));
      expect(Directionality.of(tester.element(queue)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
      expect(writes,0);expect(saved,initial);expect(tester.takeException(),isNull);
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
      }
      await tap(housekeeping('Retry failed'));
      expect(app.readDesktopBatchQueue(saved).map((j)=>j.state),['Completed','Queued','Failed','Queued']);
      await tap(housekeeping('Clear completed'));
      expect(app.readDesktopBatchQueue(saved).map((j)=>j.state),['Queued','Failed','Queued']);
      expect(writes,2);final before=saved;
      await tap(housekeeping('Clear all'));
      final dialog=find.byKey(const ValueKey('windows-form-dialog'));
      final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
      final confirm=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Clear all')));
      expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
      await tap(cancel);expect(saved,before);expect(writes,2);
      await tap(housekeeping('Clear all'));await tap(confirm);
      expect(app.readDesktopBatchQueue(saved),isEmpty);expect(writes,3);
      expect(unexpected,isEmpty);expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
