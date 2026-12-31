// SPDX-License-Identifier: GPL-3.0-only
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
  for(final (mode,reduced,power,large,desktop) in [
    ('Full',false,false,false,false),('Full',false,true,true,false),
    ('Full',true,false,false,false),('Off',false,false,false,false),
    ('Minimal',false,false,false,false),('Adaptive',false,false,false,false),
    (null,false,true,false,false),('Full',false,false,false,true),
  ])testWidgets('Home language handoff keeps the outgoing picker direction ($mode,$reduced,$power,$large,$desktop)',(tester)async{
    if(desktop){debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);}
    f.size(tester,desktop?const Size(980,660):large?const Size(360,780):const Size(390,844),scale:large?2:1);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    f.mock(code:'en',mode:large?'Light':'Dark',animationMode:mode,renderBudget:power?'Power saving':null);
    app.main();await tester.pumpAndSettle();
    final globe=find.byKey(const ValueKey('home-language'));
    final sheet=desktop?find.byKey(const ValueKey('windows-tool-dialog'),skipOffstage:false):find.byType(BottomSheet,skipOffstage:false);
    Iterable<String> writes()=>f.calls.where((c)=>c.method=='setLanguage').map((c)=>c.arguments as String);
    TextDirection direction()=>Directionality.of(tester.element(globe.first));
    final choose=find.byKey(const ValueKey('home-choose-photo'));
    final recent=find.byKey(const ValueKey('home-recent'));
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_LANGUAGE_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||desktop)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<void> openPicker()async{await tester.tap(globe);await tester.pumpAndSettle();expect(sheet,findsOneWidget);}
    Future<void> select(String next,String name)async{
      final previous=app.currentLanguage.code,before=writes().length,oldDirection=direction();
      await openPicker();
      final tile=find.widgetWithText(ListTile,name);
      final scroll=find.descendant(of:sheet,matching:find.byType(Scrollable)).first;
      if(tile.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(tile,140,scrollable:scroll);
      await tester.ensureVisible(tile);await tester.pumpAndSettle();
      expect(tile.hitTestable(),findsOneWidget);expect(direction(),oldDirection);
      if(next=='ar')await capture('before');
      await tester.tap(tile);await tester.pump();
      bool overlap=false;
      for(int i=0;i<24;i++){
        if(sheet.evaluate().isNotEmpty){
          overlap|=app.currentLanguage.code!=previous||writes().length!=before||direction()!=oldDirection;
          if(i==3&&next=='ar')await capture('exit');
          await tester.pump(const Duration(milliseconds:10));
          continue;
        }
        if(app.currentLanguage.code==next)break;
        await tester.pump();
      }
      print('LANGUAGE HANDOFF $mode reduced=$reduced $previous -> $next overlap=$overlap');
      expect(overlap,isFalse,reason:'Keep the original language, layout direction and row ordering until the picker has fully exited');
      expect(sheet,findsNothing);await tester.pumpAndSettle();
      expect(app.currentLanguage.code,next);
      expect(writes().length,before+1);expect(writes().last,next);
      expect(direction(),next=='ar'?TextDirection.rtl:TextDirection.ltr);
      expect(find.descendant(of:choose,matching:find.text(app.tr('Choose photo'))),findsOneWidget);
      // At 200% the Home title now grows instead of being ellipsised.
      // Verify the selected shelf even when it begins below the fold.
      final dashboard=find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first;
      final position=tester.state<ScrollableState>(dashboard).position;
      final offset=position.pixels;
      if(recent.evaluate().isEmpty){
        await tester.scrollUntilVisible(recent,140,scrollable:dashboard);
        await tester.pumpAndSettle();
      }
      expect(tester.widget<Semantics>(recent).properties.selected,isTrue);
      if(position.pixels!=offset){
        position.jumpTo(offset);await tester.pumpAndSettle();
      }
      if(next=='ar')await capture('settled');
    }
    await select('ar','العربية');
    await select('en','English (UK)');
    // Same choice and dismissal must not change the persisted language.
    await openPicker();await tester.tap(find.widgetWithText(ListTile,'English (UK)'));await tester.pumpAndSettle();
    expect(writes(),['ar','en']);
    await openPicker();await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(sheet,findsNothing);expect(writes(),['ar','en']);
    // Combined integration of UK/US language selection and the enlarged
    // Android Home layout: switch direction, choose US, restart and retain it.
    if(large&&!desktop){
      await select('en-US','English (US)');
      expect(writes(),['ar','en','en-US']);
      await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
      app.main();await tester.pumpAndSettle();
      expect(app.currentLanguage.code,'en-US');
      expect(direction(),TextDirection.ltr);
      expect(app.tr('Colours'),'Colors');
      expect(writes(),['ar','en','en-US']);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    if(desktop)debugDefaultTargetPlatformOverride=null;
  });
}
