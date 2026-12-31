// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  const native=MethodChannel('org.openreflection/file_dialog');
  Finder by(String key)=>find.byKey(ValueKey(key));
  for(final compact in [false,true]){
    testWidgets('Windows release-access confirmation remains reachable ($compact)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      app.selectAppLanguage(compact?'ar':'en');
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls=<String>[];
      var saved=true;
      messenger.setMockMethodCallHandler(native,(call)async{
        calls.add(call.method);
        if(call.method=='hasWindowsReleaseAccess')return saved;
        if(call.method=='removeWindowsReleaseAccess'){saved=false;return true;}
        return null; // No installed update directory or actual credential.
      });
      final ratio=compact?2.0:1.25;
      tester.view.devicePixelRatio=ratio;
      tester.view.physicalSize=(compact?const Size(440,310):const Size(900,640))*ratio;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      try{
        await tester.pumpWidget(MaterialApp(
          theme:app.studioTheme(Brightness.light).copyWith(
            visualDensity:compact?VisualDensity.compact:VisualDensity.standard),
          locale:app.widgetLocale,supportedLocales:app.widgetLocales,
          localizationsDelegates:GlobalMaterialLocalizations.delegates,
          builder:(context,child)=>MediaQuery(
            data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(compact?2:1)),
            child:child!),
          home:const app.SoftwareUpdates()));
        await tester.pumpAndSettle();
        final row=by('windows-remove-release-access');
        final dialog=by('windows-remove-release-access-dialog');
        final cancel=by('windows-remove-release-access-cancel');
        final confirm=by('windows-remove-release-access-confirm');
        Future<void> open()async{
          await tester.scrollUntilVisible(row,120,scrollable:find.byType(Scrollable).first);
          // A SettingsGroup may already be built while its lower rows are
          // outside the scroll viewport. Reveal the exact row before tapping.
          await tester.ensureVisible(row);await tester.pumpAndSettle();
          expect(row.hitTestable(),findsOneWidget);
          await tester.tap(row);await tester.pumpAndSettle();
          expect(dialog,findsOneWidget);
          expect(find.byType(app.DesktopFormDialog),findsOneWidget);
          expect(Directionality.of(tester.element(dialog)),compact?TextDirection.rtl:TextDirection.ltr);
          expect(find.text(app.tr('This removes the saved token for all OpenReflection copies under this Windows account.')),findsOneWidget);
          expect(calls.where((m)=>m=='removeWindowsReleaseAccess'),isEmpty);
          expect(tester.takeException(),isNull);
        }
        await open();
        if(compact){
          // The whole warning/action body scrolls on the short, large-text
          // route: neither confirmation nor the cancel action may be clipped.
          await tester.ensureVisible(cancel);await tester.pumpAndSettle();
          expect(cancel.hitTestable(),findsOneWidget);
          await tester.tap(cancel);
        }else{
          expect(cancel.hitTestable(),findsOneWidget);
          expect(confirm.hitTestable(),findsOneWidget);
          final first=tester.getRect(cancel),last=tester.getRect(confirm);
          expect(first.top,last.top);
          expect(last.left-first.right,8);
          // Ordinary keyboard activation must not remove this account-wide token.
          expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        }
        await tester.pumpAndSettle();
        expect(dialog,findsNothing);
        expect(calls.where((m)=>m=='removeWindowsReleaseAccess'),isEmpty);
        expect(saved,isTrue);
        await open();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
        expect(dialog,findsNothing);
        expect(calls.where((m)=>m=='removeWindowsReleaseAccess'),isEmpty);
        expect(saved,isTrue);
        await open();
        await tester.ensureVisible(confirm);await tester.pumpAndSettle();
        expect(confirm.hitTestable(),findsOneWidget);
        await tester.tap(confirm);await tester.pumpAndSettle();
        expect(dialog,findsNothing);
        expect(calls.where((m)=>m=='removeWindowsReleaseAccess'),hasLength(1));
        expect(row,findsNothing);
        expect(saved,isFalse);
        expect(calls.where((m)=>m=='saveWindowsReleaseAccess'||
          m=='readWindowsReleaseAccess'||m=='openStableWindowsRelease'||
          m=='scheduleWindowsUpdate'),isEmpty);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
        messenger.setMockMethodCallHandler(native,null);
        app.selectAppLanguage('en');
        debugDefaultTargetPlatformOverride=null;
      }
    });
  }
  testWidgets('Android update route does not access Windows credentials',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(native,(call)async{calls.add(call.method);return null;});
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async=>{'phase':'idle'});
    try{
      await tester.pumpWidget(const MaterialApp(home:app.SoftwareUpdates()));
      await tester.pumpAndSettle();
      expect(by('windows-remove-release-access'),findsNothing);
      expect(calls,isEmpty);
      expect(tester.takeException(),isNull);
    }finally{
      await tester.pumpWidget(const SizedBox.shrink());
      messenger.setMockMethodCallHandler(native,null);
      messenger.setMockMethodCallHandler(app.updateBridge,null);
    }
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
}
