// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  testWidgets('Windows saves instead of invoking frame transfer; cancel and completion stay truthful',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    final first=Completer<bool>();
    int saves=0,pins=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      if(call.method=='export'){
        expect(call.arguments,false);
        saves++;
        return saves==1?first.future:true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(home:app.Review(onePixelPng(),'Review photo',
      hardware:'skipper',extra:false,autoStart:true,completionSummary:'Skipper · Adaptive',
      onFavorite:()async{pins++;},onSaveProfile:(_)async=>true)));
    await tester.pumpAndSettle();
    expect(calls,isEmpty);
    final primary=find.byKey(const ValueKey('transfer-primary'));
    expect(find.text('Save to file'),findsOneWidget);
    await tester.tap(primary);await tester.pumpAndSettle();
    expect(saves,1);
    expect(tester.widget<FilledButton>(primary).onPressed,isNull);
    first.complete(false);await tester.pumpAndSettle();
    expect(find.text('Photo saved'),findsNothing);
    expect(find.text('Save to file'),findsOneWidget);
    await tester.tap(primary);await tester.pumpAndSettle();
    expect(saves,2);
    expect(find.text('Photo saved'),findsOneWidget);
    expect(find.text('Done'),findsOneWidget);
    expect(find.text('Your frame is refreshing.'),findsNothing);
    await tester.ensureVisible(find.text('Add to Favorites'));
    await tester.tap(find.text('Add to Favorites'));await tester.pumpAndSettle();
    expect(pins,1);
    expect(calls,['export','export']);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
