// SPDX-License-Identifier: GPL-3.0-only
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Windows workspace bounds and invalid preference recovery',(){
    final layout=app.DesktopWorkspaceLayout.fromJson({
      'navigationWidth':999,'inspectorWidth':-2,'navigationVisible':false,
      'inspectorVisible':1,'filmstripVisible':false,
    });
    expect(layout.navigationWidth,260);
    expect(layout.inspectorWidth,320);
    expect(layout.navigationVisible,false);
    expect(layout.inspectorVisible,true);
    expect(layout.filmstripVisible,false);
    for(final height in [68,92,116]){
      final sized=layout.copyWith(filmstripHeight:height);
      expect(app.DesktopWorkspaceLayout.fromJson(sized.toJson()).filmstripHeight,height);
      expect(sized.copyWith(filmstripHeight:92).filmstripHeight,92);
    }
    expect(layout.copyWith(filmstripHeight:999).filmstripHeight,92);
    expect(app.DesktopWorkspaceLayout.fromJson(layout.toJson()).toJson(),layout.toJson());
    expect(app.DesktopWorkspaceLayout.fromJson(null).toJson(),
      const app.DesktopWorkspaceLayout().toJson());
    expect(app.DesktopWorkspaceLayout.fits(const Size(1079,720),16),false);
    expect(app.DesktopWorkspaceLayout.fits(const Size(1280,419),16),false);
    expect(app.DesktopWorkspaceLayout.fits(const Size(1280,720),24),false);
    expect(app.DesktopWorkspaceLayout.fits(const Size(1080,420),16),true);
    final wide=layout.copyWith(navigationVisible:true,inspectorWidth:480);
    final stopwatch=Stopwatch()..start();
    for(var i=0;i<1000;i++){
      for(final width in [960.0,1080.0,1280.0,1440.0,1920.0,2560.0,3840.0]){
        final g=wide.geometry(width);
        expect(g.centre,greaterThanOrEqualTo(360));
        expect(g.navigation+g.inspector+g.centre+16,closeTo(width,0.01));
      }
    }
    stopwatch.stop();
    // Diagnostic only: VM speed is not a correctness criterion.
    // ignore: avoid_print
    print('Windows workspace 7000 geometry checks: ${stopwatch.elapsedMicroseconds} us');
  });
  testWidgets('desktop panels resize and collapse without removing the canvas',(tester)async{
    tester.view.physicalSize=const Size(1280,720);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var layout=const app.DesktopWorkspaceLayout();
    var saves=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(
      builder:(context,setState)=>app.DesktopWorkspaceShell(
        layout:layout,navigation:const Text('Nav slot'),inspector:const Text('Inspector slot'),
        canvas:const Text('Canvas slot'),filmstrip:const Text('Filmstrip slot'),status:const Text('Status slot'),
        onLayoutChanged:(next)=>setState(()=>layout=next),onLayoutSettled:()=>saves++,
      )))));
    expect(find.text('Nav slot'),findsOneWidget);
    expect(find.text('Inspector slot'),findsOneWidget);
    final divider=find.byKey(const ValueKey('windows-navigation-divider'));
    await tester.drag(divider,const Offset(55,0));
    await tester.pumpAndSettle();
    expect(layout.navigationWidth,greaterThan(190));
    expect(saves,1);
    await tester.tap(divider);await tester.pump(const Duration(milliseconds:80));
    await tester.tap(divider);await tester.pumpAndSettle();
    expect(layout.navigationWidth,190);
    expect(layout.inspectorWidth,350);
    expect(saves,2);
    await tester.tap(find.byKey(const ValueKey('windows-toggle-inspector')));
    await tester.pumpAndSettle();
    expect(layout.inspectorVisible,false);
    expect(find.text('Inspector slot'),findsNothing);
    await tester.tap(find.byKey(const ValueKey('windows-toggle-navigation')));
    await tester.pumpAndSettle();
    expect(find.text('Nav slot'),findsNothing);
    expect(find.text('Canvas slot'),findsOneWidget);
    expect(find.text('Filmstrip slot'),findsOneWidget);
    expect(saves,4);
    expect(tester.takeException(),isNull);
  });
  testWidgets('desktop pane widths expose bounded semantic actions and hide while collapsed',(tester)async{
    tester.view.physicalSize=const Size(1280,720);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var layout=const app.DesktopWorkspaceLayout();
    var saves=0;
    final handle=tester.ensureSemantics();
    try{
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(
        builder:(context,setState)=>app.DesktopWorkspaceShell(
          layout:layout,navigation:const Text('Nav slot'),inspector:const Text('Inspector slot'),
          canvas:const Text('Canvas slot'),filmstrip:const Text('Filmstrip slot'),status:const Text('Status slot'),
          onLayoutChanged:(next)=>setState(()=>layout=next),onLayoutSettled:()=>saves++,
        )))));
      final nav=find.bySemanticsLabel('Navigation width'),inspector=find.bySemanticsLabel('Inspector width');
      expect(nav,findsOneWidget);expect(inspector,findsOneWidget);
      final node=tester.getSemantics(nav);
      expect(node.getSemanticsData().hasFlag(ui.SemanticsFlag.isSlider),isTrue);
      expect(node.getSemanticsData().value,'190');
      tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,ui.SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(layout.navigationWidth,198);
      expect(tester.getSemantics(nav).getSemanticsData().value,'198');
      expect(saves,1);
      final inspectNode=tester.getSemantics(inspector);
      expect(inspectNode.getSemanticsData().value,'350');
      tester.binding.pipelineOwner.semanticsOwner!.performAction(inspectNode.id,ui.SemanticsAction.decrease);
      await tester.pumpAndSettle();
      expect(layout.inspectorWidth,342);
      expect(tester.getSemantics(inspector).getSemanticsData().value,'342');
      expect(saves,2);
      await tester.tap(find.byKey(const ValueKey('windows-toggle-navigation')));
      await tester.pumpAndSettle();
      expect(nav,findsNothing);
      expect(inspector,findsOneWidget);
      expect(find.text('Canvas slot'),findsOneWidget);
      expect(saves,3);
    }finally{handle.dispose();}
  });
  testWidgets('Windows wide workspace retains the shared editor recipe when focusing and resizing',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map? lastRecipe;
    var renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'claimLaunchAnimation':return false;
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return png;
        case 'draft':return {'texture':300};
        case 'render':renders++;lastRecipe=Map.of(call.arguments as Map);
          return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    const screens=[
      (size:Size(1920,1080),ratio:1.0),
      (size:Size(2560,1440),ratio:1.25),
      (size:Size(3840,2160),ratio:1.5),
      (size:Size(3840,2160),ratio:2.0),
      (size:Size(3440,1440),ratio:1.25),
      (size:Size(5120,1440),ratio:1.0),
      (size:Size(1350,2400),ratio:1.25),
    ];
    for(final screen in screens){
      tester.view.devicePixelRatio=screen.ratio;
      tester.view.physicalSize=screen.size;
      await tester.pumpAndSettle();
      final width=tester.getSize(find.byKey(const ValueKey('home-landscape-layout'))).width;
      expect(width,lessThanOrEqualTo(2400));
      if(screen.size.width==5120)expect(width,greaterThan(1600));
      expect(find.byKey(const ValueKey('home-choose-photo')).hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    }
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(1280,800);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
    await tester.pumpAndSettle();
    final workspace=find.byKey(const ValueKey('windows-editor-workspace'));
    final focus=find.byKey(const ValueKey('windows-focus-toggle'));
    expect(workspace,findsOneWidget);
    expect(renders,greaterThan(0));
    final before=Map.of(lastRecipe!),count=renders;
    // Filtering and choosing a workspace must not touch the render recipe.
    await tester.tap(find.byKey(const ValueKey('windows-modified-only')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Modified settings'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('windows-modified-only')));
    await tester.pumpAndSettle();
    final header=find.byType(AppBar);
    expect(find.descendant(of:header,matching:find.byKey(const ValueKey('windows-workspace-presets'))),findsNothing);
    expect(find.descendant(of:header,matching:find.text('Dock history')),findsNothing);
    for(final label in ['Open','Compare','Save project','Export PNG','Send to Skipper','Settings']){
      expect(find.descendant(of:header,matching:find.text(label)),findsNothing);
      expect(find.descendant(of:header,matching:find.byWidgetPredicate((widget)=>
        widget is Tooltip&&(widget.message==label||widget.message?.startsWith('$label (')==true))),findsNothing);
    }
    expect(find.byKey(const ValueKey('windows-auto-preferences')),findsOneWidget);
    Future<void> openView()async{
      await tester.tap(find.widgetWithText(SubmenuButton,'View'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.widgetWithText(SubmenuButton,'File'));
    await tester.pumpAndSettle();
    for(final label in ['Choose photo','Save project','Export PNG','Send to Skipper via phone NFC']){
      final item=find.widgetWithText(MenuItemButton,label);
      expect(item,findsOneWidget);
      expect(tester.widget<MenuItemButton>(item).onPressed,isNotNull);
    }
    await tester.tap(find.widgetWithText(SubmenuButton,'File'));
    await tester.pumpAndSettle();
    await openView();
    expect(tester.widget<MenuItemButton>(find.widgetWithText(MenuItemButton,'Compare original and rendered')).onPressed,isNotNull);
    await tester.tap(find.byKey(const ValueKey('windows-workspace-presets')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Standard').last);
    await tester.pumpAndSettle();
    expect(lastRecipe,before);
    expect(renders,count);
    await openView();
    await tester.tap(find.widgetWithText(MenuItemButton,'Dock history'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-history-stage-0')),findsOneWidget);
    await openView();
    await tester.tap(find.widgetWithText(MenuItemButton,'Dock history'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-history-stage-0')),findsNothing);
    expect(lastRecipe,before);
    expect(renders,count);
    for(final screen in screens){
      tester.view.devicePixelRatio=screen.ratio;
      tester.view.physicalSize=screen.size;
      await tester.pumpAndSettle();
      expect(workspace,findsOneWidget);
      final pane=tester.getRect(find.byKey(const ValueKey('auto-preview-pane')));
      expect(pane.width,greaterThanOrEqualTo(360));
      expect(pane.left,greaterThanOrEqualTo(0));
      expect(pane.right,lessThanOrEqualTo(screen.size.width/screen.ratio));
      expect(lastRecipe,before);
      expect(renders,count);
      expect(tester.takeException(),isNull);
    }
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(1280,800);
    await tester.pumpAndSettle();
    await tester.tap(focus);await tester.pumpAndSettle();
    expect(workspace,findsNothing);
    expect(find.byKey(const ValueKey('auto-preview-pane')),findsOneWidget);
    await tester.tap(focus);await tester.pumpAndSettle();
    expect(workspace,findsOneWidget);
    tester.view.physicalSize=const Size(980,680);
    await tester.pumpAndSettle();
    expect(workspace,findsOneWidget);
    final nav=find.byKey(const ValueKey('windows-navigation-pane'));
    expect(tester.getSize(nav).width,48);
    await tester.tap(find.byKey(const ValueKey('windows-toggle-navigation')));
    await tester.pumpAndSettle();
    expect(tester.getSize(nav).width,greaterThan(48));
    expect(tester.getSize(find.byKey(const ValueKey('auto-preview-pane'))).width,greaterThanOrEqualTo(360));
    tester.view.physicalSize=const Size(840,680);
    await tester.pumpAndSettle();
    expect(workspace,findsNothing);
    expect(find.byKey(const ValueKey('editor-controls-panel')),findsOneWidget);
    expect(lastRecipe,before);
    expect(renders,count);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  for(final configuration in [
    (mode:'Full',reduced:false,moves:true),
    (mode:'Off',reduced:false,moves:false),
    (mode:'Full',reduced:true,moves:false),
    (mode:'Minimal',reduced:false,moves:false),
  ]){
    testWidgets('desktop navigation respects motion policy ${configuration.mode} reduced=${configuration.reduced}',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.platformDispatcher.accessibilityFeaturesTestValue=
        FakeAccessibilityFeatures(disableAnimations:configuration.reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      tester.view.physicalSize=const Size(1280,800);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      Map? lastRecipe;
      int renders=0,saves=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':configuration.mode};
          case 'claimLaunchAnimation':return false;
          case 'projects':case 'list':return [];
          case 'pick':case 'saveProject':return true;
          case 'saveDesktopLayout':saves++;return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return png;
          case 'draft':return {'texture':300};
          case 'render':renders++;lastRecipe=Map.of(call.arguments as Map);
            return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.pumpAndSettle();
      final nav=find.byKey(const ValueKey('windows-navigation-pane'));
      final toggle=find.byKey(const ValueKey('windows-toggle-navigation'));
      final canvas=find.byKey(const ValueKey('windows-canvas-pane'));
      expect(nav,findsOneWidget);
      expect(renders,greaterThan(0));
      final recipe=Map.of(lastRecipe!),count=renders,wide=tester.getSize(nav).width;
      final previewElement=tester.element(canvas);
      expect(wide,190);
      await tester.tap(toggle);
      await tester.pump();
      await tester.pump(const Duration(milliseconds:40));
      final mid=tester.getSize(nav).width;
      if(configuration.moves){
        expect(mid,greaterThan(48));
        expect(mid,lessThan(wide));
        // Reverse while the sidebar is moving, keeping its actual width.
        await tester.tap(toggle);
        await tester.pump();
        expect(tester.getSize(nav).width,closeTo(mid,1));
        await tester.pump(const Duration(milliseconds:40));
        expect(tester.getSize(nav).width,greaterThan(mid));
        await tester.pumpAndSettle();
        expect(tester.getSize(nav).width,wide);
        await tester.tap(toggle);
        await tester.pumpAndSettle();
      }else{
        expect(mid,48);
      }
      expect(tester.getSize(nav).width,48);
      expect(tester.element(canvas),same(previewElement));
      expect(tester.getSize(canvas).width,greaterThanOrEqualTo(360));
      await tester.tap(toggle);
      await tester.pump();
      if(configuration.moves){
        await tester.pump(const Duration(milliseconds:40));
        expect(tester.getSize(nav).width,greaterThan(48));
        expect(tester.getSize(nav).width,lessThan(wide));
      }else{
        expect(tester.getSize(nav).width,wide);
      }
      await tester.pumpAndSettle();
      expect(tester.getSize(nav).width,wide);
      expect(tester.element(canvas),same(previewElement));
      expect(lastRecipe,recipe);
      expect(renders,count);
      expect(saves,configuration.moves?4:2);
      if(configuration.moves){
        // Changes to window size and the divider are direct manipulation,
        // not another animated transition.
        tester.view.physicalSize=const Size(1120,740);
        await tester.pumpAndSettle();
        final divider=find.byKey(const ValueKey('windows-navigation-divider'));
        final drag=await tester.startGesture(tester.getCenter(divider));
        await drag.moveBy(const Offset(48,0));
        await tester.pump();
        expect(tester.getSize(nav).width,greaterThan(wide));
        final dragged=tester.getSize(nav).width;
        await drag.up();
        await tester.pumpAndSettle();
        expect(tester.getSize(nav).width,dragged);
        await tester.tap(toggle);
        await tester.pump();
        await tester.pump(const Duration(milliseconds:25));
        expect(tester.getSize(nav).width,greaterThan(48));
        expect(tester.getSize(canvas).width,greaterThanOrEqualTo(360));
        // Turning system motion off mid-flight finishes the requested
        // collapse in this frame rather than leaving a stranded rail.
        tester.platformDispatcher.accessibilityFeaturesTestValue=
          const FakeAccessibilityFeatures(disableAnimations:true);
        await tester.pump();
        expect(tester.getSize(nav).width,48);
        await tester.tap(toggle);
        await tester.pump();
        expect(tester.getSize(nav).width,dragged);
        expect(tester.getSize(canvas).width,greaterThanOrEqualTo(360));
        expect(tester.element(canvas),same(previewElement));
        expect(lastRecipe,recipe);
        expect(renders,count);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }

  for(final configuration in [(mode:'Full',reduced:false),(mode:'Off',reduced:false),
      (mode:'Minimal',reduced:false),(mode:'Full',reduced:true)])testWidgets(
      'Windows wheel zoom settles at the cursor without a render (${configuration.mode}, reduced=${configuration.reduced})',(tester)async{
    final mode=configuration.mode;
    final animated=mode=='Full'&&!configuration.reduced;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:configuration.reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();Map? recipe;var renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':mode};
        case 'claimLaunchAnimation':return false;
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return png;
        case 'draft':return {'texture':300};
        case 'render':renders++;recipe=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-section-Adjust')));await tester.pumpAndSettle();
    final before=Map.of(recipe!),count=renders;
    final artwork=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==1200);
    final viewport=find.ancestor(of:artwork,matching:find.byWidgetPredicate(
      (w)=>w is GestureDetector&&w.onScaleStart!=null)).first;
    final area=tester.getRect(viewport);
    final point=area.center+Offset(area.width*.15,area.height*.1);
    double scale()=>tester.getRect(artwork).width/area.width;
    Offset region(){final r=tester.getRect(artwork);return Offset((point.dx-r.left)/r.width,(point.dy-r.top)/r.height);}
    final original=region();
    Future<void> wheel(double delta)async{
      await tester.sendEventToBinding(PointerScrollEvent(position:point,scrollDelta:Offset(0,delta),kind:PointerDeviceKind.mouse));
      await tester.pump();
    }
    await wheel(-200);await tester.pump(const Duration(milliseconds:16));
    final firstTarget=math.exp(.36);
    if(animated){
      expect(scale(),greaterThan(1));expect(scale(),lessThan(firstTarget));
    }else{expect(scale(),closeTo(firstTarget,.001));}
    await wheel(-150);await tester.pump(const Duration(milliseconds:16));
    await wheel(100);await tester.pumpAndSettle();
    expect(scale(),closeTo(math.exp(.45),.001));
    expect(region().dx,closeTo(original.dx,.001));expect(region().dy,closeTo(original.dy,.001));
    final zoom=find.byKey(const ValueKey('windows-canvas-zoom'));
    expect(find.descendant(of:zoom,matching:find.text('1.57×')),findsOneWidget);
    await wheel(-500);await tester.pump(const Duration(milliseconds:16));
    if(animated){
      tester.platformDispatcher.accessibilityFeaturesTestValue=const FakeAccessibilityFeatures(disableAnimations:true);
      await tester.pump(const Duration(milliseconds:16));
      expect(scale(),closeTo(math.exp(1.35),.001));
    }
    final reset=find.byTooltip('Reset inspection zoom (Ctrl+0)');
    final alternate=find.byTooltip('Reset inspection zoom');
    await tester.tap(reset.evaluate().isNotEmpty?reset:alternate);await tester.pumpAndSettle();
    expect(scale(),closeTo(1,.001));expect(recipe,before);expect(renders,count);
    for(final value in [2.0,1.0]){
      await tester.tap(zoom);await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('windows-zoom-$value')));await tester.pumpAndSettle();
      expect(scale(),closeTo(value,.001));
      expect(recipe,before);expect(renders,count);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });

}
