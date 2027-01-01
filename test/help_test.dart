// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  final calls=fixture.calls;
  final viewport=fixture.viewport;
  final openSettings=fixture.openSettings;
  final visibleTap=fixture.visibleTap;
  const docs=HelpFixture.docs;
  // Keep the historical regression name for the protected CI manifest; the
  // traversal includes all 27 original guides plus paired phone tap, sync, groups and saved collages.
  testWidgets('Help menu contains all 27 illustrated guides; every chapter is readable and navigable',(tester)async{
    expect(docs.expand((group)=>group).length,31);
    viewport(tester,const Size(393,851));await openSettings(tester);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    expect(find.widgetWithText(AppBar,'Help'),findsOneWidget);
    expect(find.text('Getting started'),findsOneWidget);
    final settingsReads=calls.length;
    for(final group in docs){
      await visibleTap(tester,find.text(group.first.$2));
      for(int i=0;i<group.length;i++){
        final (id,title)=group[i];
        final heading=find.byKey(ValueKey('help-title-$id'));
        expect(heading,findsOneWidget);expect(tester.widget<Text>(heading).data,title);
        expect(find.text('Illustrations are examples, not actual panel output.'),findsOneWidget);
        // At least one illustrated panel and ordinary text are in the actual article.
        expect(find.byKey(const ValueKey('help-visual')),findsOneWidget);
        final scenes=find.byKey(ValueKey('help-scenes-$id'));
        expect(scenes,findsOneWidget);
        final pager=tester.widget<PageView>(scenes);
        final count=pager.childrenDelegate.estimatedChildCount!;
        expect(count,greaterThanOrEqualTo(3));
        for(int panel=1;panel<count;panel++){
          pager.controller!.jumpToPage(panel);
          await tester.pumpAndSettle();
          // All in-app actions use actual localized native controls; the
          // three physical/external illustrations are intentionally diagrams.
          final conceptual=(id=='first'&&panel==2)||(id=='colours'&&panel==1)||(id=='dither'&&panel==1);
          final example=find.byKey(ValueKey('help-example-$id-${panel-1}'));
          expect(example,conceptual?findsNothing:findsOneWidget,reason:'$id slide $panel');
          if(!conceptual){
            if(id=='compare'&&panel==4){
              // The fullscreen comparison view intentionally uses icon-only controls.
              expect(find.descendant(of:example,matching:find.byTooltip(app.tr('Close'))),findsOneWidget);
              expect(find.descendant(of:example,matching:find.byTooltip(app.tr('Reset zoom'))),findsOneWidget);
            }else{
              expect(find.descendant(of:example,matching:find.byType(Text)),findsWidgets);
            }
            final lock=find.ancestor(of:example,matching:find.byType(IgnorePointer));
            expect(lock.evaluate().any((e)=>(e.widget as IgnorePointer).ignoring),isTrue);
            final focusLock=find.ancestor(of:example,matching:find.byType(ExcludeFocus));
            expect(focusLock.evaluate().any((e)=>(e.widget as ExcludeFocus).excluding),isTrue);
            final requiredLabels=const <String,List<String>>{
              'first/1':['Choose photo','Create collage'],
              'home/2':['Library','Recent','Favourites','Sent','Manage'],
              'frame/3':['Fit','Fill'],
              'transfer/5':['Photo sent','Add to Favorites','Save as Profile','Done'],
              'profiles/2':['Search options','Skipper Balanced','Skipper Illustration'],
              'colours/2':['Skipper Legacy','My Calibration'],
              'dither/4':['Ideal softening','20%'],
              'adjust/4':['Brightness','Apply'],
              'local/2':['Brush','Linear','Radial','Apply'],
              'projects/4':['Library','Recent','Favourites','Sent'],
              'projects/7':['Recently deleted','Restore'],
              'saved/4':['Batch export'],
              'collage/2':['Layout','Photo','Spacing','Paper','Open in editor'],
              'wizard/2':['Photograph chart','Choose chart photo'],
              'lut/3':['Import .bin LUT'],
              'table_styles/4':['Derivative base','Automatic','Skipper Legacy','Skipper Quality','Skipper Balanced'],
              'settings/1':['Light','Dark','OLED','System'],
              'settings/2':['Use wallpaper colours','Disable editing haptics','Prefer Android Photo Picker','High contrast'],
              'settings/3':['Rendering budget','Power saving','Balanced','Performance'],
              'settings/4':['Animations','Startup animation','Off','Minimal','Adaptive','Full'],
              'settings/5':['Control placement','Default','Left-handed controls','Right-handed controls'],
              'frameprefs/2':['Confirm before sending'],
              'frameprefs/3':['Fast Bluetooth transfer','Adaptive pacing (experimental)'],
              'frameprefs/4':['NFC tap vibration','Off','Gentle vibration','Medium vibration','Strong vibration'],
              'updates/1':['Check for updates'],
            }['$id/$panel']??const [];
            for(final label in requiredLabels){
              expect(find.descendant(of:example,matching:find.text(app.tr(label))),findsWidgets,
                reason:'$id slide $panel · $label must be visible in the UI example');
            }
          }
          expect(tester.takeException(),isNull,reason:'$id example $panel');
        }
        pager.controller!.jumpToPage(0);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('help-document-scroll')),findsNothing);
        // The old Getting Started pattern: a primary Next button, not an
        // entire article underneath the illustration.
        await visibleTap(tester,find.byKey(const ValueKey('help-next-slide')));
        expect(pager.controller!.page,closeTo(1,0.01));
        await visibleTap(tester,find.byKey(const ValueKey('help-previous-slide')));
        expect(pager.controller!.page,closeTo(0,0.01));
        expect(find.text('Step by step'),findsOneWidget);
        await visibleTap(tester,find.byKey(const ValueKey('help-read-steps')));
        final scroll=find.byKey(const ValueKey('help-document-scroll'));
        expect(scroll,findsOneWidget);
        final position=tester.state<ScrollableState>(find.descendant(of:scroll,matching:find.byType(Scrollable)).first).position;
        expect(position.pixels,closeTo(0,0.01));
        expect(find.text(title),findsOneWidget);
        await tester.pageBack();await tester.pumpAndSettle();
        expect(scroll,findsNothing);
        expect(pager.controller!.page,closeTo(0,0.01));
        pager.controller!.jumpToPage(count-1);await tester.pumpAndSettle();
        if(i+1<group.length){
          await visibleTap(tester,find.byKey(const ValueKey('help-next-guide')));
          final nextPager=tester.widget<PageView>(find.byKey(ValueKey('help-scenes-${group[i+1].$1}')));
          expect(nextPager.controller!.page,closeTo(0,0.01));
        }else{
          await visibleTap(tester,find.byKey(const ValueKey('help-contents')));
        }
      }
    }
    expect(calls.length,settingsReads,reason:'Reading articles is offline and read-only');
    expect(tester.takeException(),isNull);
  });
}
