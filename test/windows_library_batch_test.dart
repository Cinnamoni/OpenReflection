// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  testWidgets('Windows Library range, batch album drop, invert and search focus',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,const Size(1280,800));
    final moved=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='libraryAlbum')moved.add(call.arguments['name'] as String);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
          for(var i=0;i<24;i++){'kind':'sent','id':'s$i','date':1700000000000+i,
            if(i==0)'album':'Prints','hash':'sent-$i','size':100},
        ]});
        case 'thumb':return f.png;
        case 'libraryBrowse':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-home-library')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();

    Future<void> key(LogicalKeyboardKey key,[LogicalKeyboardKey? modifier])async{
      if(modifier!=null)await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyEvent(key);
      if(modifier!=null)await tester.sendKeyUpEvent(modifier);
      await tester.pumpAndSettle();
    }
    const ctrl=LogicalKeyboardKey.controlLeft,shift=LogicalKeyboardKey.shiftLeft;
    final card=find.byKey(const ValueKey('record-sent/s23'));
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    final accessibleRect=tester.getRect(card);
    // Ctrl+A isolates layout from intentional keyboard scrolling: at
    // 200% the first tile is taller than the viewport.
    await key(LogicalKeyboardKey.keyA,ctrl);
    expect(tester.getRect(card),accessibleRect,reason:'Keep the grid stable at 200% text');
    await key(LogicalKeyboardKey.escape);
    expect(tester.getRect(card),accessibleRect);
    expect(tester.takeException(),isNull);
    tester.platformDispatcher.textScaleFactorTestValue=1;
    await tester.pumpAndSettle();
    final initial=tester.getRect(card);
    await key(LogicalKeyboardKey.home);
    expect(tester.getRect(card),initial,reason:'Selection should not shift the first artwork');
    await key(LogicalKeyboardKey.arrowRight,shift);
    expect(find.text('2 selected'),findsOneWidget);
    expect(find.byKey(const ValueKey('windows-bulk-Export ZIP')),findsOneWidget);
    final selectedRect=tester.getRect(card);
    await key(LogicalKeyboardKey.enter);
    expect(tester.getRect(card),selectedRect,reason:'Group action menu must not shift the underlying grid');
    await key(LogicalKeyboardKey.escape);
    expect(tester.getRect(card),selectedRect);
    await key(LogicalKeyboardKey.arrowLeft,shift);
    expect(find.text('1 selected'),findsOneWidget);
    await key(LogicalKeyboardKey.arrowRight,shift);
    final source=find.byKey(const ValueKey('record-sent/s23'));
    final dest=find.byKey(const ValueKey('windows-library-album:Prints'));
    final drag=await tester.startGesture(tester.getCenter(source),kind:PointerDeviceKind.mouse);
    await drag.moveBy(const Offset(-30,0));await tester.pump();
    await drag.moveTo(tester.getCenter(dest));await tester.pump();
    await drag.up();await tester.pumpAndSettle();
    expect(moved,unorderedEquals(['s23','s22']));
    await key(LogicalKeyboardKey.keyA,ctrl);
    expect(find.text('24 selected'),findsOneWidget);
    await key(LogicalKeyboardKey.keyI,ctrl);
    expect(find.textContaining(' selected'),findsNothing);
    await key(LogicalKeyboardKey.keyF,ctrl);
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,isTrue);
    await key(LogicalKeyboardKey.keyA,ctrl);
    expect(find.textContaining(' selected'),findsNothing);
    await key(LogicalKeyboardKey.escape);
    await key(LogicalKeyboardKey.end);
    expect(find.byKey(const ValueKey('record-sent/s0')).hitTestable(),findsOneWidget);
    await key(LogicalKeyboardKey.escape);
    expect(find.textContaining(' selected'),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
