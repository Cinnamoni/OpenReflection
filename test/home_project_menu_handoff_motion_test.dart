// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (mode,reduced,power,desktop) in [
    ('Full',false,false,false),('Full',false,true,true),
    ('Full',true,false,false),('Off',false,false,false),
    ('Minimal',false,false,true),('Adaptive',false,false,false),
  ])testWidgets('Home project options use sequential dialog motion ($mode,$reduced,$power,$desktop)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,desktop?const Size(980,680):const Size(390,844),scale:power?2:1);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    f.mock(animationMode:mode,renderBudget:power?'Power saving':null,mode:power?'Light':'Dark',removeProjectSucceeds:true);
    app.main();await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('home-open-project-a'));
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final menu=find.descendant(of:gallery,matching:find.byType(PopupMenuButton<String>)).first;
    await tester.ensureVisible(menu);await tester.pumpAndSettle();
    final rect=tester.getRect(tile),dialog=find.byType(AlertDialog,skipOffstage:false);
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive');
    int writes()=>f.calls.where((c)=>c.method=='projectTags').length;
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_HOME_PROJECT_MENU_CAPTURE'];
      if(dir==null||mode!='Full'||reduced)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${desktop?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<ModalRoute<dynamic>> openMenu(String label,{String expected='Sunflower study'})async{
      await tester.ensureVisible(menu);await tester.pumpAndSettle();
      expect(menu.hitTestable(),findsOneWidget);await tester.tap(menu);await tester.pumpAndSettle();
      final heading=find.byKey(const ValueKey('project-menu-heading'));
      expect(find.descendant(of:heading,matching:find.text(expected)),findsOneWidget);
      expect(tester.widget<PopupMenuItem<String>>(find.ancestor(of:heading,matching:find.byType(PopupMenuItem<String>))).enabled,isFalse);
      final choice=find.text(label);await tester.ensureVisible(choice);await tester.pumpAndSettle();
      return ModalRoute.of(tester.element(choice))!;
    }
    Future<(ModalRoute<dynamic>,bool)> openDialog(String action,{String expected='Sunflower study',bool record=false})async{
      final popup=await openMenu(action,expected:expected);
      bool closed=false;popup.completed.then((_)=>closed=true);
      if(record)await capture('menu');
      await tester.tap(find.text(action));await tester.pump();
      bool overlap=false;
      for(int i=0;i<45;i++){
        if(!closed&&dialog.evaluate().isNotEmpty)overlap=true;
        if(i==3&&record)await capture('menu-exit');
        if(closed&&dialog.evaluate().isNotEmpty)break;
        await tester.pump(const Duration(milliseconds:10));
      }
      await tester.pumpAndSettle();expect(closed,isTrue);expect(dialog,findsOneWidget);
      if(record)await capture('dialog');
      return (popup,overlap);
    }
    final rename=await openDialog('Rename',record:true);
    final route=ModalRoute.of(tester.element(dialog))!;
    await tester.enterText(find.byType(TextFormField),'New sunflower');
    bool dialogClosed=false;route.completed.then((_)=>dialogClosed=true);
    await tester.tap(find.text('Save'));await tester.pump();
    bool writeOverlap=false;
    for(int i=0;i<35;i++){
      if(!dialogClosed&&writes()>0)writeOverlap=true;
      if(i==3)await capture('dialog-exit');
      if(dialogClosed&&writes()>0)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    print('HOME PROJECT $mode reduced=$reduced desktop=$desktop popup=${rename.$1.transitionDuration} menuOverlap=${rename.$2} writeOverlap=$writeOverlap');
    expect(rename.$2,isFalse,reason:'Rename must wait for the exiting project menu');
    expect(writeOverlap,isFalse,reason:'Updating labels must wait for the name dialog to exit');
    expect(rename.$1.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
    expect(route.transitionDuration,animate?greaterThan(Duration.zero):Duration.zero);
    expect(dialogClosed,isTrue);expect(writes(),1);
    expect(tester.widget<Semantics>(tile).properties.label,'New sunflower');
    final tags=jsonDecode(f.calls.where((c)=>c.method=='projectTags').last.arguments as String);
    expect(tags['a']['name'],'New sunflower');expect(tags['b']['name'],'Pastel kimono');
    expect(tester.getRect(tile),rect);
    for(final action in ['Set album','Delete']){
      final result=await openDialog(action,expected:'New sunflower');
      expect(result.$2,isFalse);expect(result.$1.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
      final dialogRoute=ModalRoute.of(tester.element(dialog))!;
      expect(dialogRoute.transitionDuration,animate?greaterThan(Duration.zero):Duration.zero);
      await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();expect(dialog,findsNothing);
      expect(writes(),1);expect(tester.getRect(tile),rect);
    }
    if(animate){
      await openMenu('Rename',expected:'New sunflower');await tester.tap(find.text('Rename'));await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
      expect(dialog,findsNothing,reason:'A delayed dialog must not open after leaving the app');
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
    }
    expect(f.calls.where((c)=>c.method=='removeProject'||c.method=='copyProject'),isEmpty);
    expect(writes(),1);
    // An explicitly confirmed removal still happens once, but not while
    // its confirmation is being drawn over the unchanged Home shelf.
    final removal=await openDialog('Delete',expected:'New sunflower');
    expect(removal.$2,isFalse);
    final confirmation=ModalRoute.of(tester.element(dialog))!;
    bool confirmationClosed=false;confirmation.completed.then((_)=>confirmationClosed=true);
    await tester.tap(find.descendant(of:dialog,matching:find.text('Delete')));await tester.pump();
    bool removalOverlap=false;
    for(int i=0;i<35;i++){
      final removing=f.calls.any((c)=>c.method=='removeProject');
      if(!confirmationClosed&&removing)removalOverlap=true;
      if(confirmationClosed&&removing)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    expect(removalOverlap,isFalse);expect(confirmationClosed,isTrue);
    expect(f.calls.where((c)=>c.method=='removeProject').map((c)=>c.arguments),['a']);
    expect(tile,findsNothing);expect(find.byKey(const ValueKey('home-open-project-b')),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
