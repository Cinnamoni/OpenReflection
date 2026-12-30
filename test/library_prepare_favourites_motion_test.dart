// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (mode,reduced,power,desktop) in <(String?,bool,bool,bool)>[
    ('Full',false,false,false),('Full',false,true,true),
    ('Full',true,false,false),('Off',false,false,false),('Minimal',false,false,true),
    ('Adaptive',false,false,false),(null,false,true,false),
  ])testWidgets('Prepare favourites waits for its profile picker to close ($mode,$reduced,$power,$desktop)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,desktop?const Size(980,680):const Size(390,844),scale:reduced?2:1);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final reads=<String>[],pins=<Map<dynamic,dynamic>>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Cel Shade'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':reduced?'Light':'Dark',
           if(mode!=null)'animationMode':mode,if(power)'renderBudget':'Power saving',if(power)'constrained':true};
        case 'projects':return [['a',1700000000000,f.png,100,1],['b',1699990000000,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{},'photos':[],'trash':[]});
        case 'list':return [];
        case 'libraryBrowse':return true;
        case 'libraryEdit':reads.add(call.arguments as String);return jsonEncode({
          ...app.editorDefaults(1),'fill':1,'zoom':call.arguments=='a'?1.25:1.5});
        case 'libraryPin':pins.add(Map.of(call.arguments as Map));return true;
        case 'thumb':return f.png;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder item)async{
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      expect(item.hitTestable(),findsOneWidget);await tester.tap(item);await tester.pumpAndSettle();
    }
    await tap(find.byTooltip(desktop?'Manage library (Ctrl+L)':'Manage library'));
    final a=find.byKey(const ValueKey('record-project/a')),
      b=find.byKey(const ValueKey('record-project/b'));
    final rectA=tester.getRect(a),rectB=tester.getRect(b);
    await tester.longPress(a);await tester.pumpAndSettle();await tap(b);
    expect(find.text('2 selected'),findsOneWidget);
    Future<ModalRoute<dynamic>> openPicker()async{
      await tap(find.text('Actions'));
      await tap(find.text('Prepare favourites').last);
      final bottom=(desktop?find.byKey(const ValueKey('windows-tool-dialog')):find.byType(BottomSheet));
      expect(bottom,findsOneWidget);
      expect(find.text('Keep each project’s framing and save new images to Favourites.'),findsOneWidget);
      return ModalRoute.of(tester.element(bottom))!;
    }
    final normal=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power||mode==null&&!power);
    await openPicker();
    final surface=(desktop?find.byKey(const ValueKey('windows-tool-dialog')):find.byType(BottomSheet));
    final routeForTiming=ModalRoute.of(tester.element(surface))!;
    final controller=desktop?null:tester.widget<BottomSheet>(surface).animationController!;
    final duration=desktop?routeForTiming.transitionDuration:controller!.duration;
    final reverse=desktop?routeForTiming.reverseTransitionDuration:controller!.reverseDuration;
    print('PREPARE FAVOURITES $mode $reduced $power $desktop ${duration}/${reverse}');
    expect(duration,normal?Duration(milliseconds:desktop?150:180):Duration.zero);
    expect(reverse,normal?Duration(milliseconds:desktop?150:140):Duration.zero);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(reads,isEmpty);expect(pins,isEmpty);expect(find.text('2 selected'),findsOneWidget);
    expect(tester.getRect(a),rectA);expect(tester.getRect(b),rectB);
    final route=await openPicker();
    bool exited=false;route.completed.then((_)=>exited=true);
    final profile=find.text(app.optionName('Profile','Cel Shade',false)).last;
    await tester.ensureVisible(profile);await tester.pumpAndSettle();
    expect(profile.hitTestable(),findsOneWidget);
    await tester.tap(profile);await tester.pump();
    bool overlap=false;
    for(int i=0;i<40;i++){
      if(!exited&&(reads.isNotEmpty||pins.isNotEmpty||find.text('2 selected').evaluate().isEmpty))overlap=true;
      if(exited&&pins.length==2)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    expect(overlap,isFalse,reason:'Keep the selection stable until the profile picker exits');
    expect(reads,['a','b']);expect(pins.map((m)=>m['id']),['a','b']);
    expect(pins.map((m)=>m['edit']['zoom']),[1.25,1.5]);
    expect(pins.map((m)=>m['edit']['fill']),[1,1]);
    expect(pins.map((m)=>m['edit']['Profile']),[1,1]);
    expect(find.text('2 selected'),findsNothing);
    expect(tester.getRect(a),rectA);expect(tester.getRect(b),rectB);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
