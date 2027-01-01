// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

class HelpFixture {
  HelpFixture(){
    TestWidgetsFlutterBinding.ensureInitialized();
    setUpAll(() async {await app.loadLanguagePacks();});
    tearDown((){messenger.setMockMethodCallHandler(app.bridge,null);app.norwegian=false;});
  }
  late final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls=<MethodCall>[];
  void mockSettings({String appearance="Dark"}){
    calls.clear();
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':appearance};
      if(call.method=='catalog')return {'Profile':['Default'],'Color':['Off','Skipper'],'Dither':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'defaultColor':1};
      if(call.method=='setting')return true;
      return null;
    });
  }
  void viewport(WidgetTester tester,Size size,{double scale=1}){
    tester.view.physicalSize=size;tester.view.devicePixelRatio=1;
    tester.view.padding=const FakeViewPadding(top:24,bottom:24);
    tester.platformDispatcher.textScaleFactorTestValue=scale;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  Future<void> openSettings(WidgetTester tester,{bool nb=false,Brightness brightness=Brightness.dark})async{
    app.norwegian=nb;mockSettings();
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(brightness),home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
  }
  // These checks need the requested article text, not a particular drag
  // distance. Leave a quarter of the viewport overlapping between drags
  // so even a short heading can be built before it scrolls out of view.
  Future<void> findArticleText(WidgetTester tester,Finder target,Finder scroll)async{
    if(target.evaluate().isNotEmpty)return;
    final viewport=tester.state<ScrollableState>(scroll).position.viewportDimension;
    await tester.scrollUntilVisible(target,viewport*.75,scrollable:scroll,maxScrolls:100);
  }
  Future<void> visibleTap(WidgetTester tester,Finder item,{Finder? scrollable})async{
    if(item.evaluate().isEmpty)await tester.scrollUntilVisible(item,300,maxScrolls:100,scrollable:scrollable??find.byType(Scrollable).first);
    await tester.ensureVisible(item);
    if(tester.binding.hasScheduledFrame)await tester.pumpAndSettle();
    await tester.tap(item.hitTestable());await tester.pumpAndSettle(const Duration(milliseconds:250));
  }
  // Full instructions are intentionally no longer part of the slide.
  // Assert the same localized article content through its explicit action,
  // then return to the unchanged illustrated page.
  Future<void> readDetails(WidgetTester tester,String body,{String? title})async{
    expect(find.byKey(const ValueKey('help-document-scroll')),findsNothing);
    await visibleTap(tester,find.byKey(const ValueKey('help-read-steps')));
    final scroll=find.descendant(of:find.byKey(const ValueKey('help-document-scroll')),matching:find.byType(Scrollable)).first;
    if(title!=null){
      final heading=find.text(title);
      await findArticleText(tester,heading,scroll);
      expect(heading,findsOneWidget);
    }
    final detail=find.text(body);
    await findArticleText(tester,detail,scroll);
    await tester.ensureVisible(detail);await tester.pumpAndSettle();
    expect(detail,findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-document-scroll')),findsNothing);
    expect(find.byKey(const ValueKey('help-visual')),findsOneWidget);
  }
  static const docs=[
    [('first','Send your first photo'),('home','Find your way around Home'),('frame','Fit, Fill and framing'),('transfer','Send and refresh the frame')],
    [('phone-tap','Send from Windows with a phone tap'),('library-sync','Library sync')],
    [('auto','Auto: choose a good result'),('profiles','Profiles and colour styles'),('colours','Colour tables explained'),('dither','Dithering and smooth gradients'),('adjust','Brightness, contrast and detail'),('compare','Preview, compare and history'),('pro','Quick Edit and advanced tools'),('patterns','Pattern controls and experimental finishes'),('local','Colour mixer and local adjustments'),('lab','Lab, test sheets and diagnostics')],
    [('projects','Projects, albums and favourites'),('library-groups','Variations and stacks'),('saved','Saved photos: Favourites and Sent'),('looks','Save and reuse looks'),('collage','Build a photo collage'),('collage-boards','Save and reopen collages'),('reading','Read and send book pages')],
    [('table_styles','Creative colour table reference'),('calibration','Camera calibration: when and why'),('wizard','Measure a calibration chart'),('lut','Calibration profiles and LUT files')],
    [('settings','Appearance and performance'),('frameprefs','Frame and transfer settings'),('updates','Updates and protecting your work'),('troubleshoot','Troubleshooting checklist')],
  ];
}
