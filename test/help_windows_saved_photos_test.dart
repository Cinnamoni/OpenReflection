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
  const title='Favourites and exported photos';
  const history='Settings › Photo library › Keep exported photos keeps local copies of successful saves. Find them in Library › Exported. Export history limit defaults to 24.';
  const saveAgain='Tap a saved photo for Preview or Save to file. The paper-colour preview does not change the stored PNG.';
  const export='Export PNG saves the prepared image to a folder on your computer. To reuse editable settings, save a look instead.';
  const batch='Tap Done or the checkmark, then open the three-dot menu on Save photo. Choose Batch export, select up to 12 photos and save the ZIP of PNGs. Fit or Fill is applied separately to each photo; manual zoom, pan, rotation, flip and local masks are not copied.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows saved photo guide shows actual export history and Museum ($code)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final wide=i.isEven;
    f.viewport(tester,wide?const Size(980,660):const Size(360,620),scale:wide?1:2);
    app.selectAppLanguage(code);app.appearance.value=wide?'Light':'Dark';
    addTearDown(()=>app.selectAppLanguage('en'));
    f.mockSettings(appearance:wide?'Light':'Dark');
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(wide?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length;
    final search=find.byKey(const ValueKey('help-search'));
    await tester.enterText(search,app.tr(title));await tester.pumpAndSettle();
    final guide=find.byKey(const ValueKey('help-guide-saved'));
    expect(guide,findsOneWidget,reason:'Windows has both favourites and saved exports');
    await f.visibleTap(tester,guide);
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-saved')));
    expect(pager.childrenDelegate.estimatedChildCount,8);
    Future<Finder> page(int i)async{
      pager.controller!.jumpToPage(i+1);await tester.pumpAndSettle();
      final example=find.byKey(ValueKey('help-example-saved-$i'));
      expect(example,findsOneWidget);
      return example;
    }
    Future<void> capture(Finder example,String phase)async{
      final dir=Platform.environment['OPENREFLECTION_WINDOWS_SAVED_CAPTURE'];
      if(dir==null||!['en','nb'].contains(code))return;
      await tester.ensureVisible(example);await tester.pumpAndSettle();
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/$code-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    final favourite=await page(1);
    expect(find.descendant(of:favourite,matching:find.text(app.tr('Save to Favourites'))),findsOneWidget);
    final exported=await page(2);
    expect(find.descendant(of:exported,matching:find.text(app.tr('Exported'))),findsOneWidget);
    expect(find.descendant(of:exported,matching:find.text(app.tr('Rate frame result'))),findsNothing);
    await capture(exported,'history');
    final batchPanel=await page(3);
    expect(find.descendant(of:batchPanel,matching:find.byKey(const ValueKey('help-batch-progress'))),findsNothing);
    expect(find.descendant(of:batchPanel,matching:find.text(app.tr('Batch export'))),findsOneWidget);
    expect(find.descendant(of:batchPanel,matching:find.text(app.tr('Batch export'))).hitTestable(),findsNothing);
    await capture(batchPanel,'batch');
    final carousel=await page(4);
    expect(find.descendant(of:carousel,matching:find.byTooltip(app.tr('Grid view'))),findsOneWidget);
    await page(5);await page(6);
    await f.readDetails(tester,app.tr(history),title:app.tr('Exported photos'));
    for(final phrase in [history,saveAgain,export,batch,'Batch export']){
      expect(app.tr(phrase),isNotEmpty);
      if(code!='en')expect(app.tr(phrase),isNot(phrase),reason:'Windows Help and menu labels are translated');
    }
    await f.visibleTap(tester,find.byKey(const ValueKey('help-read-steps')));
    for(final phrase in [saveAgain,export,batch]){
      final body=find.text(app.tr(phrase));
      await tester.scrollUntilVisible(body,130,scrollable:find.byType(Scrollable).first);
      expect(body,findsOneWidget);
    }
    expect(find.text(app.tr('Send again or inspect')),findsNothing);
    expect(f.calls.length,calls);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Saved photo Help search retains Android NFC content only on Android',(tester)async{
    f.viewport(tester,const Size(390,844));app.selectAppLanguage('en');
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    for(final platform in [TargetPlatform.android,TargetPlatform.windows]){
      debugDefaultTargetPlatformOverride=platform;
      f.mockSettings();
      await tester.pumpWidget(MaterialApp(key:ValueKey(platform),home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final search=find.byKey(const ValueKey('help-search'));
      await tester.enterText(search,'NFC tap');await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-guide-saved')),platform==TargetPlatform.android?findsOneWidget:findsNothing);
      await tester.enterText(search,platform==TargetPlatform.windows?title:'Saved photos: Favourites and Sent');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-guide-saved')),findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    }
    debugDefaultTargetPlatformOverride=null;
  });

  for(final (i,code) in ['en','en-US','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Android batch Help illustrates retry and progress without changing exports ($code)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
    addTearDown((){debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');});
    f.viewport(tester,const Size(320,780),scale:2);
    f.mockSettings(appearance:app.appearance.value);
    const progressTitle="Check batch progress";
    const progressBody="After choosing the ZIP destination, progress shows the current photo and total. If a photo cannot be processed, tap Retry to try it again. Cancel is available until ZIP writing begins.";
    expect(app.currentLanguage.strings.containsKey(progressTitle),isTrue);
    expect(app.currentLanguage.strings.containsKey(progressBody),isTrue);
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length;
    await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(progressTitle));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-saved')));
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-saved')));
    expect(pager.childrenDelegate.estimatedChildCount,8);
    pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
    final panel=find.byKey(const ValueKey('help-example-saved-3'));
    final progress=find.byKey(const ValueKey('help-batch-progress'));
    expect(panel,findsOneWidget);expect(progress,findsOneWidget);
    expect(find.descendant(of:panel,matching:find.widgetWithText(PopupMenuItem<String>,app.tr('Batch export'))),findsOneWidget);
    expect(find.descendant(of:progress,matching:find.text('${app.tr("Could not open photo")} 2 / 3')),findsOneWidget);
    final bar=find.descendant(of:progress,matching:find.byType(LinearProgressIndicator));
    expect(tester.widget<LinearProgressIndicator>(bar).value,closeTo(1/3,.001));
    for(final label in ['Retry','Cancel']){
      final button=find.descendant(of:progress,matching:find.text(app.tr(label)));
      expect(button,findsOneWidget);
      expect(button.hitTestable(),findsNothing);
    }
    await f.readDetails(tester,app.tr(progressBody),title:app.tr(progressTitle));
    pager.controller!.jumpToPage(5);await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('help-example-saved-4'));
    expect(find.descendant(of:gallery,matching:find.byTooltip(app.tr('Grid view'))),findsOneWidget);
    expect(f.calls.length,calls);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
