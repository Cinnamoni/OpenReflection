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
  final fixture=HelpFixture();
  const title='Star and Sakura patterns';
  const body='At Pattern size 16 and Strength 100%, Star Screen makes solid stars while Sakura Screen forms staggered blossoms on the same neutral sample.';
  // Exact native neutral fixture in GeometryCheck: mono level 176,
  // strength 100, size 16. Each sample shares a 48 × 112 crop.
  const star=[0x0000,0x0180,0x0180,0x0180,0x0380,0xffff,0x3ffc,0x1ff8,
    0x0ff0,0x07e0,0x07e0,0x0e70,0x0c30,0x0810,0x0000,0x0000];
  const sakura=[0x781e,0xfc3f,0xf81f,0xc003,0xc003,0x8001,0x0000,0x0000,
    0x0180,0x03c0,0x03c0,0x1db8,0x3ffc,0x1e78,0x0c30,0x07e0,
    0x0ff0,0x0e70,0x0e70,0x0000,0x0000,0x0000,0x0000,0x700e,
    0x700e,0xf00f,0xe007,0x300c];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    for(final desktop in code=='en'?[false,true]:[false]){
      testWidgets('Patterns Help shows a matched native Star and Sakura comparison ($code,$desktop)',(tester)async{
        if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
        addTearDown(()=>debugDefaultTargetPlatformOverride=null);
        fixture.viewport(tester,desktop?const Size(980,680):const Size(320,780),scale:2);
        app.selectAppLanguage(code);fixture.mockSettings(appearance:i.isEven?'Light':'Dark');
        final language=app.currentLanguage;
        await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
          builder:(_,child)=>Directionality(textDirection:language.rtl?TextDirection.rtl:TextDirection.ltr,child:child!),
          home:const app.Workspace(null,null)));
        await tester.pumpAndSettle();
        await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
        final calls=fixture.calls.length;
        await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Pattern controls and experimental finishes'));await tester.pumpAndSettle();
        await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-patterns')));
        final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-patterns')));
        expect(pager.childrenDelegate.estimatedChildCount,5);
        for(final (index,kind) in ['diffused','ordered','solid'].indexed){
          pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
          expect(find.byKey(ValueKey('help-art-$kind')),findsOneWidget);
        }
        pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
        final art=find.byKey(const ValueKey('help-art-pattern-comparison'));
        expect(art,findsOneWidget);
        final within=(Finder f)=>find.descendant(of:art,matching:f);
        for(final label in ['Star Screen','Sakura Screen','Strength','Pattern size']){
          expect(language.strings.containsKey(label),isTrue);
          expect(app.tr(body),contains(app.tr(label)));
        }
        expect(language.strings.containsKey(title),isTrue);expect(language.strings.containsKey(body),isTrue);
        expect(within(find.text(app.tr('Star Screen'))),findsOneWidget);
        expect(within(find.text(app.tr('Sakura Screen'))),findsOneWidget);
        expect(within(find.text('${app.tr("Pattern size")} · 16')),findsOneWidget);
        expect(within(find.text('${app.tr("Strength")} · 100%')),findsOneWidget);
        expect(tester.getTopLeft(within(find.byKey(const ValueKey('help-pattern-star')))).dy,
          tester.getTopLeft(within(find.byKey(const ValueKey('help-pattern-sakura')))).dy);
        final sizes=<Size>[];
        for(final (name,rows) in [('star',star),('sakura',sakura)]){
          final sample=within(find.byKey(ValueKey('help-pattern-$name')));
          expect(sample,findsOneWidget);await tester.ensureVisible(sample);await tester.pumpAndSettle();
          final size=tester.getSize(sample);sizes.add(size);
          expect(size.width/48,size.height/112);
          expect(size.width/48,anyOf(1,2));
          final boundary=tester.renderObject<RenderRepaintBoundary>(sample);
          await tester.runAsync(()async{
            final image=await boundary.toImage(pixelRatio:1);
            final pixels=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
            final scale=(size.width/48).round();
            int mismatches=0;
            for(int y=0;y<image.height;y++)for(int x=0;x<image.width;x++){
              final black=(rows[(y~/scale)%rows.length] & (1<<(15-(x~/scale)%16)))!=0;
              final pixel=pixels.getUint32(4*(y*image.width+x));
              if(pixel!=(black?0x000000ff:0xffffffff))mismatches++;
            }
            expect(mismatches,0,reason:'Every $name sample pixel must match the native fixture');
            image.dispose();
          });
        }
        expect(sizes[0],sizes[1]);
        if(code=='en'||code=='nb'){
          final dir=Platform.environment['HELP_PATTERN_CAPTURE'];
          if(dir!=null){
            await tester.ensureVisible(art);await tester.pumpAndSettle();
            final boundary=tester.renderObject<RenderRepaintBoundary>(art);
            await tester.runAsync(()async{
              final image=await boundary.toImage(pixelRatio:1);
              await File('$dir/$code-${desktop?"windows":"android"}.png').writeAsBytes(
                (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());image.dispose();
            });
          }
        }
        await fixture.readDetails(tester,app.tr(body),title:app.tr(title));
        expect(fixture.calls.length,calls);expect(tester.takeException(),isNull);
        await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
      });
    }
  }
}
