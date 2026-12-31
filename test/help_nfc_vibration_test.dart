// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final f=HelpFixture();
  const body='Settings › Frame & transfer › NFC tap vibration offers Off, Gentle vibration, Medium vibration and Strong vibration. Feedback confirms a successful NFC tap in Transfer or Windows NFC remote, not photo delivery. Follow the app’s status even when vibration is off.';
  const pacingBody='Fast Bluetooth transfer is optional. With it enabled, Adaptive pacing (experimental) tries fewer acknowledgements on stable links. Both start off by default. If sending stalls, disable adaptive pacing or Fast Bluetooth, keep the sender close and retry after the current attempt stops. Image quality is unchanged.';
  const labels=['Off','Gentle vibration','Medium vibration','Strong vibration'];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi','en-US'].indexed){
    testWidgets('Android NFC vibration Help teaches the current optional feedback ($code)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      f.viewport(tester,i.isEven?const Size(390,844):const Size(320,780),scale:i.isEven?1:2);
      final light=i.isOdd;
      app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
      app.appearance.value=light?'Light':'Dark';
      f.mockSettings(appearance:light?'Light':'Dark');
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(light?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=f.calls.length;
      expect(app.currentLanguage.strings.containsKey(body),isTrue);
      expect(app.currentLanguage.strings.containsKey(pacingBody),isTrue);
      if(code!='en'&&code!='en-US')expect(app.tr(body),isNot(body));
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('NFC tap vibration'));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-frameprefs')));
      for(var i=0;i<3;i++)await f.visibleTap(tester,find.byKey(const ValueKey('help-next-slide')));
      final pacing=find.byKey(const ValueKey('help-example-frameprefs-2'));
      final fast=find.descendant(of:pacing,matching:find.widgetWithText(SwitchListTile,app.tr('Fast Bluetooth transfer')));
      final adaptive=find.descendant(of:pacing,matching:find.widgetWithText(SwitchListTile,app.tr('Adaptive pacing (experimental)')));
      expect(fast,findsOneWidget);expect(adaptive,findsOneWidget);
      expect(tester.widget<SwitchListTile>(fast).value,isTrue);
      expect(tester.widget<SwitchListTile>(adaptive).value,isFalse);
      await tester.ensureVisible(adaptive);await tester.pumpAndSettle();
      expect(adaptive.hitTestable(),findsNothing);
      await f.visibleTap(tester,find.byKey(const ValueKey('help-next-slide')));
      final example=find.byKey(const ValueKey('help-example-frameprefs-3'));
      expect(example,findsOneWidget);
      if(code=='en')expect(find.text('Feedback confirms a successful NFC tap in Transfer or Windows NFC remote, not photo delivery.'),findsOneWidget);
      final choices=find.descendant(of:example,matching:find.byType(RadioListTile<String>));
      expect(choices,findsNWidgets(4));
      for(final label in labels){
        final row=find.descendant(of:example,matching:find.widgetWithText(RadioListTile<String>,app.tr(label)));
        expect(row,findsOneWidget);
        expect(tester.widget<RadioListTile<String>>(row).groupValue,'Medium vibration');
        await tester.ensureVisible(row);await tester.pumpAndSettle();
        final scroll=find.byKey(const PageStorageKey('help-slide-scroll-frameprefs-4'));
        expect(tester.getRect(scroll).contains(tester.getCenter(row)),isTrue);
        expect(row.hitTestable(),findsNothing);
      }
      final capture=Platform.environment['OPENREFLECTION_NFC_HELP_CAPTURE'];
      if(capture!=null&&['en','nb'].contains(code)){
        await tester.ensureVisible(example);await tester.pumpAndSettle();
        await tester.runAsync(()async{
          final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
          final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
          try{await File('$capture/$code.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
          finally{image.dispose();}
        });
      }
      await f.readDetails(tester,app.tr(body));
      expect(f.calls.length,calls,reason:'Help controls never modify a preference.');
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
    });
  }
}
