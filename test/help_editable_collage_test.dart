// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final f=HelpFixture();
  const title="Save and reopen collages";
  const summary="Keep the editable board separate from the finished picture.";
  const bodies=["Open Create collage on Home. Choose 2–12 pictures from your device or Library. In Tools, select Save collage, enter a name and choose Save.","Find Saved collages in collage Tools or Library › Project options. Save collage updates the same board, including its name; use Save as to keep both versions. Open in editor creates one combined picture that you can send or export, but it cannot reopen as an editable board."];
  const tip="Editable collages stay on this device. Back up workspace and Library sync do not include them. On Windows, even a portable workspace folder does not carry the editable boards.";
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi','en-US'].indexed)
    testWidgets('Editable collage Help distinguishes boards, finished exports and backups ($code)',(tester)async{
      final desktop=i.isEven;
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      f.viewport(tester,desktop?const Size(960,640):const Size(340,660),scale:desktop?1:2);
      app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
      final light=i.isOdd;app.appearance.value=light?'Light':'Dark';f.mockSettings(appearance:light?'Light':'Dark');
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(light?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=f.calls.length;
      for(final phrase in [title,summary,tip,'Save as',...bodies]){
        expect(app.currentLanguage.strings.containsKey(phrase),isTrue,reason:code);
        if(code!='en'&&code!='en-US')expect(app.tr(phrase),isNot(phrase));
      }
      for(final (body,labels) in [(bodies[0],['Create collage','Library','Tools','Save collage','Save']),
        (bodies[1],['Saved collages','Project options','Save collage','Save as','Open in editor']),
        (tip,['Back up workspace','Library sync'])])
        for(final label in labels)expect(app.tr(body),contains(app.tr(label)),reason:'$code: $label');
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-collage-boards')));
      expect(find.byKey(const ValueKey('help-title-collage-boards')),findsOneWidget);
      expect(find.text(app.tr(summary)),findsOneWidget);expect(find.text(app.tr(tip)),findsOneWidget);
      final kinds=['collage-board-save','collage-board-pick'];
      final images=<List<int>>[];
      for(int panel=0;panel<2;panel++){
        await f.visibleTap(tester,find.byKey(const ValueKey('help-next-slide')));
        final example=find.byKey(ValueKey('help-example-collage-boards-$panel'));
        expect(example,findsOneWidget);
        if(panel==0){
          expect(find.descendant(of:example,matching:find.text(app.tr('Save collage'))),findsOneWidget);
          expect(find.descendant(of:example,matching:find.byType(TextFormField)),findsOneWidget);
          expect(find.descendant(of:example,matching:find.widgetWithText(FilledButton,app.tr('Save'))),findsOneWidget);
        }else{
          expect(find.descendant(of:example,matching:find.text(app.tr('Saved collages'))),findsOneWidget);
          expect(find.descendant(of:example,matching:find.byType(ListTile)),findsNWidgets(2));
        }
        expect(find.descendant(of:example,matching:find.byType(FilledButton)).hitTestable(),findsNothing);
        expect(tester.takeException(),isNull);
        if(code=='en'||code=='nb'){
          final art=find.byKey(ValueKey('help-art-${kinds[panel]}'));
          await tester.ensureVisible(art);await tester.pumpAndSettle();
          final boundary=tester.renderObject<RenderRepaintBoundary>(art);
          final bytes=await tester.runAsync(()async{
            final image=await boundary.toImage(pixelRatio:1);
            final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            image.dispose();return png;
          });images.add(bytes!);
        }
      }
      if(images.isNotEmpty)expect(images[0],isNot(equals(images[1])));
      for(final body in [...bodies,tip])await f.readDetails(tester,app.tr(body),title:app.tr(title));
      expect(f.calls.length,calls);expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
    });
}
