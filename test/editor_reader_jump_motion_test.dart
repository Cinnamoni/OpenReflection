// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power) in [
    ('Full',false,false),('Off',false,false),('Minimal',false,false),
    ('Full',true,false),(null,false,true),
  ])testWidgets('Reader page jump waits for dialog exit ($mode, reduced=$reduced, power=$power)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final old=onePixelPng(),next=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGN4mGIEAAOhAXg8S0xAAAAAAElFTkSuQmCC');
    final requests=<Map>[];
    Map book(Uint8List bytes,int page)=>{'page':page,'count':40,'preview':bytes,'type':'EPUB',
      'mono':true,'manga':false,'size':46,'margin':56};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','appearance':'Dark',
          if(mode!=null)'animationMode':mode,if(power)'constrained':true,if(power)'renderBudget':'Power saving'};
        case 'book':return book(old,2);
        case 'page':requests.add(Map.of(call.arguments as Map));return book(next,requests.last['page']);
        case 'closeBook':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(home:const app.Workspace(null,null),theme:app.studioTheme(Brightness.dark)));
    await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200);
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.text('Reading'));await tap(find.text('Open book'));
    final reader=find.byType(app.Reader),image=find.descendant(of:reader,matching:find.byType(Image));
    final viewer=find.descendant(of:reader,matching:find.byType(InteractiveViewer));
    final geometry=tester.getRect(viewer);
    await tester.runAsync(()=>precacheImage(tester.widget<Image>(image).image,tester.element(image)));
    await tester.pumpAndSettle();
    Uint8List bytes()=> (tester.widget<Image>(image).image as MemoryImage).bytes;
    final jump=find.text('3 of 40');
    final dialog=find.byType(AlertDialog,skipOffstage:false);
    final arrival=find.byKey(const ValueKey('reader-page-arrival'));
    await tap(jump);
    final duration=ModalRoute.of(tester.element(dialog))!.transitionDuration;
    await tester.enterText(find.descendant(of:dialog,matching:find.byType(TextField)),'4');
    await tester.pump();
    await tester.tap(find.text('Go'));await tester.pump();
    expect(requests,hasLength(1),reason:'Preparing the new page need not wait for dialog animation');
    var overlap=listEquals(bytes(),next)&&dialog.evaluate().isNotEmpty;
    for(var i=0;i<20;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:12)));
      await tester.pump(const Duration(milliseconds:20));
      overlap|=listEquals(bytes(),next)&&dialog.evaluate().isNotEmpty;
    }
    await tester.pumpAndSettle();
    print('Reader jump mode=$mode reduced=$reduced power=$power duration=$duration overlap=$overlap');
    expect(overlap,isFalse,reason:'Do not change visible page while the jump dialog exits');
    expect(duration,!reduced&&mode=='Full'?const Duration(milliseconds:150):Duration.zero);
    expect(listEquals(bytes(),next),isTrue);
    expect(tester.getRect(viewer),geometry);
    expect(tester.widget<Transform>(arrival).transform.storage[12],0);
    expect(requests.single['page'],3);expect(requests.single['size'],46);
    // Cancel and an invalid page number leave the last painted page intact.
    await tap(find.text('4 of 40'));await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(requests,hasLength(1));
    await tap(find.text('4 of 40'));
    await tester.enterText(find.descendant(of:dialog,matching:find.byType(TextField)),'41');await tester.pump();
    await tester.tap(find.text('Go'));await tester.pumpAndSettle();
    expect(requests,hasLength(1));expect(find.text('4 of 40'),findsOneWidget);
    expect(listEquals(bytes(),next),isTrue);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
