import 'package:flutter/services.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('Live audition catalogue handles failed and repeated native cleanup safely',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final gate=Completer<void>();
    bool intercept=false;
    int closes=0;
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
        case 'settings':return {'proEdit':true,'presets':'{}','hardware':'skipper'};
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':return png;
        case 'inkProof':return png;
        case 'closeOptions':
          if(!intercept)return null;
          closes++;
          if(closes==1)throw PlatformException(code:'cleanup',message:'Cleanup failed');
          if(closes==2){await gate.future;return null;}
          return null;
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
    await tap(find.text('Looks'));
    await tap(find.byTooltip('Looks options'));
    await tap(find.byTooltip('Try options live'));
    final audition=find.widgetWithText(AppBar,'Try options live');
    expect(audition,findsOneWidget);
    final catalogue=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Full catalogue');
    final before=Map.of(last);
    intercept=true;
    // Native cleanup can fail. The audition must stay open and allow retry.
    await tap(catalogue);
    expect(closes,1);
    expect(find.text('Could not open catalogue. Try again.'),findsOneWidget);
    expect(tester.widget<IconButton>(catalogue).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    // Let the feedback snackbar finish; it sits over the bottom Apply row.
    await tester.pump(const Duration(seconds:5));
    await tester.pumpAndSettle();

    // Two taps before a frame can dispatch the same callback twice while
    // native closeOptions is still pending. Only one sheet may be opened.
    await tester.tap(catalogue);
    await tester.tap(catalogue);
    await tester.pump();
    expect(closes,2);
    expect(tester.widget<IconButton>(catalogue).onPressed,isNull);
    final apply=find.widgetWithText(FilledButton,'Apply');
    expect(tester.widget<FilledButton>(apply).onPressed,isNull);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(TextField),findsOneWidget);
    await tester.enterText(find.byType(TextField),'Anime');
    await tester.pumpAndSettle();
    await tap(find.text('Anime Classic').hitTestable().first);
    expect(find.byType(TextField),findsNothing);
    expect(audition,findsOneWidget);
    expect(last,before);
    expect(tester.widget<IconButton>(catalogue).onPressed,isNotNull);
    expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
    expect(apply.hitTestable(),findsOneWidget);
    await tap(apply);
    expect(audition,findsNothing);
    expect(last['Profile'],1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
