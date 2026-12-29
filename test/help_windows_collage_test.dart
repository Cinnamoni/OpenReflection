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
  const choose='Select Create collage on Home, then Choose 2–12 photos. Choose images from your computer. Use the collage menu to Add photos or Replace all photos, staying within the limit.';
  const layout='Use Layout to choose a template. In Photo, select a picture on the preview, drag to reposition it and use the zoom slider. Spacing controls margins, gaps and corners; Paper changes the background. Scroll sideways through the controls if they do not all fit.';
  const shuffle='Choose Pinned, Hanging or Scatter, then use Shuffle in the top toolbar. It rearranges the prints while keeping each photo’s own crop settings.';
  const save='Select Done and Save to file, review the combined image, then select Save to file again and choose a folder for the PNG. The combined working copy appears in Recent. Your original files remain unchanged.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows Collage Help teaches the local file workflow ($code)',(tester)async{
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
    await tester.pumpAndSettle();await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length,search=find.byKey(const ValueKey('help-search'));
    await tester.enterText(search,app.tr('Build a photo collage'));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-collage')));
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-collage')));
    expect(pager.childrenDelegate.estimatedChildCount,6,reason:'Windows needs both the Shuffle and file-save illustrations');
    pager.controller!.jumpToPage(1);await tester.pumpAndSettle();
    final select=find.byKey(const ValueKey('help-art-collage-select'));
    expect(find.descendant(of:select,matching:find.text(app.tr('Choose 2–12 photos'))),findsOneWidget);
    await f.readDetails(tester,app.tr(choose),title:app.tr('Choose several pictures'));
    await f.readDetails(tester,app.tr(layout),title:app.tr('Choose a layout and style'));
    pager.controller!.jumpToPage(3);await tester.pumpAndSettle();
    final crop=find.byKey(const ValueKey('help-art-collage-editor'));
    expect(find.descendant(of:crop,matching:find.byType(Slider)),findsOneWidget);
    expect(find.descendant(of:crop,matching:find.text(app.tr('Open in editor'))),findsOneWidget);
    pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
    final arrangement=find.byKey(const ValueKey('help-art-collage-shuffle'));
    expect(find.descendant(of:arrangement,matching:find.byTooltip(app.tr('Shuffle'))),findsOneWidget);
    expect(find.descendant(of:arrangement,matching:find.byKey(const ValueKey('help-collage-shuffle-board'))),findsOneWidget);
    await f.readDetails(tester,app.tr(shuffle),title:app.tr('Shuffle a layout'));
    pager.controller!.jumpToPage(5);await tester.pumpAndSettle();
    final art=find.byKey(const ValueKey('help-art-collage-save'));
    expect(art,findsOneWidget);
    Finder within(Finder child)=>find.descendant(of:art,matching:child);
    expect(within(find.byKey(const ValueKey('help-collage-finished-art'))),findsOneWidget);
    final finished=within(find.byKey(const ValueKey('help-collage-finished-art')));
    expect(tester.getSize(finished).width,greaterThan(100),reason:'The flattened artwork must be readable even at enlarged text.');
    expect(within(find.text('PNG · 1200 × 1600')),findsOneWidget);
    expect(within(find.text(app.tr('Final image preview'))),findsOneWidget);
    expect(within(find.text(app.tr('Save to file'))),findsOneWidget);
    expect(within(find.byIcon(Icons.save_alt_rounded)),findsOneWidget);
    expect(within(find.byIcon(Icons.nfc_outlined)),findsNothing);
    expect(within(find.byTooltip(app.tr('Share image'))),findsNothing);
    expect(within(find.text(app.tr('Save to file'))).hitTestable(),findsNothing);
    await f.readDetails(tester,app.tr(save),title:app.tr('Review and save'));
    if(code!='en')for(final key in [choose,layout,save,shuffle,'Review and save','Shuffle a layout']){
      expect(app.currentLanguage.strings.containsKey(key),isTrue);expect(app.tr(key),isNot(key));
    }
    if(Platform.environment['OPENREFLECTION_WINDOWS_COLLAGE_CAPTURE'] case final String dir){
      if(['en','nb','ar'].contains(code)){
        await tester.ensureVisible(art);await tester.pumpAndSettle();
        await tester.runAsync(()async{
          final image=await tester.renderObject<RenderRepaintBoundary>(art).toImage(pixelRatio:1);
          try{await File('$dir/$code-collage-output.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
          finally{image.dispose();}
        });
      }
    }
    expect(f.calls.length,calls);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
