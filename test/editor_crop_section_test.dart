import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('An in-flight crop settles when the editor section changes',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    int renders=0;
    Map last={};
    final catalog={
      'optionShelf':'{}','Profile':['Default','Anime','Manga','Golden Hour','People','Cel Shade'],
      'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
      'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered',
        'Serpentine Jarvis','No Dithering'],
      'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[4],
    };
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return catalog;
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':return png;
        case 'inkProof':return png;

        case 'render':
          renders++;
          last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,
            'processing':10,'display':1};
        case 'draft':
          return {'texture':300,'width':300,'resize':'cached','prepared':true,
            'processing':10,'display':1};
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
    await tap(find.text('Fit'));
    final before=Map.of(last),initialRenders=renders;
    final photo=find.byType(Texture).first;
    // Keep the crop pointer down, then use another finger to select the
    // Profiles section. The recognizer is still active on its original frame.
    final crop=await tester.startGesture(tester.getCenter(photo),pointer:8);
    await crop.moveBy(const Offset(30,0));
    await tester.pump(const Duration(milliseconds:40));
    await crop.moveBy(const Offset(24,10));
    await tester.pump(const Duration(milliseconds:40));
    await tester.tap(find.text('Profile'),pointer:9);
    await tester.pump(const Duration(milliseconds:200));
    expect(find.byTooltip('Profile options'),findsOneWidget);
    await crop.up();
    await tester.pumpAndSettle();
    expect(renders,initialRenders+1);
    expect(last['x'],isNot(before['x']));
    expect(find.text('Pin A'),findsOneWidget);
    final pin=find.ancestor(of:find.text('Pin A'),matching:find.byWidgetPredicate((w)=>w is TextButton));
    expect(tester.widget<TextButton>(pin).onPressed,isNotNull);

    // Undo restores the crop exactly; inspector gestures do not mutate the
    // image even if the second pointer switches back to Frame.
    await tap(find.byTooltip('Undo'));
    expect(last,before);
    final afterUndo=renders;
    final inspection=await tester.startGesture(tester.getCenter(photo),pointer:10);
    await inspection.moveBy(const Offset(30,0));
    await tester.pump(const Duration(milliseconds:40));
    await tester.tap(find.text('Frame'),pointer:11);
    await tester.pump(const Duration(milliseconds:200));
    expect(find.byTooltip('Frame options'),findsOneWidget);
    await inspection.moveBy(const Offset(24,10));
    await inspection.up();
    await tester.pumpAndSettle();
    expect(renders,afterUndo);
    expect(last,before);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
