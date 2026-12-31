// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'motion_frames.dart';
import 'transfer_motion_test.dart' show state;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final appearance in ['Dark','Light'])
  for(final reduced in [false,true]){
    testWidgets('Snug transfer dock keeps the same lighting transition across send and acceptance ($appearance, reduced=$reduced)',(tester)async{
      app.appearance.value=appearance;
      addTearDown(()=>app.appearance.value='Dark');
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final replies=<Completer<Map<String,Object>>>[];
      final send=Completer<Map<String,Object>>();
      int sends=0,favourites=0,profiles=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='send'){sends++;return send.future;}
        if(call.method=='progress'){
          final reply=Completer<Map<String,Object>>();replies.add(reply);return reply.future;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(appearance=='Light'?Brightness.light:Brightness.dark),
        builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:reduced),child:child!),
        home:app.Review(onePixelPng(),'Review photo',hardware:'skipper',extra:false,
          completionSummary:'Skipper Balanced · Skipper Legacy · Regional Diffusion',
          onFavorite:()async{favourites++;},onSaveProfile:(_)async{profiles++;return true;})));
      await tester.pumpAndSettle();
      final art=find.byKey(const ValueKey('transfer-artwork'));
      final dock=find.byKey(const ValueKey('gallery-transfer-dock'));
      final primary=find.byKey(const ValueKey('transfer-primary'));
      final stop=find.byKey(const ValueKey('transfer-stop'));
      Color border(){
        final box=tester.widget<DecoratedBox>(find.descendant(of:dock,matching:find.byType(DecoratedBox)).first);
        return ((box.decoration as BoxDecoration).border as Border).top.color;
      }
      final artwork=tester.getRect(art),ready=tester.getRect(dock),action=tester.getRect(primary),idle=border();
      final stateAtReady=tester.state(dock);
      await tester.tap(primary);await tester.pump();
      expect(sends,1);expect(find.text('Preparing…'),findsWidgets);
      expect(tester.getRect(art),artwork);expect(tester.getRect(stop),action);
      expect(tester.getRect(dock).height,greaterThan(ready.height),reason:'Preparing needs more space than the ready label');
      final first=border();
      if(reduced)expect(first,isNot(idle));
      else expect(first,idle,reason:'The ready dock must not jump straight to its active border');
      expect(tester.state(dock),same(stateAtReady),reason:'Changing dock height should not recreate the surface');
      send.complete(state('Sending photo',35));await tester.pump();
      expect(find.text('Sending photo'),findsOneWidget);
      await pumpMotion(tester,55);
      final mid=border();
      await pumpMotion(tester,220);
      final active=border();
      final progress=tester.getRect(find.byType(app.OperationProgressBar));
      final stopRect=tester.getRect(stop);
      expect(stopRect.top-progress.bottom,inInclusiveRange(0.0,12.0),
        reason:'Progress and Stop transfer must not be separated by unused dock space');
      expect(tester.getRect(art),artwork);
      expect(stopRect,action);
      expect(active,isNot(idle));
      if(reduced)expect(mid,active);
      else{expect(mid,isNot(idle));expect(mid,isNot(active));}
      await pumpMotion(tester,650);expect(replies,hasLength(1));
      replies.last.complete(state('Your frame is refreshing.',100,busy:false,accepted:true));
      await tester.pump();
      if(find.text('Photo sent').evaluate().isEmpty)await tester.pump();
      expect(find.text('Photo sent'),findsOneWidget);
      expect(find.text('Done').hitTestable(),findsOneWidget);
      expect(find.text('Add to Favourites').hitTestable(),findsOneWidget);
      expect(find.text('Save as Profile').hitTestable(),findsOneWidget);
      expect(tester.getRect(art),artwork);expect(tester.getRect(primary),action);
      expect(tester.state(dock),same(stateAtReady));
      if(reduced)expect(border(),idle);
      else expect(border(),active,reason:'Acceptance must ease the same border back to idle');
      await pumpMotion(tester,55);
      final returning=border();
      if(reduced)expect(returning,idle);
      else{expect(returning,isNot(active));expect(returning,isNot(idle));}
      await tester.pumpAndSettle();expect(border(),idle);
      expect(tester.getRect(art),artwork);expect(tester.getRect(primary),action);
      await tester.tap(find.text('Add to Favourites'));await tester.pumpAndSettle();
      await tester.tap(find.text('Save as Profile'));await tester.pumpAndSettle();
      expect(favourites,1);expect(profiles,1);expect(sends,1);
      expect(find.text('Added to Favourites'),findsOneWidget);
      expect(find.text('Profile saved'),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
