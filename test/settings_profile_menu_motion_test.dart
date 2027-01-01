// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,desktop) in [
    ('Full',false,false,false),('Full',false,true,true),
    ('Full',true,false,false),('Off',false,false,false),
    ('Minimal',false,false,true),('Adaptive',false,false,false),
    ('Adaptive',false,true,true),
  ])testWidgets('Saved looks options hand off without overlapping ($mode,$reduced,$power,$desktop)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=power?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    Map profiles={'Warm proof':{'Brightness':13},'Night proof':{'Brightness':-10}};
    Map notes={'Warm proof':'Gallery tones'};
    String opening='look:Warm proof';
    int writes=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off'],'defaultColor':0,
          'Dither':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'hardware':'skipper','presets':jsonEncode(profiles),'profileNotes':jsonEncode(notes),
          'defaultProfile':opening,'appearance':desktop?'Light':'Dark','animationMode':mode,
          if(power)'renderBudget':'Power saving',if(power)'constrained':true,
          if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'profileManager':
          writes++;final m=call.arguments as Map;
          profiles=jsonDecode(m['profiles']);notes=jsonDecode(m['notes']);
          if(m['default']!=null)opening=m['default'];
          return true;
        case 'projects':case 'list':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.first);await tester.pumpAndSettle();await tester.tap(f.first);await tester.pumpAndSettle();
    }
    await tap(find.byTooltip(desktop?'Settings (Ctrl+Comma)':'Settings').first);
    final category=find.byKey(const ValueKey('settings-category-looks'));
    if(category.evaluate().isEmpty)await tester.scrollUntilVisible(category,180,scrollable:find.byType(Scrollable).first);
    await tap(category);
    if(desktop){
      expect(find.byKey(const ValueKey('windows-look-default-Warm proof')),findsOneWidget);
      expect(find.byKey(const ValueKey('windows-look-default-Night proof')),findsNothing);
    }
    final dialog=find.byType(AlertDialog,skipOffstage:false);
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_PROFILE_CAPTURE'];
      if(dir==null||mode!='Full'||reduced)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${desktop?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<ModalRoute<dynamic>> menu(String name,String action)async{
      final tile=find.ancestor(of:find.text(name),matching:find.byType(ListTile)).first;
      await tap(find.descendant(of:tile,matching:find.byTooltip('Profile options')));
      final item=find.text(action).last;
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      return ModalRoute.of(tester.element(item))!;
    }
    final popup=await menu('Warm proof','Rename');await capture('menu');
    bool popupClosed=false;popup.completed.then((_)=>popupClosed=true);
    await tester.tap(find.text('Rename').last);await tester.pump();
    bool overlap=false;
    for(int i=0;i<45;i++){
      if(!popupClosed&&dialog.evaluate().isNotEmpty)overlap=true;
      if(i==3)await capture('menu-exit');
      if(popupClosed&&dialog.evaluate().isNotEmpty)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pump(const Duration(milliseconds:350));expect(dialog,findsOneWidget);
    final nameRoute=ModalRoute.of(tester.element(dialog))!;
    bool nameClosed=false;nameRoute.completed.then((_)=>nameClosed=true);
    await tester.enterText(find.descendant(of:dialog,matching:find.byType(TextFormField)),'Museum proof');
    await tester.tap(find.descendant(of:dialog,matching:find.text('Save')));await tester.pump();
    bool writeOverlap=false;
    for(int i=0;i<40;i++){
      if(!nameClosed&&writes>0)writeOverlap=true;
      if(i==3)await capture('dialog-exit');
      if(nameClosed&&writes>0)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    print('PROFILE $mode reduced=$reduced desktop=$desktop menuOverlap=$overlap writeOverlap=$writeOverlap');
    expect(overlap,isFalse);expect(writeOverlap,isFalse);
    expect(popup.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
    expect(nameRoute.transitionDuration,animate?greaterThan(Duration.zero):Duration.zero);
    expect(writes,1);expect(profiles,{'Night proof':{'Brightness':-10},'Museum proof':{'Brightness':13}});
    expect(notes,{'Museum proof':'Gallery tones'});expect(opening,'look:Museum proof');
    await menu('Museum proof','Description');await tester.tap(find.text('Description').last);await tester.pump();await tester.pumpAndSettle();
    expect(dialog,findsOneWidget);await tester.tap(find.descendant(of:dialog,matching:find.text('Cancel')));await tester.pumpAndSettle();
    expect(writes,1);
    final immediate=await menu('Museum proof','Move to top');
    bool immediateClosed=false;immediate.completed.then((_)=>immediateClosed=true);
    await tester.tap(find.text('Move to top').last);await tester.pump();
    bool immediateOverlap=false;
    for(int i=0;i<40;i++){
      if(!immediateClosed&&writes>1)immediateOverlap=true;
      if(immediateClosed&&writes>1)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();expect(immediateOverlap,isFalse);
    expect(writes,2);expect(profiles.keys.first,'Museum proof');
    if(animate){
      await menu('Museum proof','Duplicate');await tester.tap(find.text('Duplicate').last);await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
      expect(dialog,findsNothing);expect(writes,2);
    }
    await menu('Museum proof','Duplicate');await tester.tap(find.text('Duplicate').last);await tester.pumpAndSettle();
    expect(dialog,findsOneWidget);
    await tester.enterText(find.descendant(of:dialog,matching:find.byType(TextFormField)),'Museum copy');
    await tap(find.descendant(of:dialog,matching:find.text('Save')));
    expect(writes,3);expect(profiles['Museum copy'],profiles['Museum proof']);expect(notes['Museum copy'],'Gallery tones');
    await menu('Museum copy','Default profile');await tap(find.text('Default profile').last);
    expect(writes,4);expect(opening,'look:Museum copy');
    if(desktop){
      expect(find.byKey(const ValueKey('windows-look-default-Museum copy')),findsOneWidget);
      expect(find.byKey(const ValueKey('windows-look-default-Museum proof')),findsNothing);
    }
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  for(final mode in ['Full','Off'])testWidgets('Updating from the editor waits for confirmation exit ($mode)',(tester)async{
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    Map profiles={'Warm proof':{'Brightness':13}};
    int writes=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':jsonEncode(profiles),
        'profileNotes':'{}','appearance':'Dark','animationMode':mode};
      if(call.method=='profileManager'){
        writes++;profiles=jsonDecode((call.arguments as Map)['profiles']);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(const MaterialApp(home:app.Workspace(
      {'Brightness':22,'fill':1,'zoom':2,'@mask':5},null,initialCategory:'looks')));
    await tester.pumpAndSettle();
    final dialog=find.byType(AlertDialog,skipOffstage:false);
    Future<ModalRoute<dynamic>> openUpdate()async{
      await tester.tap(find.byTooltip('Profile options'));await tester.pumpAndSettle();
      final item=find.text('Update from current edit').last;
      final menu=ModalRoute.of(tester.element(item))!;
      bool closed=false;menu.completed.then((_)=>closed=true);
      await tester.tap(item);await tester.pump();
      for(int i=0;i<45;i++){
        if(!closed)expect(dialog,findsNothing);
        if(closed&&dialog.evaluate().isNotEmpty)break;
        await tester.pump(const Duration(milliseconds:10));
      }
      await tester.pumpAndSettle();expect(dialog,findsOneWidget);
      return ModalRoute.of(tester.element(dialog))!;
    }
    await openUpdate();
    await tester.tap(find.descendant(of:dialog,matching:find.text('Cancel')));await tester.pumpAndSettle();
    expect(writes,0);expect(profiles['Warm proof'],{'Brightness':13});
    final confirmation=await openUpdate();
    bool closed=false;confirmation.completed.then((_)=>closed=true);
    await tester.tap(find.descendant(of:dialog,matching:find.text('Update from current edit')));
    await tester.pump();
    for(int i=0;i<40;i++){
      if(!closed)expect(writes,0);
      if(closed&&writes>0)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    expect(writes,1);expect(profiles['Warm proof'],{'Brightness':22});
    expect(confirmation.transitionDuration,mode=='Full'?greaterThan(Duration.zero):Duration.zero);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
  });

  for(final language in ['en','ar'])
  testWidgets('Windows saved-look replacement identifies the destination and preserves the other recipes ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.view.physicalSize=const Size(1100,760);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const name='Gallery portrait — warm afternoon reference saved look';
    Map profiles={name:{'Brightness':13},'Night proof':{'Brightness':-10}};
    final writes=<Map>[];
    bool exited=false,overlap=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':jsonEncode(profiles),
        'profileNotes':jsonEncode({name:'Gallery tones'}),'defaultProfile':'look:$name',
        'appearance':'Light','animationMode':'Full','languageCode':language};
      if(call.method=='profileManager'){
        overlap=overlap||!exited;writes.add(Map.of(call.arguments as Map));
        profiles=jsonDecode(writes.last['profiles']);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace({'Brightness':22,'Color':1,'fill':1,'zoom':2,'@mask':5},null,initialCategory:'looks')));
    await tester.pumpAndSettle();
    final status=find.byKey(const ValueKey('windows-look-default-$name'));
    final note=find.byKey(const ValueKey('windows-look-detail-$name'));
    expect(tester.widget<Text>(status).data,app.tr('Default profile'));
    expect(tester.widget<Text>(note).data,'Gallery tones');
    expect(find.byKey(const ValueKey('windows-look-default-Night proof')),findsNothing);
    void detailsAligned(){
      final badge=tester.getRect(status),description=tester.getRect(note);
      expect(badge.left,description.left);expect(badge.right,description.right);
      expect(description.top-badge.bottom,greaterThanOrEqualTo(4));
    }
    detailsAligned();
    tester.platformDispatcher.textScaleFactorTestValue=2;await tester.pumpAndSettle();
    detailsAligned();await tester.ensureVisible(note);await tester.pumpAndSettle();
    expect(note.hitTestable(),findsOneWidget);expect(writes,isEmpty);expect(tester.takeException(),isNull);
    tester.platformDispatcher.textScaleFactorTestValue=1;await tester.pumpAndSettle();
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final detail=find.byKey(const ValueKey('windows-update-look-name'));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    final replace=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Replace')));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> open()async{
      final tile=find.ancestor(of:find.text(name),matching:find.byType(ListTile)).first;
      await tap(find.descendant(of:tile,matching:find.byTooltip(app.tr('Profile options'))));
      await tap(find.text(app.tr('Update from current edit')).last);
      expect(dialog,findsOneWidget);
      expect(tester.widget<Text>(detail).data,name);
      expect(find.descendant(of:dialog,matching:find.text(app.tr('Current edit'))),findsOneWidget);
      expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
      exited=false;
      ModalRoute.of(tester.element(dialog))!.completed.then((_)=>exited=true);
      expect(writes,isEmpty);
    }
    await open();await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
    expect(dialog,findsNothing);expect(writes,isEmpty);
    await open();
    tester.view.physicalSize=const Size(500,320);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    expect(tester.widget<Text>(detail).data,name);
    await tester.ensureVisible(replace);await tester.pumpAndSettle();expect(replace.hitTestable(),findsOneWidget);
    await tap(cancel);expect(writes,isEmpty);expect(dialog,findsNothing);
    tester.view.physicalSize=const Size(1100,760);tester.platformDispatcher.textScaleFactorTestValue=1;
    await tester.pumpAndSettle();await open();await tap(replace);
    expect(exited,isTrue);expect(overlap,isFalse);expect(writes,hasLength(1));
    expect(profiles,{name:{'Brightness':22,'Color':1},'Night proof':{'Brightness':-10}});
    expect(jsonDecode(writes.single['notes']),{name:'Gallery tones'});expect(writes.single.containsKey('default'),isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });

}
