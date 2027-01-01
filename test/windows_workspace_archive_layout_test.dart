// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows archive checklist preserves explicit choices at large text ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(980,680);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final calls=<MethodCall>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Light',
        'animationMode':'Off','languageCode':language};
      if(call.method=='workspaceSave'||call.method=='workspaceRestore'){calls.add(call);return false;}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,initialCategory:'library',homeLibrary:true)));
    await tester.pumpAndSettle();
    // The Settings task deliberately keeps its progress indicator active
    // until the archive confirmation returns. Pump the bounded route
    // transition rather than waiting for an unrelated repeating animation.
    Future<void> settleRoute()async{
      await tester.pump();await tester.pump(const Duration(milliseconds:350));await tester.pump();
    }
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    final go=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Continue')));
    Finder group(String name)=>find.byKey(ValueKey('windows-archive-group-$name'));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await settleRoute();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await settleRoute();
    }
    await tap(find.widgetWithText(ListTile,app.tr('Back up workspace')));
    expect(dialog,findsOneWidget);
    expect(find.text(app.tr('This unencrypted ZIP contains private images, projects and settings. Store it securely.')),findsOneWidget);
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    expect(tester.widget<CheckboxListTile>(group('collages')).value,isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await settleRoute();
    expect(dialog,findsNothing);expect(calls,isEmpty);
    await tap(find.widgetWithText(ListTile,app.tr('Restore workspace')));
    expect(dialog,findsOneWidget);
    const groups=['projects','favourites','sent','collages','lut','settings'];
    for(final name in groups){
      final item=tester.widget<CheckboxListTile>(group(name));
      expect(item.value,isTrue);
      expect(item.controlAffinity,ListTileControlAffinity.leading);
    }
    expect(find.text(app.tr('Only open your own backups. Existing files or conflicting settings stop the restore.')),findsOneWidget);
    tester.view.physicalSize=const Size(500,320);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await settleRoute();
    expect(tester.takeException(),isNull);
    for(final name in groups)await tap(group(name));
    await tester.ensureVisible(go);await settleRoute();
    expect(tester.widget<FilledButton>(go).onPressed,isNull);
    expect(calls,isEmpty);
    await tap(group('projects'));await tap(group('sent'));
    await tap(go);
    expect(dialog,findsNothing);
    expect(calls.single.method,'workspaceRestore');
    expect(calls.single.arguments,['projects','sent']);
    tester.view.physicalSize=const Size(980,680);tester.platformDispatcher.textScaleFactorTestValue=1;
    await settleRoute();
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
