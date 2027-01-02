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
    expect(find.byKey(const ValueKey('windows-canvas-tools')),findsNothing);
    final backdrop=tester.widget<ColoredBox>(find.byKey(const ValueKey('windows-neutral-canvas'))).color;
    expect(backdrop.red,backdrop.green);expect(backdrop.green,backdrop.blue);
    final initialRenders=renders;
    for(final action in [('Image','Composition grid'),('View','Loupe')]){
      final menu=find.widgetWithText(SubmenuButton,action.$1);
      final control=find.widgetWithText(MenuItemButton,action.$2);
      bool selected()=>(tester.widget<MenuItemButton>(control).leadingIcon as SizedBox).child is Icon;
      await tap(menu);expect(selected(),false);
      await tap(control);
      await tap(menu);expect(selected(),true);
      await tap(control);
      await tap(menu);expect(selected(),false);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);await settle();
    }
    expect(renders,initialRenders);
    void checkHeaderAndTabs(String lastId){
      Rect bounds(String key)=>tester.getRect(find.byKey(ValueKey(key)));
      final home=bounds('windows-editor-home');
      final undo=bounds('windows-editor-undo');
      for(final key in ['windows-editor-home','windows-editor-undo',
          'windows-nav-library','windows-nav-editor','windows-nav-batchWorkspace','windows-nav-finish']){
        final control=find.byKey(ValueKey(key));
        final button=tester.widget<IconButton>(control);
        expect((button.icon as Icon).size,18,reason:'$key uses the same glyph size');
        expect(bounds(key).size,const Size(36,32),reason:'$key uses the same compact control size');
        expect(bounds(key).center.dy,closeTo(home.center.dy,1));
      }
      expect(undo.width,home.width);
      expect(find.byKey(const ValueKey('windows-destinations')),findsNothing);
      var right=home.right;
      for(final id in ['library','editor','batchWorkspace','finish']){
        final key='windows-nav-$id';
        final control=find.byKey(ValueKey(key));
        expect(control.hitTestable(),findsOneWidget);
        final button=tester.widget<IconButton>(control);
        expect(button.onPressed,id=='editor'?isNull:isNotNull);
        expect(button.tooltip,isNotEmpty);
        final rect=bounds(key);
        expect(rect.center.dy,closeTo(home.center.dy,1));
        expect(rect.left,closeTo(right,1));
        right=rect.right;
      }
      final search=bounds('windows-command-search');
      expect(search.center.dy,closeTo(home.center.dy,1));
      expect(search.left,greaterThanOrEqualTo(right));
      expect(search.left-right,lessThanOrEqualTo(64));
      final close=bounds('windows-close-tab-$lastId');
      final add=bounds('windows-new-tab');
      expect(add.left,closeTo(close.right,1));
      expect(add.center.dy,closeTo(close.center.dy,1));
    }
    checkHeaderAndTabs(first);
    expect(tester.widget<IconButton>(find.byKey(const ValueKey('windows-nav-finish'))).tooltip,'Transfer');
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
    await tap(find.byKey(const ValueKey('windows-section-Frame')));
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
    checkHeaderAndTabs(second);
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
    await tap(find.byKey(const ValueKey('windows-nav-finish')));
    expect(find.widgetWithText(AppBar,'Review photo'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });

  for(final pro in [false,true]){
    testWidgets('Windows preview menu replaces the toolbar without losing tools (Pro=$pro)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=Size(pro?1600:1280,900);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final calls=<String>[],refreshes=<Map>[];
      var renders=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','proEdit':pro};
          case 'projects':case 'list':return [];
          case 'pick':case 'saveProject':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return png;
          case 'desktopOriginalCrop':case 'desktopAdjustedCrop':case 'desktopOutputProof':
            calls.add(call.method);return png;
          case 'draft':return {'texture':300};
          case 'render':renders++;return {'texture':1200,'thumb':png};
          case 'refreshProof':refreshes.add(Map.of(call.arguments as Map));return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      Future<void> tap(Finder finder)async{
        await tester.ensureVisible(finder);
        await tester.tap(finder);await tester.pumpAndSettle();
      }
      Future<void> menu(String name)=>tap(find.widgetWithText(SubmenuButton,name));
      Finder item(String label)=>find.widgetWithText(MenuItemButton,label);
      bool checked(String label)=>(tester.widget<MenuItemButton>(item(label)).leadingIcon as SizedBox).child is Icon;
      Future<void> view(String label)async{await menu('View');await tap(item(label));}
      Future<void> stageMenu()async{
        await menu('View');await tap(find.byKey(const ValueKey('windows-preview-stage-menu')));
      }
      Future<void> dismiss()async{
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
      }
      app.main();await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      expect(find.byKey(const ValueKey('windows-canvas-tools')),findsNothing);
      expect(find.byKey(const ValueKey('windows-pro-tool-options')),findsNothing);
      final pane=find.byKey(const ValueKey('auto-preview-pane'));
      final canvas=find.byKey(const ValueKey('windows-canvas-pane'));
      expect(tester.getTopLeft(pane).dy,tester.getTopLeft(canvas).dy,
        reason:'No empty toolbar gutter');
      final count=renders;
      await tap(find.byKey(const ValueKey('windows-section-Adjust')));
      await stageMenu();
      expect(checked('Rendered'),true);
      await tap(item('Original'));
      expect(calls,['desktopOriginalCrop']);
      await stageMenu();expect(checked('Original'),true);await tap(item('Adjusted'));
      expect(calls,['desktopOriginalCrop','desktopAdjustedCrop']);
      await stageMenu();expect(checked('Adjusted'),true);await tap(item('Rendered'));
      expect(renders,count);

      await view('Split comparison');
      final semantics=tester.ensureSemantics();
      try{expect(find.bySemanticsLabel('Split view'),findsOneWidget);}finally{semantics.dispose();}
      await menu('View');expect(checked('Split comparison'),true);
      await tap(item('Split comparison'));
      expect(find.text('A/B'),findsNothing);
      expect(renders,count);

      await view('E Ink simulation');
      expect(refreshes.last['paper'],1);
      expect(find.byTooltip('Turn off E Ink simulation'),findsOneWidget);
      await menu('View');expect(checked('E Ink simulation'),true);
      await tap(item('E Ink simulation'));
      expect(refreshes.last['paper'],0);
      expect(find.byTooltip('Turn off E Ink simulation'),findsNothing);
      expect(renders,count,reason:'Simulation refreshes only the display');
      final simulation=find.byKey(const PageStorageKey('windows-paper-simulation'));
      final inspector=find.byKey(const PageStorageKey('windows-adjustment-list'));
      if(simulation.evaluate().isEmpty){
        await tester.scrollUntilVisible(simulation,200,
          scrollable:find.descendant(of:inspector,matching:find.byType(Scrollable)).first);
      }
      final simulationTitle=find.descendant(of:simulation,matching:find.text('Frame simulation'));
      await tap(simulationTitle);
      final light=find.byKey(const ValueKey('windows-paper-heading-light'));
      final distance=find.byKey(const ValueKey('windows-paper-heading-distanceSim'));
      final lamp=find.byKey(const ValueKey('windows-paper-options-light'));
      final viewing=find.byKey(const ValueKey('windows-paper-options-distanceSim'));
      void checkSimulation(){
        expect(tester.getRect(light).left,closeTo(tester.getRect(distance).left,1));
        expect(tester.getRect(light).left,closeTo(tester.getRect(lamp).left,1));
        expect(tester.getRect(distance).left,closeTo(tester.getRect(viewing).left,1));
        expect(tester.getRect(lamp).top-tester.getRect(light).bottom,closeTo(8,1));
        expect(tester.getRect(distance).top-tester.getRect(lamp).bottom,closeTo(12,1));
        expect(tester.getRect(viewing).top-tester.getRect(distance).bottom,closeTo(8,1));
        expect(tester.takeException(),isNull);
      }
      checkSimulation();
      final previewCount=refreshes.length;
      tester.platformDispatcher.textScaleFactorTestValue=1.25;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      // The lazily built inspector row may leave its cache while earlier
      // adjustment text grows. Scroll it back without changing its expansion.
      if(simulation.evaluate().isEmpty){
        await tester.scrollUntilVisible(simulation,200,
          scrollable:find.descendant(of:inspector,matching:find.byType(Scrollable)).first);
      }
      await tester.ensureVisible(simulationTitle);await tester.pumpAndSettle();
      expect(light,findsOneWidget,reason:'The group remains expanded after text scaling');
      checkSimulation();
      expect(refreshes,hasLength(previewCount));
      final warm=find.byKey(const ValueKey('windows-paper-light-1'));
      await tap(warm);
      expect(refreshes.last['paper'],1);expect(refreshes.last['light'],1);
      await tap(find.byKey(const ValueKey('windows-paper-distanceSim-2')));
      expect(refreshes.last['distanceSim'],2);
      await tap(find.byKey(const ValueKey('windows-paper-light-0')));
      await tap(find.byKey(const ValueKey('windows-paper-distanceSim-0')));
      await tap(find.byKey(const ValueKey('windows-paper-enabled')));
      expect(refreshes.last['paper'],0);expect(renders,count);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      await tap(simulationTitle);
      if(pro){
        await menu('Tools');expect(tester.widget<MenuItemButton>(item('Options')).onPressed,isNotNull);
        expect(item('Tools'),findsNothing);
        expect(item('History'),findsOneWidget);
        await tap(item('Options'));
        expect(find.byKey(const ValueKey('windows-tool-dialog')),findsNothing);
        expect(find.byKey(const ValueKey('option-panel-Adjust')),findsOneWidget);
        await tap(find.byKey(const ValueKey('option-tab-Dither')));
        expect(find.byKey(const ValueKey('option-panel-Dither')),findsOneWidget);
        expect(tester.getRect(canvas).overlaps(tester.getRect(find.byKey(const ValueKey('option-panel-Dither')))),isFalse);
        await dismiss();
      }

      await menu('Image');await tap(item('Frame'));
      expect(find.byKey(const ValueKey('windows-crop-handle-1-1')),findsOneWidget);
      await tap(find.byKey(const ValueKey('windows-section-Adjust')));
      await view('Loupe');

      // In a snapped window the normal menu bar is hidden. Right-click still
      // reaches the same commands and reports the current checked state.
      tester.view.physicalSize=const Size(740,900);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('windows-command-menu')),findsNothing);
      await tester.tap(pane,buttons:kSecondaryMouseButton);await tester.pumpAndSettle();
      final loupe=find.widgetWithText(CheckedPopupMenuItem<String>,'Loupe');
      expect(tester.widget<CheckedPopupMenuItem<String>>(loupe).checked,true);
      expect(find.text('Compare original and rendered'),findsOneWidget);
      expect(find.text('Full screen preview'),findsOneWidget);
      await tap(loupe);
      await tester.tap(pane,buttons:kSecondaryMouseButton);await tester.pumpAndSettle();
      expect(tester.widget<CheckedPopupMenuItem<String>>(loupe).checked,false);
      await dismiss();
      expect(renders,count);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }

}
