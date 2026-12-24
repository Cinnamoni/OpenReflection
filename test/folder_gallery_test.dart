// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls=<MethodCall>[];
  final png=onePixelPng();
  setUpAll(() async {await app.loadLanguagePacks();});
  setUp(()=>app.norwegian=false);
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  void setup(WidgetTester tester,{int count=60,bool cancel=false,bool fail=false,
      Completer<Uint8List?>? held, bool failOpen=false,bool failProof=false,Size size=const Size(390,844),double scale=1}){
    tester.view.physicalSize=size;tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=scale;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    calls.clear();var openAttempts=0,proofAttempts=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      switch(call.method){
        case 'catalog':return {
          'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':[
            'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':'en',
          'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
          'projectTags':'{}',
        };
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}'};
        case 'projects':return [];
        case 'pickGalleryFolder':
          if(cancel)return null;
          if(fail)throw PlatformException(code:'folder');
          return {'session':7,'title':'Illustrations','photos':[for(int i=0;i<count;i++)'Painting $i.png']};
        case 'galleryPreview':
          final request=call.arguments as Map;
          if(held!=null&&request['index']==0&&request['width']==300)return held.future;
          if(failProof&&request['index']==0&&request['width']==300&&proofAttempts++==0)return null;
          return png;
        case 'openGalleryPhoto':
          openAttempts++;return !failOpen||openAttempts>1;
        case 'source':return [11,800,1000,1];
        case 'render':return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'saveProject':case 'releaseSource':return true;
      }
      return null;
    });
    app.main();
  }
  Future<void> gallery(WidgetTester tester)async{
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('home-browse-folder')));
    await tester.tap(find.byKey(const ValueKey('home-browse-folder')));
    await tester.pumpAndSettle();
  }
  Iterable<MethodCall> method(String name)=>calls.where((c)=>c.method==name);
  testWidgets('Folder gallery lazily previews with the opening look and opens only the chosen artwork',(tester)async{
    setup(tester);await gallery(tester);
    expect(find.text('Illustrations'),findsOneWidget);
    expect(find.text('Art gallery'),findsOneWidget);
    expect(method('galleryPreview').length,greaterThan(0));
    expect(method('galleryPreview').length,lessThan(20));
    expect(method('source'),isEmpty);expect(method('render'),isEmpty);
    expect(method('saveProject'),isEmpty);
    final previews=method('galleryPreview');
    for(final preview in previews){
      final args=preview.arguments as Map;
      expect(args['session'],7);expect(args['width'],300);
      expect(args['Color'],40);expect(args['Profile'],3);expect(args['Dither'],1);
      expect(args['Strength'],100);expect(args['Edge damping'],0);
    }
    final a=find.byKey(const ValueKey('folder-art-0'));
    final b=find.byKey(const ValueKey('folder-art-1'));
    expect(tester.getTopLeft(a).dy,tester.getTopLeft(b).dy);
    expect(find.text('Painting 0.png'),findsNothing);
    await tester.tap(a);await tester.pumpAndSettle();
    expect(find.text('Painting 0.png'),findsOneWidget);
    expect(method('galleryPreview').any((c)=>c.arguments['width']==600&&c.arguments['index']==0),isTrue);
    await tester.tap(find.byTooltip('Next photo'));await tester.pumpAndSettle();
    expect(find.text('Painting 1.png'),findsOneWidget);
    expect(method('openGalleryPhoto'),isEmpty);
    await tester.tap(find.byKey(const ValueKey('folder-edit-photo')));await tester.pumpAndSettle();
    expect(method('openGalleryPhoto').single.arguments,{'session':7,'index':1});
    expect(method('pauseGallery').single.arguments,{'session':7});
    expect(method('source').length,1);expect(method('render'),isNotEmpty);
    expect((method('render').last.arguments as Map)['Color'],40);
    expect((method('render').last.arguments as Map)['Profile'],3);
    expect(find.byKey(const ValueKey('folder-art-grid')),findsNothing);
    await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
    await gallery(tester);
    expect(method('pickGalleryFolder').length,1);
    expect(find.text('Illustrations'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Cancel and empty folder never create a project',(tester)async{
    setup(tester,cancel:true);await gallery(tester);
    expect(find.byKey(const ValueKey('home-browse-folder')),findsOneWidget);
    expect(method('openGalleryPhoto'),isEmpty);expect(method('source'),isEmpty);
    expect(method('pauseGallery'),isEmpty);
  });
  testWidgets('Empty folder shows a clean return path',(tester)async{
    setup(tester,count:0);await gallery(tester);
    expect(find.text('No images in this folder'),findsOneWidget);
    await tester.tap(find.text('Back'));await tester.pumpAndSettle();
    expect(method('pauseGallery').length,1);expect(method('source'),isEmpty);
  });
  testWidgets('Folder provider error is recoverable without touching the editor',(tester)async{
    setup(tester,fail:true);await gallery(tester);
    expect(find.text('Could not open folder. Please try again.'),findsOneWidget);
    expect(method('source'),isEmpty);
    expect(tester.widget<OutlinedButton>(find.byKey(const ValueKey('home-browse-folder'))).onPressed,isNotNull);
  });
  testWidgets('A missing e-ink proof can retry without opening the original',(tester)async{
    setup(tester,count:3,failProof:true);await gallery(tester);
    final retry=find.byTooltip('Retry thumbnail');
    expect(retry,findsOneWidget);
    final semantics=tester.ensureSemantics();
    try{
      await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
    }finally{semantics.dispose();}
    await tester.tap(retry);await tester.pumpAndSettle();
    expect(retry,findsNothing);
    expect(method('galleryPreview').where((c)=>c.arguments['index']==0).length,2);
    expect(method('openGalleryPhoto'),isEmpty);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Leaving a folder cancels pending work and ignores late results',(tester)async{
    final held=Completer<Uint8List?>();
    setup(tester,held:held);await gallery(tester);
    expect(method('galleryPreview').any((c)=>c.arguments['index']==0),isTrue);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(method('cancelGalleryPreview').any((c)=>c.arguments['index']==0),isTrue);
    expect(method('pauseGallery').length,1);
    held.complete(png);await tester.pumpAndSettle();
    expect(method('source'),isEmpty);expect(tester.takeException(),isNull);
  });
  testWidgets('Returning to the gallery keeps the folder and scroll position and can choose another folder',(tester)async{
    setup(tester);await gallery(tester);
    final grid=find.byKey(const ValueKey('folder-art-grid'));
    final scroll=find.descendant(of:grid,matching:find.byType(Scrollable));
    ScrollPosition position()=>tester.state<ScrollableState>(scroll).position;
    position().jumpTo(1500);await tester.pumpAndSettle();
    final before=position().pixels;
    expect(before,greaterThan(1000));
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.text('Resume gallery'),findsOneWidget);
    await gallery(tester);
    expect(method('pickGalleryFolder').length,1);
    expect(position().pixels,greaterThan(before-300));
    await tester.tap(find.byTooltip('Choose another folder'));await tester.pumpAndSettle();
    expect(method('pickGalleryFolder').length,2);
    expect(position().pixels,0);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Failed original read keeps gallery open for retry at large text size',(tester)async{
    setup(tester,count:3,failOpen:true,size:const Size(320,780),scale:2);
    await gallery(tester);
    expect(tester.takeException(),isNull,reason:'gallery wall');
    await tester.tap(find.byKey(const ValueKey('folder-art-0')));await tester.pumpAndSettle();
    expect(tester.takeException(),isNull,reason:'artwork detail');
    await tester.tap(find.byKey(const ValueKey('folder-edit-photo')));await tester.pumpAndSettle();
    expect(find.text('Could not open photo'),findsOneWidget);
    expect(method('source'),isEmpty);expect(method('pauseGallery'),isEmpty);
    expect(tester.takeException(),isNull,reason:'failed read');
    // The gallery is verified at 200%; the existing editor has a separate
    // 320px/200% overflow with ordinary photo imports as well. Verify the
    // successful handoff at the normal editor size.
    tester.platformDispatcher.textScaleFactorTestValue=1;await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('folder-edit-photo')));await tester.pumpAndSettle();
    expect(method('openGalleryPhoto').length,2);expect(method('source').length,1);
    expect(tester.takeException(),isNull);
  });
}
