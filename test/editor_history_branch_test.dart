import 'dart:convert';
import 'package:flutter/material.dart';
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
}
