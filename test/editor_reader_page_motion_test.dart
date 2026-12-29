// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (wide,reduced,mode,power,rtl) in [
    (false,false,'Full',false,false),(true,false,'Full',true,false),
    (false,false,'Full',false,true),
    (false,true,'Full',false,false),(true,true,'Full',false,false),
    (false,false,'Off',false,false),(false,false,'Minimal',true,false),
    (false,false,'Adaptive',true,false),(false,false,null,true,false),
  ])testWidgets('Book page turns only after the next proof paints (wide=$wide, reduced=$reduced, mode=$mode, power=$power, rtl=$rtl)',(tester)async{
    tester.view.physicalSize=wide?const Size(640,360):reduced?const Size(320,640):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=reduced?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final sign=rtl?-1:1;
    final animate=!reduced&&mode!='Off'&&(mode!=null||!power);
    final old=base64Decode('iVBORw0KGgoAAAANSUhEUgAAASwAAAGQCAIAAACbF8osAAAExUlEQVR4nO3bsQ2CYBhFUTWOY23tGm7iCHauZO1UroBBcn/gnJ6E5uaLhne83F8HoHOqXwD2ToQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcTOcx5+P6//eg/4l9vjU7/Cb1xCiIkQYiKEmAghNuuPmdX9AoYBuYQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCzLKeEe1qG+ASQkyEEBMhxEQIMct6iLmEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQsyynqX4vn8ilxBiIoSYCCEmQohZ1kPMJYSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBilvVszep2BS4hxEQIMRFCTIQQs6yHmEsIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxCzrGdGutgEuIcRECDERQkyEELOsh5hLCDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcQs61mK7/sncgkhJkKIiRBiIoSYZT3EXEKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghZlnP1qxuV+ASQkyEEBMhxEQIMct6iLmEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQsyynhHtahvgEkJMhBATIcRECDHLeoi5hBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEULMsp6l+L5/IpcQYiKEmAghJkKIWdZDzCWEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYpb1bM3qdgUuIcRECDERQkyEELOsh5hLCDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHEvhXSMXDIrc2JAAAAAElFTkSuQmCC'),next=base64Decode('iVBORw0KGgoAAAANSUhEUgAAASwAAAGQCAIAAACbF8osAAAEx0lEQVR4nO3cQQ3CQBRFUSCYYoEEnCAACQjACSKwhQYyNLfTnrNvMpubv3o9vm/XA9A51Q+AvRMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCTIQQEyHERAix88jHl9fzX++Af/ncH/UTfuMSQkyEEBMhxEQIsaOf/0LLJYSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBilvWs0XTr+BEuIcRECDERQkyEELOsh5hLCDERQkyEEBMhxEQIMRFCTIQQEyHERAgxEUJMhBATIcQs61nKrtbxI1xCiIkQYiKEmAghZlkPMZcQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiFnWszXTLfpdQoiJEGIihJgIIWZZDzGXEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQohZ1rNG063jR7iEEBMhxEQIMRFCzLIeYi4hxEQIMRFCTIQQEyHERAgxEUJMhBATIcRECDERQkyEELOsZym7WsePcAkhJkKIiRBiIoSYZT3EXEKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghZlnP1ky36HcJISZCiIkQYiKEmGU9xFxCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIIWZZzxpNt44f4RJCTIQQEyHERAgxy3qIuYQQEyHERAgxEUJMhBATIcRECDERQkyEEBMhxEQIMRFCzLKepexqHT/CJYSYCCEmQoiJEGKW9RBzCSEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYZT1bM92i3yWEmAghJkKIiRBilvUQcwkhJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihJgIISZCiIkQYiKEmAghJkKIiRBiIoSYCCEmQoiJEGIihNgXg6EuyVMCYoEAAAAASUVORK5CYII=');
    var gate=Completer<Map>();
    final requests=<Map>[];
    int closed=0;
    Map book(int n,Uint8List bytes)=>{'page':n,'count':3,'preview':bytes,'type':'EPUB','size':46,'margin':56,'mono':true,'manga':false};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','appearance':wide||reduced?'Light':'Dark',
          if(mode!=null)'animationMode':mode,if(power)'renderBudget':'Power saving',if(power)'constrained':true};
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'defaultColor':1};
        case 'projects':case 'list':return [];
        case 'book':return book(0,old);
        case 'page':requests.add(Map.of(call.arguments as Map));return gate.future;
        case 'closeBook':closed++;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(home:const app.Workspace(null,null),
      theme:app.studioTheme(wide||reduced?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:rtl?TextDirection.rtl:TextDirection.ltr,child:child!)));
    await tester.pumpAndSettle();
    Future<void> tap(String label)async{
      final f=find.text(label);
      if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,180,scrollable:find.byType(Scrollable).first);
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap('Reading');await tap('Open book');
    final route=find.byType(app.Reader);
    final viewport=find.descendant(of:route,matching:find.byType(InteractiveViewer));
    final current=find.descendant(of:route,matching:find.byType(Image));
    final arrival=find.byKey(const ValueKey('reader-page-arrival'));
    double position()=>tester.widget<Transform>(arrival).transform.storage[12];
    final review=find.widgetWithText(FilledButton,'Review page');
    final nextButton=find.widgetWithIcon(IconButton,Icons.chevron_right);
    await tester.runAsync(()=>precacheImage(tester.widget<Image>(current).image,tester.element(current)));
    await tester.pumpAndSettle();
    if(wide){
      final viewerState=tester.state(viewport);
      tester.view.physicalSize=const Size(390,844);
      await tester.pumpAndSettle();
      expect(tester.state(viewport),same(viewerState),reason:'Rotation must not recreate the zoom viewer');
      expect(find.text('1 of 3'),findsOneWidget);
      tester.view.physicalSize=const Size(640,360);
      await tester.pumpAndSettle();
      expect(tester.state(viewport),same(viewerState));
      expect(requests,isEmpty,reason:'Changing the controls must not render another page');
    }
    final bounds=tester.getRect(viewport),reviewBounds=tester.getRect(review);
    print('Reader wide=$wide reduced=$reduced viewport=$bounds action=$reviewBounds');
    if(wide){
      expect(bounds.height,greaterThanOrEqualTo(240),reason:'Use the height of the landscape screen for the page');
      expect(bounds.right,lessThan(reviewBounds.left),reason:'Put navigation beside, not underneath, the page');
    }
    final sample=bounds.center+Offset(0,wide?-40:40);
    Future<Color> color()async=> (await tester.runAsync(()async{
      final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image=await layer.toImage(Rect.fromLTWH(sample.dx,sample.dy,1,1));
      try{
        final d=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
        return Color.fromARGB(d.getUint8(3),d.getUint8(0),d.getUint8(1),d.getUint8(2));
      }finally{image.dispose();}
    }))!;
    final oldColor=await color();
    expect(oldColor,const Color(0xff2c598f));
    expect(position(),0);
    expect(find.text('1 of 3'),findsOneWidget);
    await tester.tap(nextButton);await tester.pump();await tester.pump(const Duration(milliseconds:100));
    print('READER reduced=$reduced settled=$bounds waiting=${tester.getRect(viewport)}');
    expect(requests,hasLength(1));expect(requests.single['page'],1);
    expect(position(),0);
    expect(tester.getRect(viewport),bounds,reason:'Fetching a page must not resize the proof');
    expect(tester.getRect(review),reviewBounds);
    expect(await color(),oldColor);
    expect(tester.widget<FilledButton>(review).onPressed,isNull);
    expect(tester.widget<IconButton>(nextButton).onPressed,isNull);
    expect(find.text('1 of 3'),findsOneWidget);
    gate.complete(book(1,next));
    await tester.pump(); // native bytes returned, decoder has not painted them
    expect(position(),0);
    expect(tester.getRect(viewport),bounds);
    expect(await color(),oldColor,reason:'Do not flash a blank proof when native bytes arrive');
    expect(find.text('1 of 3'),findsOneWidget,reason:'Keep the page number attached to visible pixels');
    expect(tester.widget<FilledButton>(review).onPressed,isNull);
    await tester.runAsync(()=>precacheImage(MemoryImage(next),tester.element(route)));
    // The Reader's own image listener can still be delivering its callback
    // on a busy CI worker. Give the real decoder a bounded opportunity to
    // finish before advancing fake time with pumpAndSettle.
    for(int i=0;i<150&&tester.widget<FilledButton>(review).onPressed==null;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:15)));
      await tester.pump();
    }
    expect(tester.widget<FilledButton>(review).onPressed,isNotNull,
      reason:'Reader must unlock after the new page is decoded');
    expect(position(),animate?12*sign:0);
    expect(find.text('2 of 3'),findsOneWidget);
    expect(await color(),const Color(0xffb34d3d),reason:'Use actual new paper pixels immediately, not an empty or ghosted page');
    expect(tester.getRect(review),reviewBounds);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_READER_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||rtl)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${wide?'wide-light':'phone-dark'}-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    await capture('start');
    await tester.pump(const Duration(milliseconds:40));
    if(animate){expect(position()*sign,greaterThan(0));expect(position()*sign,lessThan(12));}
    else{expect(position(),0);}
    await capture('moving');
    await tester.pumpAndSettle();
    expect(position(),0);
    await capture('settled');
    expect(tester.getRect(viewport),bounds);
    expect(find.text('2 of 3'),findsOneWidget);
    expect(await color(),const Color(0xffb34d3d));
    expect(tester.widget<FilledButton>(review).onPressed,isNotNull);
    expect(requests,hasLength(1));
    await tester.tap(review);await tester.pumpAndSettle();
    // Review must use the new page's real bytes, not the old proof.
    expect(find.text('Page 2'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(find.text('2 of 3'),findsOneWidget);
    // A missing or corrupt replacement cannot blank the last approved
    // proof or unlock Review with bytes the reader never saw.
    for(final broken in [Uint8List(0),Uint8List.fromList([1,2,3])]){
      gate=Completer<Map>();
      expect(nextButton.hitTestable(),findsOneWidget);
      await tester.tap(nextButton);await tester.pump();
      gate.complete(book(2,broken));await tester.pump();
      for(int i=0;i<150&&tester.widget<FilledButton>(review).onPressed==null;i++){
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:15)));
        await tester.pump(const Duration(milliseconds:16));
      }
      await tester.pumpAndSettle();
      expect(find.text('2 of 3'),findsOneWidget);
      expect(tester.widget<FilledButton>(review).onPressed,isNotNull);
      expect(await color(),const Color(0xffb34d3d));
      expect(tester.getRect(viewport),bounds);
      expect(tester.takeException(),isNull);
      await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    }
    expect(requests.map((m)=>m['page']),[1,2,2]);
    // Return direction is reversed, and touching the artwork stops the
    // transition without making the next navigation or zoom wait.
    gate=Completer<Map>();
    await tester.tap(find.widgetWithIcon(IconButton,Icons.chevron_left));await tester.pump();
    gate.complete(book(0,old));
    for(int i=0;i<150&&tester.widget<FilledButton>(review).onPressed==null;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:15)));
      await tester.pump();
    }
    expect(position(),animate?-12*sign:0);
    expect(find.text('1 of 3'),findsOneWidget);
    expect(await color(),oldColor);
    final pointer=await tester.startGesture(tester.getCenter(viewport));
    await tester.pump();expect(position(),0);
    await pointer.up();await tester.pumpAndSettle();
    expect(requests.map((m)=>m['page']),[1,2,2,0]);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(closed,1);expect(tester.takeException(),isNull);
  });
}
