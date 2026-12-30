// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'support/image_fixture.dart';
import 'windows_original_render_compare_test.dart' show fullFrame;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});

  test('Adjustment clipboard is an immutable, image-independent recipe',(){
    final edit=<String,num>{'Brightness':20,'Color':1,'mix26':4,'x':5,'y':7,
      'zoom':2,'rotation':90,'flip':1,'fill':1,'Border':10,'paper':1,
      'light':1,'distanceSim':2,'@count':1,'@0x':12};
    final copied=app.desktopAdjustmentRecipe(edit);
    edit['Brightness']=3;
    expect(copied,{'Brightness':20,'Color':1,'mix26':4});
    expect(()=>copied['Brightness']=1,throwsUnsupportedError);
  });

  testWidgets('Tabs retain independent crop and history; live proof refreshes only when approved',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),frame=fullFrame();
    final saved=<String,String>{};
    final sourceEpochs=<String,int>{};
    final nativeCalls=<MethodCall>[];
    var epoch=0,renders=0,windowOpen=true;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(WindowsPreviewWindow.channel,(call)async{
      nativeCalls.add(call);
      if(call.method=='open')return {'opened':true,'onOtherDisplay':false,'displayCount':1};
      if(call.method=='update')return windowOpen;
      return true;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsPreviewWindow.channel,null));
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':return [if(saved.isEmpty)['existing',1699999999999,png],for(final id in saved.keys)[id,1700000000000,png]];
        case 'list':case 'smartImage':return [];
        case 'pick':epoch++;return true;
        case 'source':return [77,800,1000,epoch];
        case 'snapshot':return frame;
        case 'saveProject':
          final data=call.arguments as Map;
          saved[data['id'] as String]=data['state'] as String;
          sourceEpochs[data['id'] as String]=data['epoch'] as int;
          return true;
        case 'openProject':
          final id=call.arguments as String;epoch=sourceEpochs[id]!;
          return saved[id];
        case 'draft':return {'texture':300};
        case 'render':renders++;last=Map.of(call.arguments as Map);
          return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> settle()async{
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds:400));
      await tester.pumpAndSettle();
    }
    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);
      await tester.tap(finder.last);await settle();
    }
    Future<void> shortcut(LogicalKeyboardKey key,{bool shift=false})async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      if(shift)await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(key);
      if(shift)await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);await settle();
    }

    app.main();await settle();
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    final first=saved.keys.single,original=Map.of(last);
    expect(find.byKey(const ValueKey('windows-canvas-tools')),findsOneWidget);
    final backdrop=tester.widget<ColoredBox>(find.byKey(const ValueKey('windows-neutral-canvas'))).color;
    expect(backdrop.red,backdrop.green);expect(backdrop.green,backdrop.blue);
    final initialRenders=renders;
    for(final label in ['Grid','Loupe']){
      final control=find.byKey(ValueKey('windows-canvas-$label'));
      await tap(control);
      expect(tester.widget<IconButton>(control).isSelected,true);
      await tap(control);
      expect(tester.widget<IconButton>(control).isSelected,false);
    }
    expect(renders,initialRenders);
    await tap(find.byKey(const ValueKey('windows-destinations')));
    expect(find.text('Transfer'),findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await settle();
    final autoOptions=find.byKey(const ValueKey('windows-auto-preferences'));
    final focus=Focus.of(tester.element(find.byWidget(tester.widget<IconButton>(autoOptions).icon)));
    focus.requestFocus();await settle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await settle();
    expect(find.byKey(const ValueKey('windows-form-dialog')),findsOneWidget);
    expect(find.text('Save preferences').hitTestable(),findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await settle();
    expect(find.byKey(const ValueKey('windows-form-dialog')),findsNothing);
    expect(focus.hasFocus,true);
    final stripSize=find.byKey(const ValueKey('windows-filmstrip-size'));
    await tap(stripSize);await tap(find.widgetWithText(CheckedPopupMenuItem<int>,'Large'));
    expect(tester.getSize(find.byKey(const ValueKey('windows-editor-filmstrip'))).height,116);
    await tap(stripSize);await tap(find.widgetWithText(CheckedPopupMenuItem<int>,'Medium'));
    expect(last,original);
    await tap(find.text('View').first);
    await tap(find.text('Detach live preview'));
    final session=(nativeCalls.single.arguments as Map)['liveToken'];
    expect(session,isA<String>());
    final grip=find.byKey(const ValueKey('windows-crop-handle-1-1'));
    expect(grip,findsOneWidget);
    final mouse=await tester.startGesture(tester.getCenter(grip),kind:PointerDeviceKind.mouse);
    await mouse.moveBy(const Offset(25,30));await tester.pump();
    await mouse.moveBy(const Offset(25,30));await tester.pump();
    expect(nativeCalls.where((c)=>c.method=='update'),isEmpty);
    await mouse.up();await settle();
    expect(last['zoom'],greaterThan(original['zoom'] as num));
    final cropped=Map.of(last);
    expect(nativeCalls.where((c)=>c.method=='update'),hasLength(1));
    expect(nativeCalls.last.arguments,{'liveToken':session,'rendered':frame});
    await tap(find.byKey(const ValueKey('windows-section-Adjust')));
    await tap(find.byTooltip('Brightness +1'));
    expect(last['Brightness'],1);
    expect(find.byTooltip('Saved'),findsNWidgets(2));
    // A native close is acknowledged by the next update; no implicit reopen.
    windowOpen=false;
    await tap(find.byTooltip('Brightness +1'));
    expect(last['Brightness'],2);
    expect(nativeCalls.where((c)=>c.method=='open'),hasLength(1));
    final count=nativeCalls.length;
    await shortcut(LogicalKeyboardKey.keyC,shift:true);
    final row=find.byKey(const ValueKey('windows-document-row'));
    final workspace=find.byKey(const ValueKey('windows-editor-workspace'));
    expect(row,findsNothing);
    expect(tester.getTopLeft(workspace).dy,lessThanOrEqualTo(58));
    await tap(find.byKey(const ValueKey('windows-new-tab')));
    expect(tester.getSize(row).height,28);
    expect(tester.getTopLeft(workspace).dy,lessThanOrEqualTo(86));
    final second=saved.keys.last;
    expect(second,isNot(first));expect(saved,hasLength(2));
    expect(last['zoom'],original['zoom']);
    expect(last['Brightness'],0);
    await shortcut(LogicalKeyboardKey.keyV,shift:true);
    expect(last['Brightness'],2);
    expect(last['zoom'],original['zoom']);
    expect(last['x'],original['x']);
    final pasted=Map.of(last),beforeNoop=renders;
    await shortcut(LogicalKeyboardKey.keyV,shift:true);
    expect(renders,beforeNoop,reason:'Pasting an identical recipe is not a new edit');
    await tap(find.byKey(const ValueKey('windows-history-toggle')));
    final start=find.byKey(const ValueKey('windows-history-stage-0'));
    final next=find.byKey(const ValueKey('windows-history-stage-1'));
    expect(next,findsOneWidget);
    await tap(start);expect(last['Brightness'],0);
    await tap(next);expect(last,pasted);

    await tap(find.byKey(ValueKey('windows-edit-tab-$first')));
    expect(last['Brightness'],2);
    expect(last['zoom'],cropped['zoom']);
    expect((jsonDecode(saved[first]!) as Map)['past'],hasLength(3));
    await tap(find.byKey(ValueKey('windows-edit-tab-$second')));
    expect(last,pasted);
    expect(nativeCalls.length,count,reason:'An acknowledged closed window must receive no further updates');
    await shortcut(LogicalKeyboardKey.tab);
    expect(last['zoom'],cropped['zoom']);
    await shortcut(LogicalKeyboardKey.tab,shift:true);
    expect(last,pasted);
    final middle=await tester.startGesture(tester.getCenter(find.byKey(ValueKey('windows-edit-tab-$first'))),
      kind:PointerDeviceKind.mouse,buttons:kMiddleMouseButton);
    await middle.up();await settle();
    expect(find.byKey(ValueKey('windows-edit-tab-$first')),findsNothing);
    expect(saved,hasLength(2),reason:'Closing a tab never deletes the saved project');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
