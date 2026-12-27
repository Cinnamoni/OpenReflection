// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (compact,power) in [(false,false),(true,false),(false,true)])testWidgets('Six-way sheet keeps the crop and action steady during native rendering (compact=$compact,power=$power)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final calls=<Map>[];
    final pending=Completer<Uint8List?>();
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'appearance':compact?'Light':'Dark',if(power)'renderBudget':'Power saving'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'sheet':
          calls.add(Map.of(call.arguments as Map));
          if(calls.length==1)return pending.future;
          if(calls.length==2)return Uint8List(0);
          return png;
        case 'render':return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.widgetWithText(TextButton,'Done'));
    await tap(find.text('Settings'));
    final editor=find.text('Editor & rendering');
    if(editor.hitTestable().evaluate().isEmpty){await tester.scrollUntilVisible(editor,150,scrollable:find.byType(Scrollable).first);}
    await tap(editor);
    final sheet=find.text('Six-way test sheet');
    if(sheet.hitTestable().evaluate().isEmpty){await tester.scrollUntilVisible(sheet,150,scrollable:find.byType(Scrollable).first);}
    await tap(sheet);
    tester.view.physicalSize=compact?const Size(320,640):const Size(360,740);
    tester.platformDispatcher.textScaleFactorTestValue=compact?2:1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:compact);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();
    final build=find.widgetWithText(FilledButton,'Build sheet');
    final cropImage=find.descendant(of:find.byType(app.CropSheet),matching:find.byType(Image));
    final crop=find.descendant(of:find.byType(app.CropSheet),matching:find.byWidgetPredicate((w)=>w is Positioned&&w.width!=null&&w.height!=null));
    final imageBefore=tester.getRect(cropImage),cropBefore=tester.getRect(crop),actionBefore=tester.getRect(build);
    expect(tester.getSize(cropImage).shortestSide,greaterThan(100));
    expect(tester.widget<Image>(cropImage).fit,BoxFit.fill);
    expect(tester.getSize(build).width,closeTo(tester.view.physicalSize.width-32,.001));
    final chrome=find.byKey(const ValueKey('sheet-crop-chrome'));
    Color colour()=> (tester.widget<DecoratedBox>(find.descendant(of:chrome,
      matching:find.byType(DecoratedBox))).decoration as BoxDecoration).color!;
    expect(colour(),Colors.transparent);
    expect(find.byType(app.CropSheet),findsOneWidget);
    // Both presses occur before a rebuild can disable the old button.
    await tester.tap(build);await tester.tap(build);await tester.pump();
    final initial=colour();await tester.pump();await tester.pump(const Duration(milliseconds:55));
    final middle=colour();
    if(compact||power){
      expect(initial,app.accent.withAlpha(32));expect(middle,initial);
    }else{
      expect(initial,Colors.transparent);
      expect(middle.alpha,inExclusiveRange(0,32));
    }
    await tester.pumpAndSettle();
    expect(colour(),app.accent.withAlpha(32));
    expect(calls,hasLength(1),reason:'A second request could replace the native raster while the first review is visible');
    expect(calls.first,{'x':304,'y':560});
    final progress=find.widgetWithText(FilledButton,'Rendering six tiles…');
    print('SHEET compact=$compact image=$imageBefore -> ${tester.getRect(cropImage)} crop=$cropBefore -> ${tester.getRect(crop)} action=$actionBefore -> ${tester.getRect(progress)}');
    expect(tester.getRect(cropImage),imageBefore,reason:'Rendering must not resize the selected source');
    expect(tester.getRect(crop),cropBefore,reason:'Rendering must not move the selected crop');
    expect(tester.getRect(progress),actionBefore,reason:'Rendering label must not move or resize the button');
    final before=tester.getRect(crop);
    await tester.tapAt(tester.getTopLeft(cropImage)+const Offset(8,8));await tester.pumpAndSettle();
    expect(tester.getRect(crop),before,reason:'The displayed crop must stay the one being rendered');
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Rendering six tiles…')).onPressed,isNull);
    pending.complete(null);await tester.pumpAndSettle();
    expect(find.text('Preview unavailable'),findsOneWidget);
    expect(find.byType(app.Review),findsNothing);
    expect(tester.getRect(cropImage),imageBefore);expect(tester.getRect(crop),cropBefore);expect(tester.getRect(build),actionBefore);
    expect(colour(),Colors.transparent);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    await tap(build);
    expect(calls,hasLength(2));expect(calls[1],calls[0]);
    expect(find.text('Preview unavailable'),findsOneWidget);
    expect(find.byType(app.Review),findsNothing);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    // A deliberate new crop after failure is allowed, then the next
    // successful request must be the only native raster under review.
    await tester.tapAt(tester.getTopLeft(cropImage)+const Offset(8,8));await tester.pumpAndSettle();
    expect(tester.getRect(crop),isNot(before));
    await tap(build);
    expect(calls,hasLength(3));expect(calls[2],{'x':0,'y':0});
    expect(find.byType(app.Review),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(find.byType(app.CropSheet),findsOneWidget);
    expect(tester.widget<FilledButton>(build).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
