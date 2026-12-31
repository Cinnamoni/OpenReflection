import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('History branching only switches projects after save and copy succeed',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map last={};
    bool saveOk=false,copyOk=false;
    final saves=<Map>[],copies=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':
          return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People','Nature'],
            'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],
            'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        // Real projects carry the native source epoch as a fourth element.
        case 'source':return [77,800,1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'saveProject':
          saves.add(Map.of(call.arguments as Map));return saveOk;
        case 'copyProject':
          copies.add(Map.of(call.arguments as Map));return copyOk;
        case 'render':
          last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,
            'processing':10,'display':1};
        case 'draft':
          return {'texture':300,'width':300,'resize':'cached','prepared':true,
            'processing':10,'display':1};
        case 'smartFrame':return [-30,0];
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();

    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));
    await tap(find.text('Fill'));
    await tester.pump(const Duration(milliseconds:500));
    await tester.pumpAndSettle();
    expect(last['fill'],1);
    expect(saves,isNotEmpty);
    final original=saves.last['id'];
    final before=Map.of(last);
    Future<void> branch()async{
      await tap(find.byTooltip('Tools'));
      await tap(find.text('History'));
      await tap(find.text('1 · Start'));
      await tap(find.text('Branch into new project'));
    }

    // A failed flush must not create a new copy (which can also trigger
    // project retention on the native host) or replace the current edit.
    await branch();
    expect(copies,isEmpty);
    expect(saves.last['id'],original);
    expect(last,before);
    expect(find.text('Could not save project. Please try again.'),findsOneWidget);
    expect(tester.takeException(),isNull);

    // An unsuccessful copy acknowledgement must also preserve the source
    // project and edit, even though the original write succeeded.
    saveOk=true;
    await branch();
    expect(copies,hasLength(1));
    expect(copies.single['id'],original);
    expect(last,before);
    expect(find.text('Could not save project. Please try again.'),findsOneWidget);
    expect(saves.last['id'],original);

    // A successful retry creates exactly one confirmed branch and restores
    // the chosen historical state, leaving the source project alone.
    copyOk=true;
    await branch();
    expect(copies,hasLength(2));
    expect(copies.last['id'],original);
    final branchId=copies.last['next'];
    expect(branchId,isNot(original));
    expect(last['fill'],0);
    await tester.pump(const Duration(milliseconds:500));
    await tester.pumpAndSettle();
    expect(saves.last['id'],branchId);
    await tap(find.byKey(const ValueKey('smart-frame')));
    expect(last['fill'],1);
    expect(last['x'],-30);
    await tap(find.byTooltip('Tools'));
    await tap(find.text('History'));
    await tap(find.text('1 · Start'));
    await tap(find.text('Bookmark'));
    expect(jsonDecode(saves.last['state'] as String)['bookmarks'].length,1);
    expect(last['x'],-30);
    await tap(find.byTooltip('Undo'));
    expect(last['fill'],0);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for(final language in ['en','ar'])testWidgets('Windows history action form shows the chosen stage and preserves edits until Restore ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),recipes=<Map>[],saves=<Map>[],copies=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'saveProject':saves.add(Map.of(call.arguments as Map));return true;
        case 'copyProject':copies.add(Map.of(call.arguments as Map));return true;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'draft':return {'texture':300};
        case 'render':recipes.add(Map.of(call.arguments as Map));return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    final before=Map.of(recipes.last);
    await tap(find.byKey(const ValueKey('windows-section-Adjust')));
    await tap(find.byTooltip('${app.tr('Brightness')} +1'));
    final edited=Map.of(recipes.last);
    expect(edited['Brightness'],isNot(before['Brightness']));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final stage=find.byKey(const ValueKey('windows-history-action-stage'));
    Finder action(String id)=>find.byKey(ValueKey('windows-history-action-$id'));
    Future<void> openStage()async{
      final tools=find.widgetWithText(TextButton,app.tr('History tools'));
      if(tools.evaluate().isEmpty){
        await tap(find.widgetWithText(SubmenuButton,app.tr('View')));
        await tap(find.widgetWithText(MenuItemButton,app.tr('Adjustment history')));
      }
      await tap(tools);
      await tap(find.text('1 · ${app.tr('Start')}'));
      expect(dialog,findsOneWidget);
      expect(find.descendant(of:stage,matching:find.text('1 · ${app.tr('Start')}')),findsOneWidget);
    }
    await openStage();
    expect(tester.getRect(action('restore')).left,closeTo(tester.getRect(stage).left,1));
    expect(tester.getRect(action('branch')).width,closeTo(tester.getRect(stage).width,1));
    tester.view.physicalSize=const Size(560,640);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    for(final id in ['restore','compare','branch','bookmark']){
      await tester.ensureVisible(action(id));await tester.pumpAndSettle();
      expect(action(id).hitTestable(),findsOneWidget);
    }
    final renderCount=recipes.length,saveCount=saves.length;
    await tap(find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel'))));
    expect(recipes.length,renderCount);
    expect(saves.length,saveCount);
    expect(copies,isEmpty);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize=const Size(1280,900);await tester.pumpAndSettle();
    await openStage();
    await tap(action('restore'));
    expect(recipes.last['Brightness'],before['Brightness']);
    expect(copies,isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
    app.selectAppLanguage('en');
  });

}
