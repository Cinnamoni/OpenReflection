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
  const title="Variations and stacks";
  const summary="Group library images without losing individual edits.";
  const bodies=["Tap a grouped image, then choose a version in Variations. You can preview, edit or delete each version separately. Edits of the same original file are grouped automatically.","Drag one image onto another, or select several and choose Actions › Stack images. Tap the stack to expand it.","Use Remove from stack or Unstack in Actions. Clear search and filters, and leave Smart collections to see your stacks."];
  const tip="Stacks are local to each device and collection. Grouping does not merge or delete saved projects.";
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi','en-US'].indexed)
    testWidgets('Variations and stacks help explains the separate group actions ($code)',(tester)async{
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
      for(final phrase in [title,summary,tip,...bodies]){
        expect(app.currentLanguage.strings.containsKey(phrase),isTrue,reason:code);
        if(code!='en'&&code!='en-US')expect(app.tr(phrase),isNot(phrase));
      }
      for(final (body,labels) in [(bodies[0],['Variations']),
        (bodies[1],['Actions','Stack images']),(bodies[2],['Remove from stack','Unstack','Smart collections'])]){
        for(final label in labels)expect(app.tr(body),contains(app.tr(label)),reason:'$code: $label');
      }
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-library-groups')));
      expect(find.byKey(const ValueKey('help-title-library-groups')),findsOneWidget);
      expect(find.text(app.tr(summary)),findsOneWidget);
      expect(find.text(app.tr(tip)),findsNothing,reason:'Non-warning tips belong in the full article');
      final kinds=['library-variations','library-stacking','library-stack-expanded'];
      final labels=[['Variations'],['Actions','Stack images'],['Remove from stack','Unstack']];
      final images=<List<int>>[];
      for(int panel=0;panel<3;panel++){
        await f.visibleTap(tester,find.byKey(const ValueKey('help-next-slide')));
        final example=find.byKey(ValueKey('help-example-library-groups-$panel'));
        expect(example,findsOneWidget);
        for(final label in labels[panel]){
          final control=find.descendant(of:example,matching:find.text(app.tr(label)));
          expect(control,findsWidgets);
          await tester.ensureVisible(control.first);await tester.pumpAndSettle();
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
          });
          images.add(bytes!);
        }
      }
      for(int a=0;a<images.length;a++)for(int b=0;b<a;b++)expect(images[a],isNot(equals(images[b])));
      for(final body in [...bodies,tip])await f.readDetails(tester,app.tr(body),title:app.tr(title));
      expect(f.calls.length,calls);expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
    });
}
