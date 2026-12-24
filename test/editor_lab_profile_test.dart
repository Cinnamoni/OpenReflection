import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('Lab applies the same profile recipes as the main editor',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final labProofs=<Map>[];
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
        case 'inkProof':
          final args=Map.of(call.arguments as Map);
          if(args.containsKey('labIndex'))labProofs.add(args);
          return png;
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
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Lab'));
    expect(find.widgetWithText(AppBar,'Lab'),findsOneWidget);
    expect(labProofs.where((p)=>p['labIndex']==0),hasLength(1));

    Future<void> chooseProfile(String name)async{
      await tap(find.byType(DropdownButton<int>).first);
      await tap(find.text('Profile · $name'));
      expect(labProofs.last['labIndex'],0);
    }
    // A native full profile uses the same 85% override as the live picker.
    await chooseProfile('Portrait');
    expect(labProofs.last['Profile'],4);
    expect(labProofs.last['Strength'],85);
    expect(labProofs.last['Dither'],0);
    // A scene recipe must use the real table, dither and adjustments rather
    // than rendering the same previous colour/edit with only a new name.
    await chooseProfile('Golden Hour');
    final expected={'Profile':3,'Color':2,'Dither':4,'Brightness':2,
      'Saturation':110,'Contrast':105,'Sharpness':10,'Clarity':12,
      'Strength':100,'Adaptive sharpening':12,'Edges':48,'PC-98':0};
    for(final e in expected.entries){
      expect(labProofs.last[e.key],e.value,reason:'Lab proof ${e.key}');
    }
    await tap(find.text('Use A'));
    expect(find.widgetWithText(AppBar,'Lab'),findsNothing);
    for(final e in expected.entries){
      expect(last[e.key],e.value,reason:'Applied edit ${e.key}');
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
