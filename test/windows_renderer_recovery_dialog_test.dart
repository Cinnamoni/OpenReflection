// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Recovery warning and both actions are localized in every shipped pack',(){
    for(final language in ['en','en-US','nb','ar','es','fr','hi','ja','vi','zh']){
      app.selectAppLanguage(language);
      for(final key in ['Could not recover the photo','Returning Home discards this unsaved edit.','Return Home','Cancel']){
        expect(app.currentLanguage.strings[key],isNotNull,reason:'$language: $key');
        expect(app.tr(key).trim(),isNotEmpty);
        if(language!='en'&&language!='en-US')expect(app.tr(key),isNot(key),reason:'$language: $key');
      }
    }
    app.selectAppLanguage('en');
  });
  for(final language in ['en','ar'])
    testWidgets('Windows recovery warning stays readable and requires explicit discard ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=const Size(800,620);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final results=<bool?>[];
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
        builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()async{
          results.add(await showDialog<bool>(context:context,builder:(_)=>const app.WindowsRendererRecoveryDialog()));
        },child:const Text('Show recovery'))))));
      Finder by(String key)=>find.byKey(ValueKey(key));
      final form=by('windows-form-dialog'),warning=by('windows-renderer-recovery-warning');
      final cancel=by('windows-renderer-recovery-cancel'),home=by('windows-renderer-recovery-home');
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f);await tester.pumpAndSettle();
        expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
      }
      await tap(find.text('Show recovery'));
      expect(form,findsOneWidget);expect(warning,findsOneWidget);
      expect(tester.widget<Text>(warning).data,app.tr('Returning Home discards this unsaved edit.'));
      expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
      final colors=Theme.of(tester.element(home)).colorScheme;
      expect(tester.widget<FilledButton>(home).style!.backgroundColor!.resolve({}),colors.error);
      await tap(cancel);expect(results,[false]);expect(form,findsNothing);
      await tap(find.text('Show recovery'));
      tester.view.physicalSize=const Size(360,280);tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      await tester.ensureVisible(warning);await tester.pumpAndSettle();
      expect(warning.hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
      expect(results,[false,null]);expect(form,findsNothing);
      await tap(find.text('Show recovery'));
      await tap(home);
      expect(results,[false,null,true]);expect(form,findsNothing);expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
