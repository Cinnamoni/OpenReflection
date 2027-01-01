// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (desktop,language) in [(true,'en'),(true,'ar'),(false,'en')])
    testWidgets('Named calibration bank keeps apply, export and delete separate ($desktop,$language)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=desktop?const Size(1280,900):const Size(390,844);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const name='Daylight studio reference';
      var banks=[name],measured=false;
      final actions=<String>[];
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Light',
          'animationMode':'Off','languageCode':language,'measured':measured,'measurementCount':6,'banks':banks};
        if(['panelLoad','panelRemove','exportCalibrationLut'].contains(call.method)){
          expect(call.arguments,name);actions.add(call.method);
          if(call.method=='panelLoad')measured=true;
          if(call.method=='panelRemove')banks=[];
          return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
        builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:const app.Workspace(null,null,initialCategory:'camera')));
      await tester.pumpAndSettle();
      final title=find.text(name);
      final apply=find.byKey(const ValueKey('windows-calibration-bank-apply-$name'));
      final options=desktop?find.byKey(const ValueKey('windows-calibration-bank-options-$name')):
        find.byTooltip(app.tr('Calibration profile options'));
      Future<void> reveal(Finder target)async{
        if(target.evaluate().isEmpty){
          final scroll=find.descendant(of:find.byKey(const PageStorageKey('settings-camera')),
            matching:find.byType(Scrollable)).first;
          // The 200% compact fallback replaces the split desktop FocusScope.
          // Target the same live camera settings viewport in either layout.
          tester.state<ScrollableState>(scroll).position.jumpTo(0);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(target,130,scrollable:scroll);
        }
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
      }
      Future<void> tap(Finder target)async{
        await reveal(target);await tester.tap(target);await tester.pumpAndSettle();
      }
      await reveal(title);
      if(desktop){
        await reveal(apply);
        expect(tester.widget<OutlinedButton>(apply).onPressed,isNotNull);
        expect(find.descendant(of:apply,matching:find.text(app.tr('Apply calibration'))),findsOneWidget);
        expect((tester.getCenter(title).dy-tester.getCenter(apply).dy).abs(),lessThan(12));
        await tester.tap(title);await tester.pumpAndSettle();
        expect(actions,isEmpty);
        tester.view.physicalSize=const Size(640,400);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        await reveal(apply);expect(tester.getRect(title).bottom,lessThanOrEqualTo(tester.getRect(apply).top));
        expect(tester.getRect(apply).right,lessThanOrEqualTo(640));
        expect(tester.getRect(apply).left,greaterThanOrEqualTo(0));
        expect(tester.takeException(),isNull);
        expect(actions,isEmpty);
      }else{
        expect(apply,findsNothing);
        expect(find.text(app.tr('Tap to apply calibration')),findsOneWidget);
      }
      await tap(options);
      await tap(find.text(app.tr('Export LUT (.bin)')));
      expect(actions,['exportCalibrationLut']);expect(measured,isFalse);
      // Export success is a floating notice. Let it dismiss before tapping the
      // final bank row in the short, double-text viewport.
      if(desktop){
        expect(find.text(app.tr('Calibration LUT exported')),findsOneWidget);
        await tester.pump(const Duration(seconds:10));await tester.pumpAndSettle();
        expect(find.text(app.tr('Calibration LUT exported')),findsNothing);
      }
      await tap(desktop?apply:title);
      expect(actions,['exportCalibrationLut','panelLoad']);expect(measured,isTrue);
      // Return to ordinary scale so both menu entries are reachable on Android and Windows.
      if(desktop){
        tester.view.physicalSize=const Size(1280,900);
        tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
      }
      await tap(options);
      await tap(find.text(app.tr('Delete calibration profile')));
      expect(actions,['exportCalibrationLut','panelLoad','panelRemove']);
      expect(banks,isEmpty);expect(measured,isTrue);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
