// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  const title='Save and reuse looks';
  const save='In Profile/Looks options, open Saved looks and save the current look under a name. Settings › Saved looks also offers Save current look when a photo is open.';
  const apply='Open a different photo, then select a saved look from the editor or Settings. Check the preview and adjust the new image if needed. The look controls rendering settings; it does not carry over the original photograph or its crop.';
  const backup='Settings › Saved looks allows Import .orlook and Export .orlook for portable settings. Give a shared style a descriptive name. Import only looks from sources you trust.';
  const note='A look is a reusable recipe, not a copy of a picture or camera calibration. Export looks before reinstalling the app.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Saved looks Help shows the real name field, recipes and backup ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
      fixture.mockSettings(appearance:app.appearance.value);
      final direction=app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr;
      for(final text in [save,apply,backup,note,'Share or keep a backup','Preset name','Warm','Cool'])
        expect(app.currentLanguage.strings.containsKey(text),isTrue);
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-looks')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-looks')));
      expect(pager.childrenDelegate.estimatedChildCount,5);
      final captures=<List<int>>[];
      for(final index in [0,1,2,3]){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final example=find.byKey(ValueKey('help-example-looks-$index'));
        Finder inside(Finder child)=>find.descendant(of:example,matching:child);
        expect(example,findsOneWidget);
        switch(index){
          case 0:
            expect(inside(find.text(app.tr('Saved looks'))),findsOneWidget);
            expect(inside(find.text(app.tr('Save current look'))),findsNothing,
              reason:'The save action belongs to the next screen, not the editor options');
            break;
          case 1:
            final field=inside(find.byType(TextField));
            expect(field,findsOneWidget);
            final input=tester.widget<TextField>(field);
            expect(input.readOnly,isTrue);expect(input.autofocus,isFalse);
            expect(input.maxLength,40);expect(input.decoration!.hintText,app.tr('Preset name'));
            expect(inside(find.byType(AlertDialog)),findsOneWidget);
            expect(inside(find.widgetWithText(TextButton,app.tr('Save'))),findsOneWidget);
            expect(inside(find.widgetWithText(TextButton,app.tr('Cancel'))),findsOneWidget);
            expect(field.hitTestable(),findsNothing);
            break;
          case 2:
            expect(inside(find.text(app.tr('Looks'))),findsOneWidget);
            expect(inside(find.byTooltip(app.tr('Thumbnail size'))),findsOneWidget);
            expect(inside(find.text(app.tr('Save current look'))),findsOneWidget);
            final cards=inside(find.byWidgetPredicate((w)=>w.runtimeType.toString()=='_CatalogueListCard'));
            expect(cards,findsNWidgets(2));
            expect(inside(find.text(app.tr('Warm'))),findsOneWidget);
            expect(inside(find.text(app.tr('Cool'))),findsOneWidget);
            expect(inside(find.text(app.tr('Selected'))),findsOneWidget);
            expect(cards.hitTestable(),findsNothing);
            expect(inside(find.text(app.tr('Import .orlook'))),findsNothing);
            break;
          case 3:
            expect(inside(find.text(app.tr('Import .orlook'))),findsOneWidget);
            expect(inside(find.text(app.tr('Export .orlook'))),findsOneWidget);
            expect(find.text(app.tr('Share or keep a backup')),findsOneWidget);
            break;
        }
        if(code=='en'||code=='nb'){
          await tester.ensureVisible(example);await tester.pumpAndSettle();
          final art=find.ancestor(of:example,matching:find.byType(RepaintBoundary)).first;
          final bytes=await tester.runAsync(()async{
            final image=await tester.renderObject<RenderRepaintBoundary>(art).toImage();
            final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir)
              File('$dir/looks-$code-$index.png').writeAsBytesSync(png);
            image.dispose();return png;
          });
          captures.add(bytes!);
        }
        expect(tester.takeException(),isNull);
      }
      for(int i=0;i<captures.length;i++)for(int j=0;j<i;j++)
        expect(captures[i],isNot(equals(captures[j])),reason:'Each scene must illustrate its own step');
      for(final text in [save,apply,backup,note])await fixture.readDetails(tester,app.tr(text));
      expect(fixture.calls.length,calls,reason:'No Help example may query native rendering or save');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Windows Saved looks Help uses the real read-only desktop name form',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    fixture.viewport(tester,const Size(1280,900),scale:2);
    app.selectAppLanguage('en');fixture.mockSettings();
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null,initialCategory:'help')));
    await tester.pumpAndSettle();
    final calls=fixture.calls.length;
    await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
    await tester.pumpAndSettle();
    await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-looks')));
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-looks')));
    pager.controller!.jumpToPage(2);await tester.pumpAndSettle();
    final example=find.byKey(const ValueKey('help-example-looks-1'));
    Finder inside(Finder child)=>find.descendant(of:example,matching:child);
    final field=inside(find.byKey(const ValueKey('windows-look-name')));
    expect(tester.widget<TextField>(field).readOnly,isTrue);
    expect(tester.widget<TextField>(field).decoration!.labelText,app.tr('Preset name'));
    expect(inside(find.widgetWithText(FilledButton,app.tr('Save'))),findsOneWidget);
    expect(field.hitTestable(),findsNothing);
    expect(fixture.calls.length,calls);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });

}
