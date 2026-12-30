// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final lang in ['en','ar'])testWidgets('Windows export preferences stay aligned and explicit ($lang)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.devicePixelRatio=1;tester.view.physicalSize=const Size(1280,900);
    addTearDown(tester.view.resetDevicePixelRatio);addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const initialPath='C:/Users/Photo editor/Documents/OpenReflection/Exports';
    const nextPath='D:/My photos/Exports';
    final saves=<Map>[];
    final calls=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':lang,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':lang};
        case 'projects':case 'list':return [];
        case 'desktopFiles':return jsonEncode({'folder':initialPath,'template':'Frame [date]'});
        case 'chooseFolder':return nextPath;
        case 'saveDesktopFiles':saves.add(Map.of(jsonDecode(call.arguments as String) as Map));return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    addTearDown(()=>WindowsFileActions.filePreferences=const DesktopFilePreferences());
    app.main();await tester.pumpAndSettle();
    final dialog=find.byType(AlertDialog);
    final folder=find.byKey(const ValueKey('windows-export-folder-path'));
    final template=find.byKey(const ValueKey('windows-export-template'));
    final preview=find.byKey(const ValueKey('windows-export-filename-preview'));
    final folderPanel=find.byKey(const ValueKey('windows-export-folder-panel'));
    final previewPanel=find.byKey(const ValueKey('windows-export-preview-panel'));
    Finder action(Type type,String label)=>find.descendant(of:dialog,matching:find.widgetWithText(type,app.tr(label)));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> open()async{
      await tap(find.widgetWithText(SubmenuButton,app.tr('File')));
      await tap(find.text(app.tr('Export settings')));
      expect(dialog,findsOneWidget);
    }
    await open();
    expect(tester.widget<SelectableText>(folder).data,initialPath);
    expect(tester.widget<SelectableText>(folder).textDirection,TextDirection.ltr);
    expect(tester.widget<TextField>(template).textDirection,TextDirection.ltr);
    expect(tester.widget<SelectableText>(preview).textDirection,TextDirection.ltr);
    expect(tester.widget<SelectableText>(preview).data,matches(RegExp(r'^Frame \d{4}-\d{2}-\d{2}\.png$')));
    for(final panel in [folderPanel,previewPanel]){
      expect(tester.getRect(panel).left,closeTo(tester.getRect(template).left,1));
      expect(tester.getRect(panel).right,closeTo(tester.getRect(template).right,1));
    }
    expect(tester.getRect(folderPanel).bottom,lessThan(tester.getRect(template).top));
    expect(tester.getRect(previewPanel).top,greaterThan(tester.getRect(template).bottom-1));
    await tap(action(OutlinedButton,'Choose folder'));
    expect(tester.widget<SelectableText>(folder).data,nextPath);
    await tester.enterText(template,'CON');await tester.pumpAndSettle();
    expect(preview,findsNothing);
    expect(tester.widget<FilledButton>(action(FilledButton,'Save')).onPressed,isNull);
    await tester.enterText(template,'Study [time]');await tester.pumpAndSettle();
    expect(tester.widget<SelectableText>(preview).data,matches(RegExp(r'^Study \d{2}-\d{2}-\d{2}\.png$')));
    tester.view.physicalSize=const Size(560,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tester.ensureVisible(template);await tester.pumpAndSettle();
    expect(template.hitTestable(),findsOneWidget);
    await tester.ensureVisible(preview);await tester.pumpAndSettle();
    expect(preview.hitTestable(),findsOneWidget);
    await tap(action(TextButton,'Cancel'));
    expect(saves,isEmpty);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize=const Size(1280,900);await tester.pumpAndSettle();
    await open();
    expect(tester.widget<SelectableText>(folder).data,initialPath);
    expect(tester.widget<TextField>(template).controller!.text,'Frame [date]');
    await tap(action(OutlinedButton,'Choose folder'));
    await tester.enterText(template,'Study [time]');await tester.pumpAndSettle();
    await tap(action(FilledButton,'Save'));
    expect(saves,[{'folder':nextPath,'template':'Study [time]'}]);
    expect(calls.where((name)=>['render','draft','export','exportDefault','sharePhoto'].contains(name)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
