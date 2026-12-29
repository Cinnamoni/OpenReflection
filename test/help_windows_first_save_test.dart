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
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows first-save Help navigates all illustrated pages ($code)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final wide=i.isEven,light=i.isEven;
    f.viewport(tester,wide?const Size(980,660):const Size(360,620),scale:wide?1:2);
    app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
    app.appearance.value=light?'Light':'Dark';
    f.mockSettings(appearance:light?'Light':'Dark');
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(light?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    for(final id in ['first','transfer','reading','calibration','wizard','updates','frameprefs']){
      expect(find.byKey(ValueKey('help-guide-$id')),findsNothing);
    }
    final calls=f.calls.length;
    final search=find.byKey(const ValueKey('help-search'));
    await tester.enterText(search,app.tr('Save your first photo'));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-windows-save')));
    expect(find.byKey(const ValueKey('help-title-windows-save')),findsOneWidget);
    expect(find.text(app.tr('Save your first photo')),findsOneWidget);
    if(code!='en'){
      for(final phrase in ['Save your first photo','Save to file','Save photo','Photo saved','Exported photos',
        'Edit and export a full-resolution PNG without a frame.','Open an image on your computer.',
        'Choose a profile, adjust the crop and tap Done.','Check the final preview, then select Save to file.',
        'Select Save to file again and choose a folder for the PNG.','The original photo stays unchanged.']){
        expect(app.tr(phrase),isNot(phrase),reason:'$code should not fall back to English for $phrase');
      }
    }
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-windows-save')));
    expect(pager.childrenDelegate.estimatedChildCount,5);
    const captions=['Open an image on your computer.',
      'Choose a profile, adjust the crop and tap Done.',
      'Check the final preview, then select Save to file.',
      'Select Save to file again and choose a folder for the PNG.'];
    Future<void> capture(String name)async{
      final dir=Platform.environment['OPENREFLECTION_WINDOWS_HELP_CAPTURE'];
      if(dir==null||!['en','nb'].contains(code))return;
      final scroll=find.byKey(PageStorageKey('help-slide-scroll-windows-save-${name=="cover"?0:int.parse(name)}'));
      if(scroll.evaluate().isNotEmpty){
        final example=name=='cover'?find.byKey(const ValueKey('help-title-windows-save')):
          find.byKey(ValueKey('help-example-windows-save-${int.parse(name)-1}'));
        final target=name=='3'||name=='4'?find.descendant(of:example,matching:find.text(app.tr('Save to file'))):example;
        await tester.ensureVisible(target);await tester.pumpAndSettle();
      }
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/$code-$name.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    await capture('cover');
    for(int page=1;page<=4;page++){
      await f.visibleTap(tester,find.byKey(const ValueKey('help-next-slide')));
      final example=find.byKey(ValueKey('help-example-windows-save-${page-1}'));
      expect(example,findsOneWidget);
      expect(tester.takeException(),isNull,reason:'Windows first-save illustration $page must not throw');
      expect(find.text(app.tr(captions[page-1])),findsOneWidget);
      Finder inside(Finder child)=>find.descendant(of:example,matching:child);
      if(page==1)expect(inside(find.text(app.tr('Choose photo'))),findsOneWidget);
      if(page==2){
        expect(inside(find.text(app.tr('Done'))),findsOneWidget);
        expect(inside(find.text(app.tr('Skipper Balanced'))),findsOneWidget);
      }
      if(page>=3){
        expect(inside(find.text('PNG · 1200 × 1600')),findsOneWidget);
        expect(inside(find.text(app.tr('Save to file'))),findsOneWidget);
        expect(inside(find.byIcon(Icons.save_alt_rounded)),findsOneWidget);
        expect(inside(find.byIcon(Icons.nfc_outlined)),findsNothing);
        expect(inside(find.byIcon(Icons.bluetooth)),findsNothing);
        expect(inside(find.text(app.tr('Replace'))),page==3?findsOneWidget:findsNothing);
        final save=inside(find.text(app.tr('Save to file')));
        await tester.ensureVisible(save);await tester.pumpAndSettle();
        final scroller=find.byKey(PageStorageKey('help-slide-scroll-windows-save-$page'));
        expect(save.hitTestable(),findsNothing,reason:'The save example is read-only');
        expect(tester.getRect(scroller).contains(tester.getCenter(save)),isTrue,
          reason:'The example save control can be read at larger text sizes');
      }
      expect(inside(find.byType(FilledButton)).hitTestable(),findsNothing,
        reason:'Help illustrations must not execute save or edit');
      await capture('$page');
    }
    await f.readDetails(tester,app.tr('The original photo stays unchanged.'),title:app.tr('Save your first photo'));
    expect(f.calls.length,calls,reason:'The walkthrough must not invoke a native operation');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
