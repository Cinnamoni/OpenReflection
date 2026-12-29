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
  const summary='Compare render settings and save a test sheet.';
  const title='Save a comparison';
  const body='Lab › Test sheet prepares a four-way comparison. Select Save to file and choose a folder for the PNG. Settings › Editor & rendering › Six-way test sheet is another comparison for an open photo.';
  const tip='Test sheets intentionally show comparisons side by side. Open the saved PNG to inspect differences.';
  const pro='Settings › Editor & rendering › Advanced adjustments makes legacy tools and some diagnostics available. Six-way test sheet compares settings in an exportable PNG. Shadow inspection appears for eligible Regional Diffusion settings; its overlays explain the method, not changes to the picture.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows Lab Help illustrates a local comparison export ($code)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final wide=i.isEven;
    f.viewport(tester,wide?const Size(980,660):const Size(360,680),scale:wide?1:2);
    app.selectAppLanguage(code);app.appearance.value=wide?'Light':'Dark';
    addTearDown(()=>app.selectAppLanguage('en'));
    f.mockSettings(appearance:wide?'Light':'Dark');
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(wide?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length,search=find.byKey(const ValueKey('help-search'));
    await tester.enterText(search,app.tr('Lab, test sheets and diagnostics'));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-lab')));
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-lab')));
    pager.controller!.jumpToPage(2);await tester.pumpAndSettle();
    final art=find.byKey(const ValueKey('help-art-lab-sheet'));
    expect(art,findsOneWidget);
    Finder within(Finder child)=>find.descendant(of:art,matching:child);
    final save=find.ancestor(of:within(find.text(app.tr('Save to file'))),matching:find.byWidgetPredicate((w)=>w is FilledButton));
    expect(save,findsOneWidget,reason:'The Windows Review has a file-save action, not an NFC transfer');
    expect(within(find.byIcon(Icons.save_alt_rounded)),findsOneWidget);
    expect(within(find.byIcon(Icons.nfc_outlined)),findsNothing);
    expect(within(find.byTooltip(app.tr('Share image'))),findsNothing);
    expect(within(find.text(app.tr('Final image preview'))),findsOneWidget);
    if(app.tr('Final frame preview')!=app.tr('Final image preview'))
      expect(within(find.text(app.tr('Final frame preview'))),findsNothing);
    expect(save.hitTestable(),findsNothing,reason:'Help is an inert example');
    final crops=[for(final letter in ['a','b','c','d'])within(find.byKey(ValueKey('help-lab-sheet-crop-$letter')))];
    for(final crop in crops)expect(crop,findsOneWidget);
    final rects=crops.map(tester.getRect).toList();
    for(final rect in rects)expect(rect.width/rect.height,closeTo(.75,.001));
    expect((rects[0].topRight-rects[1].topLeft).distance,lessThan(.0001));
    expect((rects[0].bottomLeft-rects[2].topLeft).distance,lessThan(.0001));
    if(Platform.environment['OPENREFLECTION_WINDOWS_LAB_HELP_CAPTURE'] case final String dir){
      if(['en','nb','ar'].contains(code)){
        await tester.ensureVisible(art);await tester.pumpAndSettle();
        await tester.runAsync(()async{
          final image=await tester.renderObject<RenderRepaintBoundary>(art).toImage(pixelRatio:1);
          try{await File('$dir/$code-lab.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
          finally{image.dispose();}
        });
      }
    }
    await f.readDetails(tester,app.tr(body),title:app.tr(title));
    await f.readDetails(tester,app.tr(tip));
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    if(search.evaluate().isEmpty)await tester.scrollUntilVisible(search,-140,scrollable:find.byType(Scrollable).first);
    await tester.ensureVisible(search);await tester.pumpAndSettle();
    await tester.enterText(search,app.tr('Quick Edit and advanced tools'));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-pro')));
    await f.readDetails(tester,app.tr(pro),title:app.tr('Use specialist tools when needed'));
    if(code!='en')for(final key in [summary,title,body,tip,pro]){
      expect(app.currentLanguage.strings.containsKey(key),isTrue);
      expect(app.tr(key),isNot(key));
    }
    expect(f.calls.length,calls);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
