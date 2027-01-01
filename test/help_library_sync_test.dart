// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final f=HelpFixture();
  const title='Library sync';
  const summary='Keep projects and saved photos in sync.';
  const tip='Sync is not a backup or a frame delivery confirmation. Keep originals and review conflicts.';
  const bodies=[
    'Pair with the Windows NFC remote first. On each device open Library › Project options › Library sync. Choose the PC address for your private Wi-Fi, select Sync now on Windows, then Sync now on Android within 90 seconds. The frame is not involved.',
    'In Settings › Photo library, turn on Automatic Library sync on both devices (off by default). Keep Windows running, even minimised. Android may defer sync to save battery. Reopen Library to refresh the list.',
    'Sync complete shows imported, sent, skipped and conflict counts. A Conflict copy keeps both edited versions; choose Review copy in History to inspect it. Projects, Favourites and saved outputs (Sent on Android, Exported on Windows) are shared; settings and calibrations are not.',
    'Deletion stays local. Kept deleted locally in History means sync will not bring the record back. Allow reimport permits the next sync to restore it; it does not start sync. You can also Restore from Recently deleted.',
  ];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi','en-US'].indexed)
    testWidgets('Paired library sync guide has four safe localized examples ($code)',(tester)async{
      final desktop=i.isEven;
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      f.viewport(tester,desktop?const Size(960,640):const Size(340,660),scale:desktop?1:2);
      app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
      final light=i.isOdd;
      app.appearance.value=light?'Light':'Dark';f.mockSettings(appearance:light?'Light':'Dark');
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(light?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=f.calls.length;
      // The desktop aliases are applied by tr() to individual menu labels;
      // the translated Help paragraphs must name those labels explicitly.
      if(desktop){
        expect(app.tr('Sent'),app.tr('Exported'));
        expect(app.tr('Keep sent photos'),app.tr('Keep exported photos'));
      }else{
        expect(app.tr('Sent'),isNot(app.tr('Exported')));
      }
      for(final phrase in [title,summary,tip,...bodies]){
        expect(app.currentLanguage.strings.containsKey(phrase),isTrue);
        if(code!='en'&&code!='en-US')expect(app.tr(phrase),isNot(phrase));
      }
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-library-sync')));
      expect(find.byKey(const ValueKey('help-title-library-sync')),findsOneWidget);
      expect(find.text(app.tr(summary)),findsOneWidget);
      expect(find.text(app.tr(tip)),findsOneWidget);
      const labels=[
        ['Paired device','PC address','Sync now'],
        ['Automatic Library sync','Enable on both paired devices. Android syncs periodically over Wi-Fi while OpenReflection is running on Windows.'],
        ['Sync complete','History','Conflict copy'],
        ['History','Kept deleted locally','Allow reimport?','The next sync may restore this record from the paired device.','Allow reimport'],
      ];
      for(int panel=0;panel<4;panel++){
        await f.visibleTap(tester,find.byKey(const ValueKey('help-next-slide')));
        final example=find.byKey(ValueKey('help-example-library-sync-$panel'));
        expect(example,findsOneWidget);
        for(final label in labels[panel]){
          final control=find.descendant(of:example,matching:find.text(app.tr(label)));
          expect(control,findsOneWidget);
          await tester.ensureVisible(control);await tester.pumpAndSettle();
          final scroll=find.byKey(PageStorageKey('help-slide-scroll-library-sync-${panel+1}'));
          expect(tester.getRect(scroll).contains(tester.getCenter(control)),isTrue);
        }
        if(panel==0){
          final address=find.descendant(of:example,matching:find.byKey(const ValueKey('help-sync-address')));
          expect(address,findsOneWidget);expect(address.hitTestable(),findsNothing);
        }
        if(panel==1){
          final toggle=find.descendant(of:example,matching:find.byType(SwitchListTile));
          expect(toggle,findsOneWidget);expect(tester.widget<SwitchListTile>(toggle).value,isTrue);
          expect(toggle.hitTestable(),findsNothing);
        }
        if(panel==2){
          final review=find.descendant(of:example,matching:find.byTooltip(app.tr('Review copy')));
          expect(review,findsOneWidget);expect(review.hitTestable(),findsNothing);
        }
        expect(find.descendant(of:example,matching:find.byType(FilledButton)).hitTestable(),findsNothing);
        expect(tester.takeException(),isNull);
      }
      for(final body in bodies)await f.readDetails(tester,app.tr(body),title:app.tr(title));
      expect(f.calls.length,calls);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
}
