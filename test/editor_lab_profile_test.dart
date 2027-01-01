import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  for(final (desktop,language) in [(false,'en'),(true,'en'),(true,'ar')])
  testWidgets('Lab applies the same profile recipes as the main editor ($desktop,$language)',
      (tester) async {
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=desktop?const Size(1440,900):const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final labProofs=<Map>[];
    Map last={};
    final catalog={
      'optionShelf':'{}','languageCode':language,'Profile':['Default','Anime','Manga','Golden Hour','People','Cel Shade'],
      'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
      'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered',
        'Serpentine Jarvis','No Dithering'],
      'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[4],
    };
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return catalog;
        case 'settings':return {'presets':'{}','hardware':'skipper',if(desktop)'animationMode':'Off'};
        case 'claimLaunchAnimation':return false;
        case 'saveProject':return true;
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,if(desktop)1];
        case 'optionPreview':case 'snapshot':return png;
        case 'inkProof':
          final args=Map.of(call.arguments as Map);
          if(args.containsKey('labIndex'))labProofs.add(args);
          return png;
        case 'render':
          last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,
            'processing':10,'display':1,if(desktop)'thumb':png};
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
    if(desktop){
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await tester.enterText(find.descendant(of:find.byType(app.DesktopCommandPalette),matching:find.byType(TextField)),app.tr('Lab'));
      await tester.pumpAndSettle();
      await tap(find.widgetWithText(ListTile,app.tr('Lab')));
    }else{
      await tap(find.text('Choose photo'));
      await tap(find.byTooltip('Tools'));
      await tap(find.text('Switch to Pro Edit'));
      await tap(find.byTooltip('Tools'));
      await tap(find.text('Lab'));
    }
    expect(find.widgetWithText(AppBar,app.tr('Lab')),findsOneWidget);
    expect(labProofs.where((p)=>p['labIndex']==0),hasLength(1));

    Finder field(String key)=>find.byKey(ValueKey('windows-lab-selector-$key'));
    if(desktop){
      const guidance='A–D · Wheel to zoom · Drag to pan · Enter to apply';
      expect(find.text(app.tr(guidance)),findsOneWidget);
      if(language=='ar')expect(find.text(guidance),findsNothing);
      final count=labProofs.length,before=Map.of(last);
      final p=tester.getRect(field('Profile')),c=tester.getRect(field('Color')),d=tester.getRect(field('Dither'));
      expect(p.top,c.top);expect(c.top,d.top);expect(p.width,closeTo(c.width,.01));
      expect(language=='ar'?p.left-c.right:c.left-p.right,greaterThanOrEqualTo(8));
      expect(find.byKey(const ValueKey('windows-lab-controls')),findsOneWidget);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize=const Size(640,400);await tester.pumpAndSettle();
      expect(tester.getRect(field('Color')).top,greaterThan(tester.getRect(field('Profile')).bottom));
      expect(tester.getRect(field('Dither')).top,greaterThan(tester.getRect(field('Color')).bottom));
      for(final key in ['Profile','Color','Dither']){
        await tester.ensureVisible(field(key));await tester.pumpAndSettle();
        expect(field(key).hitTestable(),findsOneWidget);
      }
      expect(labProofs.length,count);expect(last,before);expect(tester.takeException(),isNull);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      tester.view.physicalSize=const Size(1440,900);await tester.pumpAndSettle();
    }else{expect(find.byKey(const ValueKey('windows-lab-controls')),findsNothing);}

    Future<void> chooseProfile(String name,int index)async{
      final dropdown=desktop?field('Profile'):find.byType(DropdownButton<int>).first;
      final label=(tester.widget<DropdownButton<int>>(dropdown).items!.firstWhere((item)=>item.value==index).child as Text).data!;
      await tap(dropdown);
      await tap(find.text(desktop?label:'Profile · $name'));
      expect(labProofs.last['labIndex'],0);
    }
    // A native full profile uses the same 85% override as the live picker.
    await chooseProfile('Portrait',4);
    expect(labProofs.last['Profile'],4);
    expect(labProofs.last['Strength'],85);
    expect(labProofs.last['Dither'],0);
    // A scene recipe must use the real table, dither and adjustments rather
    // than rendering the same previous colour/edit with only a new name.
    await chooseProfile('Golden Hour',3);
    final expected={'Profile':3,'Color':2,'Dither':4,'Brightness':2,
      'Saturation':110,'Contrast':105,'Sharpness':10,'Clarity':12,
      'Strength':100,'Adaptive sharpening':12,'Edges':48,'PC-98':0};
    for(final e in expected.entries){
      expect(labProofs.last[e.key],e.value,reason:'Lab proof ${e.key}');
    }
    await tap(find.text(app.trFormat('Use {panel}',{'panel':'A'})));
    expect(find.widgetWithText(AppBar,app.tr('Lab')),findsNothing);
    for(final e in expected.entries){
      expect(last[e.key],e.value,reason:'Applied edit ${e.key}');
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
