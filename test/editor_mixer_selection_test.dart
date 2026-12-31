import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('Mixer keeps the latest explicit colour selection while sampling',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final requests=<Completer<int?>>[];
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
        case 'sampleHue':
          final sample=Completer<int?>();
          requests.add(sample);
          return sample.future;
        case 'render':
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
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Switch to Pro Edit'));
    await tap(find.text(app.tr('Color')));
    await tap(find.byTooltip('Colour options'));
    final panel=find.byKey(const ValueKey('option-panel-Color'));
    for(final label in ['Advanced colour','Mixer']){
      final target=find.text(label);
      if(target.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(target,180,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
      }
      await tap(target);
    }
    expect(find.widgetWithText(AppBar,'Mixer'),findsOneWidget);

    final photo=find.byType(Image).last;
    // A native sample may complete after a manual swatch selection.
    await tap(photo);
    expect(requests,hasLength(1));
    await tap(find.byTooltip('Yellow'));
    expect(find.text('Yellow'),findsOneWidget);
    requests[0].complete(4);
    await tester.pumpAndSettle();
    expect(find.text('Yellow'),findsOneWidget);
    expect(find.text('Blue'),findsNothing);

    // Rapid photo taps can also complete out of order. Only the newest
    // sample may select the hue band or move the swatch strip.
    await tap(photo);
    await tap(photo);
    expect(requests,hasLength(3));
    requests[2].complete(3);
    await tester.pumpAndSettle();
    expect(find.text('Green'),findsOneWidget);
    requests[1].complete(0);
    await tester.pumpAndSettle();
    expect(find.text('Green'),findsOneWidget);
    expect(find.text('Red'),findsNothing);

    // A pending sample must not move the selected band while the user
    // adjusts a slider and the proof is refreshed.
    await tap(photo);
    expect(requests,hasLength(4));
    final hue=find.byType(Slider).first;
    await tester.drag(hue,const Offset(48,0));
    await tester.pumpAndSettle();
    requests[3].complete(0);
    await tester.pumpAndSettle();
    expect(find.text('Green'),findsOneWidget);
    expect(find.text('Red'),findsNothing);
    await tap(find.text('Apply'));
    expect(last['mix9'],greaterThan(0));
    expect(last['mix0'],0);
    expect(last['mix12'],0);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
