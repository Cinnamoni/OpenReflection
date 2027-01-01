// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final f=HelpFixture();
  const refreshBody='If saved Auto scores are out of date after feedback or preference changes, open the suggestions and tap Refresh scores. Your recipes, selected edit and earlier suggestion sets remain available.';
  const gridBody='Auto suggestions recommends a result or the current edit. In a wide window, sort the grid by Quality, Saturation, Detail or Smoothness. Pin candidate keeps a suggestion at the top; Inspect scores shows its scores and changed settings. Select Apply to use a result or Compare any two. Scores are estimates. Use Previous and Next or the arrow keys to browse.';
  const compareBody='Select Compare on a candidate or Compare any two to see the proofs side by side. Choose Use A or Use B to apply that result. In the main preview, use Hold to compare, Inspect changes and Reset zoom to examine detail. Use Swap to reverse the pair, and choose E Ink preview or Ink pixels.';
  const variationsBody='Use Generate variations and choose Refine to explore a goal. Open More options for Combine or Save as Profile. Auto respects locks. Select Apply to use a result or Previous suggestions to revisit an earlier set.';
  const frameBody='Enable Learn from my choices in Auto preferences and wait for the physical frame to refresh. Open Library › Sent, tap the direct delivery and choose Rate frame result. Local ratings adjust future preferences for that frame model; Reset learned preferences clears them. The rating is not a physical colour measurement. You can also tap Rate frame result on the success screen.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi','en-US'].indexed)
  testWidgets('Windows Auto Help teaches local score refresh instead of frame rating ($code)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final wide=i.isEven,light=i.isEven;
    f.viewport(tester,wide?const Size(980,660):const Size(360,620),scale:wide?1:2);
    app.selectAppLanguage(code);app.appearance.value=light?'Light':'Dark';
    addTearDown(()=>app.selectAppLanguage('en'));
    f.mockSettings(appearance:light?'Light':'Dark');
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(light?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length;
    final search=find.byKey(const ValueKey('help-search'));
    await tester.enterText(search,app.tr('Learn from my choices'));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-auto')));
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-auto')));
    expect(pager.childrenDelegate.estimatedChildCount,9,reason:'Keep all existing Auto illustrations and the new Windows entry point');
    pager.controller!.jumpToPage(3);await tester.pumpAndSettle();
    final learning=find.byKey(const ValueKey('help-example-auto-2'));
    expect(find.descendant(of:learning,matching:find.text(app.tr('Learn from my choices'))),findsOneWidget);
    expect(find.descendant(of:learning,matching:find.text(app.tr('Save preferences'))),findsOneWidget);
    pager.controller!.jumpToPage(6);await tester.pumpAndSettle();
    final example=find.byKey(const ValueKey('help-example-auto-5'));
    Future<void> capture(String phase,{Finder? target})async{
      final dir=Platform.environment['OPENREFLECTION_WINDOWS_AUTO_CAPTURE'];
      if(dir==null||!['en','nb'].contains(code))return;
      await tester.ensureVisible(target??example);await tester.pumpAndSettle();
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/$code-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    await capture('panel');
    expect(example,findsOneWidget);
    final insideRefresh=find.descendant(of:example,matching:find.text(app.tr('Refresh scores')));
    expect(insideRefresh,findsOneWidget,reason:'Show the actual stale-score refresh action');
    expect(insideRefresh.hitTestable(),findsNothing,reason:'Help cannot execute a live render');
    expect(find.descendant(of:example,matching:find.text(app.tr('Compare any two'))),findsOneWidget);
    expect(find.descendant(of:example,matching:find.text(app.tr('Apply'))),findsOneWidget);
    expect(find.descendant(of:example,matching:find.text('—')),findsNWidgets(2));
    expect(find.descendant(of:example,matching:find.text(app.tr('Rate frame result'))),findsNothing);
    expect(find.byKey(const ValueKey('help-art-auto-refresh')),findsOneWidget);
    expect(find.byKey(const ValueKey('help-art-auto-feedback')),findsNothing);
    await f.readDetails(tester,app.tr(refreshBody),title:app.tr('Refresh scores'));
    pager.controller!.jumpToPage(2);await tester.pumpAndSettle();
    final gridExample=find.byKey(const ValueKey('help-example-auto-1'));
    expect(gridExample,findsOneWidget);
    expect(find.descendant(of:gridExample,matching:find.text('1 / 2')),findsOneWidget);
    for(final label in ['Quality','Inspect scores','Compare any two','Apply']){
      final control=find.descendant(of:gridExample,matching:find.text(app.tr(label)));
      expect(control,findsOneWidget);await tester.ensureVisible(control);await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const PageStorageKey('help-slide-scroll-auto-2'))).contains(tester.getCenter(control)),isTrue,reason:label);
    }
    for(final label in ['Previous','Next','Inspect scores','Pin candidate','Unpin candidate','Score breakdown','Compare']){
      final target=find.descendant(of:gridExample,matching:find.byTooltip(app.tr(label)));
      expect(target,findsWidgets);expect(target.hitTestable(),findsNothing);
    }
    await capture('grid',target:gridExample);
    pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
    final compareExample=find.byKey(const ValueKey('help-example-auto-3'));
    for(final label in ['Side by side','Swap','Score breakdown','E Ink preview','Ink pixels','Use A','Use B']){
      final control=find.descendant(of:compareExample,matching:find.text(app.tr(label)));
      expect(control,findsOneWidget);await tester.ensureVisible(control);await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const PageStorageKey('help-slide-scroll-auto-4'))).contains(tester.getCenter(control)),isTrue,reason:label);
    }
    expect(find.descendant(of:compareExample,matching:find.byType(OutlinedButton)).hitTestable(),findsNothing);
    await capture('compare',target:compareExample);
    pager.controller!.jumpToPage(5);await tester.pumpAndSettle();
    final variants=find.byKey(const ValueKey('help-example-auto-4'));
    expect(find.descendant(of:variants,matching:find.text(app.tr('Generate variations')+' ▾')),findsOneWidget);
    for(final (body,labels) in [
      (gridBody,['Quality','Saturation','Detail','Smoothness','Pin candidate','Inspect scores','Apply','Compare any two','Previous','Next']),
      (compareBody,['Compare','Compare any two','Use A','Use B','Hold to compare','Inspect changes','Reset zoom','Swap','E Ink preview','Ink pixels']),
      (variationsBody,['Generate variations','Refine','More options','Combine','Save as Profile','Apply','Previous suggestions']),
    ]){
      expect(app.currentLanguage.strings.containsKey(body),isTrue);
      for(final label in labels)expect(app.tr(body),contains(app.tr(label)),reason:label);
      await f.readDetails(tester,app.tr(body));
    }

    pager.controller!.jumpToPage(7);await tester.pumpAndSettle();
    final retryExample=find.byKey(const ValueKey('help-example-auto-6'));
    expect(retryExample,findsOneWidget);
    final retry=find.descendant(of:retryExample,matching:find.byTooltip(app.tr('Retry preview')));
    expect(retry,findsOneWidget);
    expect(find.descendant(of:retry,matching:find.byIcon(Icons.broken_image_outlined)),findsOneWidget);
    expect(retry.hitTestable(),findsNothing);
    expect(find.descendant(of:retryExample,matching:find.byTooltip(app.tr('Zoom preview'))),findsOneWidget);
    expect(find.descendant(of:retryExample,matching:find.text('91.6/100')),findsOneWidget);
    const retryBody='Tap Retry preview on the missing thumbnail to try again without recalculating scores. If the reference preview fails, use Hold to compare again.';
    expect(app.currentLanguage.strings.containsKey(retryBody),isTrue);
    for(final key in ['Retry preview','Hold to compare'])expect(app.tr(retryBody),contains(app.tr(key)));
    await f.readDetails(tester,app.tr(retryBody),title:app.tr('Retry preview'));
    pager.controller!.jumpToPage(8);await tester.pumpAndSettle();
    final entry=find.byKey(const ValueKey('help-example-auto-7'));
    expect(entry,findsOneWidget);
    final run=find.descendant(of:entry,matching:find.text(app.tr('Auto')));
    final preferences=find.descendant(of:entry,matching:find.byTooltip(app.tr('Auto preferences')));
    expect(run,findsOneWidget);expect(preferences,findsOneWidget);
    expect(run.hitTestable(),findsNothing);expect(preferences.hitTestable(),findsNothing);
    expect(find.byKey(ValueKey(wide?'help-windows-auto-inspector':'help-windows-auto-header')),findsOneWidget);
    await capture('entry',target:entry);
    const entryTitle='Run Auto from the options panel';
    const entryBody='Choose Auto at the top of the right options panel; the nearby gear opens Auto preferences. If the panel is hidden, use Auto in the header. Apply, Use A or Use B returns to the editor after the result is applied. Back from Compare returns to the suggestions.';
    expect(app.currentLanguage.strings.containsKey(entryTitle),isTrue);
    expect(app.currentLanguage.strings.containsKey(entryBody),isTrue);
    for(final key in ['Auto','Auto preferences','Apply','Use A','Use B','Compare','Back'])
      expect(app.tr(entryBody),contains(app.tr(key)),reason:'$code: $key');
    await f.readDetails(tester,app.tr(entryBody),title:app.tr(entryTitle));
    await f.visibleTap(tester,find.byKey(const ValueKey('help-read-steps')));
    expect(find.text(app.tr(frameBody)),findsNothing);
    expect(find.text(app.tr('Rate frame result')),findsNothing);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-visual')),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    if(search.evaluate().isEmpty)await tester.scrollUntilVisible(search,-140,scrollable:find.byType(Scrollable).first);
    await tester.ensureVisible(search);await tester.pumpAndSettle();
    expect(search,findsOneWidget);
    // Help search matches words across all languages. Use the precise
    // English frame-only phrase rather than generic translated words.
    await tester.enterText(search,'Rate frame result');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-auto')),findsNothing,
      reason:'Removed physical rating must no longer match the Windows Auto guide');
    await tester.enterText(search,app.tr('Refresh scores'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-auto')),findsOneWidget);
    expect(f.calls.length,calls);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Auto Help search remains platform-specific in the same process',(tester)async{
    f.viewport(tester,const Size(390,844));
    app.selectAppLanguage('en');app.appearance.value='Dark';
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    Future<void> check(TargetPlatform platform,bool includesRating)async{
      debugDefaultTargetPlatformOverride=platform;
      f.mockSettings();
      await tester.pumpWidget(MaterialApp(key:ValueKey(platform),home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      await tester.enterText(find.byKey(const ValueKey('help-search')),'Rate frame result');await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-guide-auto')),includesRating?findsOneWidget:findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    }
    await check(TargetPlatform.android,true);
    await check(TargetPlatform.windows,false);
    debugDefaultTargetPlatformOverride=null;
  });
}
