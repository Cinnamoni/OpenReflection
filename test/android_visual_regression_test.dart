// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';
import 'support/help_fixture.dart';

const phone=Size(360,780);
// SHA-256 of the full 360 × 780 RGBA buffer, independent of PNG compression.
// On a mismatch CI includes the digest and a small PNG for diagnosis.
const baseline=<String,String>{
  'home':'8caf587994336020fa79499d522327940bb5f18e18f06df099539af132e5ca3a',
  'library':'c193432f7448eff40d2559d159325e4b98d8c1ffb18b202b101b7b5fa2e6682d',
  'quick':'19bf811c0ed9d8aca7699d049ec875d34813cf7d2ef2c807d30fbf9e3c62ca44',
  'pro':'a114e85f71b1feb4e894a32340208b83db779426342e474680d1098f38983225',
  'auto':'e60d8ad7c65616f852d2b6e2aaa6b2dc20431266c11636932a9438a89ec6fe57',
  'settings':'fc57b3e0d98b0273ecfee1b5d3d9bd65c96a87247799d096959a51929b1008d3',
  'help':'c3d150129b6e592f230d4de5abf91c8a2004eb94e15624c4cad395a9f0e17ece',
  'review':'b11225b21c2d60e2a51dae8941a77702bd20def24c27bc9f8fab9d7fef8b0d31',
  'transfer':'4828ce4c46dd20e4f84efe3b65f0f9bf28e21704854fcc609837f9c14da20e5f',
};

Future<void> capture(WidgetTester tester,String screen)async{
  await tester.pump();
  expect(tester.takeException(),isNull);
  final layer=tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  final digest=await tester.runAsync(()async{
    final shot=await layer.toImage(Offset.zero & phone);
    try{
      expect(shot.width,360);
      expect(shot.height,780);
      final rgba=(await shot.toByteData(format:ui.ImageByteFormat.rawRgba))!;
      final value=sha256.convert(rgba.buffer.asUint8List()).toString();
      if(baseline[screen]!=value){
        final small=await layer.toImage(Offset.zero & phone,pixelRatio:.25);
        try{
          final png=(await small.toByteData(format:ui.ImageByteFormat.png))!;
          print('ANDROIDSHOT $screen $value ${base64Encode(png.buffer.asUint8List())}');
        }finally{small.dispose();}
      }
      return value;
    }finally{shot.dispose();}
  });
  expect(digest,isNotNull);
  expect(digest,baseline[screen],reason:screen);
}

void main(){
  final home=HomeRefinementFixture();
  final help=HelpFixture();
  Future<void> tap(WidgetTester tester,Finder target)async{
    await tester.ensureVisible(target.last);
    await tester.pumpAndSettle();
    await tester.tap(target.last);
    await tester.pumpAndSettle();
  }
  testWidgets('Phone Home and Library', (tester)async{
    home.size(tester,phone);
    home.mock(savedCount:12,animationMode:'Off');
    app.main();
    await tester.pumpAndSettle();
    await capture(tester,'home');
    await tap(tester,find.byKey(const ValueKey('home-favourites')));
    await tap(tester,find.text('View all'));
    expect(find.byKey(const ValueKey('saved-library-grid')),findsOneWidget);
    await capture(tester,'library');
  });

  for(final pro in [false,true]){
    testWidgets('Phone editor pro=$pro',(tester)async{
      home.size(tester,phone);
      home.mock(proEdit:pro,animationMode:'Off');
      app.main();
      await tester.pumpAndSettle();
      await tap(tester,find.byKey(const ValueKey('home-continue-project')));
      await tester.pump(const Duration(milliseconds:350));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('editor-artwork-scale')),findsOneWidget);
      await capture(tester,pro?'pro':'quick');
      if(pro){
        await tap(tester,find.byTooltip('Tools'));
        final prefs=find.widgetWithText(ListTile,'Auto preferences');
        if(prefs.hitTestable().evaluate().isEmpty){
          await tester.scrollUntilVisible(prefs,150,scrollable:find.byType(Scrollable).last);
        }
        await tap(tester,prefs);
        expect(find.text('Save preferences'),findsOneWidget);
        await capture(tester,'auto');
      }
    });
  }

  testWidgets('Phone Settings and Help',(tester)async{
    help.viewport(tester,phone);
    await help.openSettings(tester);
    await capture(tester,'settings');
    await help.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    expect(find.text('Getting started'),findsOneWidget);
    await capture(tester,'help');
  });

  testWidgets('Phone Review and transfer',(tester)async{
    home.size(tester,phone);
    home.messenger.setMockMethodCallHandler(app.bridge,(call)async=>
      {'busy':true,'accepted':false,'text':'Sending photo','log':'','percent':42});
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:app.Review(home.png,'Review photo',hardware:'skipper',conserveMotion:true)));
    await tester.pumpAndSettle();
    await capture(tester,'review');
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:300));
    expect(find.byKey(const ValueKey('transfer-stop')),findsOneWidget);
    await capture(tester,'transfer');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
