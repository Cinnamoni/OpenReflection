// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final scenario in [(const Size(360,740),1.0),(const Size(390,844),1.0),
      (const Size(320,640),1.0),(const Size(390,844),1.3)]){
    final (size,scale)=scenario;
    testWidgets('Success actions fit without internal scrolling ($size, scale=$scale)',(tester)async{
      tester.view.physicalSize=size;tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue=scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async=>{'busy':false,'accepted':true,'percent':100,'text':'Your frame is refreshing.','log':''});
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        home:app.Review(onePixelPng(),'Review photo',hardware:'skipper',extra:false,
        completionSummary:'Skipper Balanced · Skipper Calibrated · Regional Diffusion',
        onFavorite:()async{},onSaveProfile:(_)async=>true)));
      await tester.pumpAndSettle();
      final art=find.byKey(const ValueKey('transfer-artwork'));
      final before=tester.getRect(art);
      await tester.tap(find.byKey(const ValueKey('transfer-primary')));await tester.pumpAndSettle();
      final dock=find.byKey(const ValueKey('gallery-transfer-dock'));
      final scroll=find.descendant(of:dock,matching:find.byType(Scrollable)).first;
      final overflow=tester.state<ScrollableState>(scroll).position.maxScrollExtent;
      debugPrint('success overflow $size: $overflow');
      expect(overflow,closeTo(0,.1),reason:'The complete success action box must fit on an ordinary phone.');
      for(final label in ['Photo sent','Your frame is refreshing.','Add to Favorites','Save as Profile','Done']){
        expect(find.text(label).hitTestable(),findsOneWidget);
      }
      expect(tester.getRect(art),before);
      await tester.tap(find.text('Add to Favorites'));await tester.pumpAndSettle();
      await tester.tap(find.text('Save as Profile'));await tester.pumpAndSettle();
      expect(find.text('Added to Favorites').hitTestable(),findsOneWidget);
      expect(find.text('Profile saved').hitTestable(),findsOneWidget);
      expect(tester.state<ScrollableState>(scroll).position.maxScrollExtent,closeTo(0,.1));
      expect(tester.getRect(art),before);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('Ready controls have no blank space above the Send button; Looks cards have a clear gap',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':['Off','Skipper'],
          'defaultColor':1,'languageCode':'en','Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off','Paper'],'Filter':['Natural','Gallery'],'full':[1],'projectTags':'{}'};
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}','proEdit':true,'confirmSend':false};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'render':return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'snapshot':case 'optionPreview':return png;
        case 'saveProject':case 'releaseSource':return true;
        case 'send':return {'busy':false,'accepted':true,'percent':100,'text':'Your frame is refreshing.','log':''};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.widgetWithText(TextButton,'Done'));
    final action=find.byKey(const ValueKey('gallery-send'));
    final options=find.widgetWithText(TextButton,'Settings');
    final gap=tester.getRect(action).top-tester.getRect(options).bottom;
    debugPrint('ready gap: $gap');
    expect(options.hitTestable(),findsOneWidget);
    expect(action.hitTestable(),findsOneWidget);
    await tap(find.widgetWithText(TextButton,'Edit'));
    await tap(find.text('Looks'));
    await tap(find.byTooltip('Looks options'));
    final panel=find.byKey(const ValueKey('option-panel-Looks'));
    final filter=find.byKey(const ValueKey('option-choice-Filter')),texture=find.byKey(const ValueKey('option-choice-Texture'));
    if(filter.evaluate().isEmpty)await tester.scrollUntilVisible(filter,160,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(texture);await tester.pumpAndSettle();
    final spacing=tester.getRect(texture).top-tester.getRect(filter).bottom;
    debugPrint('Filter/Texture spacing: $spacing');
    expect(spacing,greaterThanOrEqualTo(8));
    expect(gap,inInclusiveRange(0,12));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Accessible short viewport keeps success actions reachable and Done fixed',(tester)async{
    tester.view.physicalSize=const Size(320,400);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async=>{'busy':false,'accepted':true,'percent':100,'text':'Your frame is refreshing.','log':''});
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:app.Review(onePixelPng(),'Review photo',hardware:'skipper',extra:false,
        completionSummary:'Skipper Balanced · Skipper Calibrated · Regional Diffusion',
        onFavorite:()async{},onSaveProfile:(_)async=>true)));
    await tester.pumpAndSettle();
    final primary=find.byKey(const ValueKey('transfer-primary'));
    await tester.tap(primary);await tester.pumpAndSettle();
    final doneRect=tester.getRect(primary);
    for(final label in ['Photo sent','Add to Favorites','Save as Profile']){
      await tester.ensureVisible(find.text(label));await tester.pumpAndSettle();
      expect(find.text(label).hitTestable(),findsOneWidget);
      expect(primary.hitTestable(),findsOneWidget);
      expect(tester.getRect(primary),doneRect);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
