// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (desktop,language) in [(true,'en'),(true,'ar'),(false,'en')])
    testWidgets('Calibration reset identifies active measurements and confirms explicitly ($desktop,$language)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=desktop?const Size(1000,760):const Size(390,844);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var measured=true,exited=false,overlap=false;
      final actions=<MethodCall>[];
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Light',
          'animationMode':'Full','languageCode':language,'measured':measured,'measurementCount':96,
          'banks':['Studio reference']};
        if(call.method=='apply'){
          overlap=overlap||!exited;actions.add(call);measured=false;return true;
        }
        if(['panelRemove','panelLoad','panelSave','render'].contains(call.method))actions.add(call);
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
        builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:const app.Workspace(null,null,initialCategory:'camera')));
      await tester.pumpAndSettle();
      Future<void> settle()async{
        await tester.pump();await tester.pump(const Duration(milliseconds:450));await tester.pump();
      }
      Future<void> tap(Finder target)async{
        if(target.evaluate().isEmpty){
          final scroll=desktop?find.descendant(of:find.byKey(const ValueKey('windows-settings-detail')),matching:find.byType(Scrollable)).first:
            find.byType(Scrollable).first;
          await tester.scrollUntilVisible(target,130,scrollable:scroll);
        }
        await tester.ensureVisible(target);await settle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await settle();
      }
      final entry=find.widgetWithText(ListTile,app.tr('Reset camera calibration'));
      final dialog=desktop?find.byKey(const ValueKey('windows-form-dialog')):find.byType(AlertDialog);
      final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
      final reset=find.descendant(of:dialog,matching:find.widgetWithText(desktop?FilledButton:TextButton,app.tr('Reset')));
      final status=find.byKey(const ValueKey('windows-calibration-reset-status'));
      Future<void> open()async{
        await tap(entry);expect(dialog,findsOneWidget);
        expect(find.descendant(of:dialog,matching:find.text(app.tr('Remove measured colours?'))),findsOneWidget);
        if(desktop){
          expect(tester.widget<Text>(status).data,app.tr('96 measured colours · Professional'));
          expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
          final route=ModalRoute.of(tester.element(dialog))!;
          expect(route.transitionDuration,isNot(Duration.zero));
          exited=false;route.completed.then((_)=>exited=true);
        }else expect(status,findsNothing);
        expect(actions,isEmpty);
      }
      await open();
      if(desktop){
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);await settle();
        expect(dialog,findsNothing);expect(actions,isEmpty);
        await open();
        tester.view.physicalSize=const Size(500,320);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await settle();expect(tester.takeException(),isNull);
        await tester.ensureVisible(reset);await settle();
        expect(reset.hitTestable(),findsOneWidget);
      }
      await tap(cancel);expect(dialog,findsNothing);expect(actions,isEmpty);
      expect(measured,isTrue);
      if(desktop){
        tester.view.physicalSize=const Size(1000,760);
        tester.platformDispatcher.textScaleFactorTestValue=1;
        await settle();
      }
      await open();await tap(reset);await tester.pumpAndSettle();
      expect(dialog,findsNothing);expect(actions.single.method,'apply');
      expect(actions.single.arguments,false);expect(measured,isFalse);
      if(desktop){expect(exited,isTrue);expect(overlap,isFalse);}
      expect(find.text('Studio reference'),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
