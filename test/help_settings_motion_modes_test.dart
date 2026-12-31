// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  const guideTitle='Appearance and performance';
  const themes='Settings › Appearance › Theme offers Light, Dark, OLED and System. System follows your phone’s light or dark theme; OLED uses black where supported.';
  const display='Use wallpaper colours where available, or Disable editing haptics to turn off editing vibrations. High contrast increases text and control separation. Prefer Android Photo Picker uses the system photo picker on supported devices; turn it off to use Files.';
  const placement='Settings › Appearance › Control placement offers Default, Left-handed controls and Right-handed controls. Choose the arrangement that is easiest to reach. Android’s text size and motion settings still apply.';
  const displayLabels=['Use wallpaper colours','Disable editing haptics','Prefer Android Photo Picker','High contrast'];
  const handLabels=['Default','Left-handed controls','Right-handed controls'];
  const article='Settings › Editor & rendering › Rendering budget controls preview detail and background work. Power saving uses lighter previews; Balanced adapts to latency; Performance favours larger previews. Animations are separate: Off, Minimal, Adaptive or Full.';
  const startup='In Settings › Editor & rendering › Animations, turn off Startup animation to skip the intro on your next launch. Other animations and rendering quality are unchanged. System reduced motion still applies.';
  const description='Independent of preview rendering quality.';
  const budget=['Power saving','Balanced','Performance'];
  const motion=['Off','Minimal','Adaptive','Full'];
  const budgetDetails=['Smaller drafts and no background suggestions','Adjust preview size to rendering speed','Larger previews when device conditions allow'];
  const motionDetails=['No custom motion effects','Smooth progress, fewer visual effects','Adjust animations to device and frame timing','All visual effects when accessibility permits'];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Help illustrates the independent rendering and animation settings ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
      fixture.mockSettings(appearance:app.appearance.value);
      final direction=app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr;
      for(final label in ['Animations','Startup animation',startup,description,...motion,...motionDetails,...budget,...budgetDetails,article,themes,display,placement,'System',...displayLabels,...handLabels,'Control placement']){
        expect(app.currentLanguage.strings.containsKey(label),isTrue,reason:'Missing existing localized UI label: $label');
      }
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(guideTitle));await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-settings')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-settings')));
      expect(pager.childrenDelegate.estimatedChildCount,6);
      final appearanceCaptures=<List<int>>[];
      for(final index in [0,1,4]){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final example=find.byKey(ValueKey('help-example-settings-$index'));
        Finder inside(Finder child)=>find.descendant(of:example,matching:child);
        expect(example,findsOneWidget);
        if(index==0){
          for(final label in ['Dark','Light','OLED','System'])expect(inside(find.text(app.tr(label))),findsOneWidget);
        }else if(index==1){
          final toggles=inside(find.byType(SwitchListTile));
          expect(tester.widgetList<SwitchListTile>(toggles).map((w)=>(w.title as Text).data),displayLabels.map(app.tr));
          expect(inside(find.text(app.tr('Turn off to use Files. Older devices always use Files.'))),findsOneWidget);
          expect(toggles.hitTestable(),findsNothing);
        }else{
          final radios=inside(find.byWidgetPredicate((w)=>w is RadioListTile<String>));
          final tiles=tester.widgetList<RadioListTile<String>>(radios).toList();
          expect(tiles.map((w)=>(w.title as Text).data),handLabels.map(app.tr));
          expect(tiles.map((w)=>w.value),['default','left','right']);
          expect(tiles.map((w)=>w.groupValue).toSet(),{'default'});
          expect(radios.hitTestable(),findsNothing);
        }
        expect(find.ancestor(of:example,matching:find.byType(IgnorePointer)).evaluate().any((e)=>(e.widget as IgnorePointer).ignoring),isTrue);
        if(code=='en'||code=='nb'){
          await tester.ensureVisible(example);await tester.pumpAndSettle();
          final boundary=tester.renderObject<RenderRepaintBoundary>(find.ancestor(of:example,matching:find.byType(RepaintBoundary)).first);
          final bytes=await tester.runAsync(()async{
            final image=await boundary.toImage();
            try{
              final data=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
              if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir)File('$dir/appearance-$code-$index.png').writeAsBytesSync(data);
              return data;
            }finally{image.dispose();}
          });
          appearanceCaptures.add(bytes!);
        }
        expect(tester.takeException(),isNull);
      }
      if(appearanceCaptures.isNotEmpty){
        expect(appearanceCaptures[0],isNot(equals(appearanceCaptures[1])));
        expect(appearanceCaptures[1],isNot(equals(appearanceCaptures[2])));
      }
      await fixture.readDetails(tester,app.tr(themes));
      await fixture.readDetails(tester,app.tr(display));
      await fixture.readDetails(tester,app.tr(placement));
      final captures=<List<int>>[];
      for(final (index,labels,details,selected) in [(2,budget,budgetDetails,'Balanced'),(3,motion,motionDetails,'Adaptive')]){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final example=find.byKey(ValueKey('help-example-settings-$index'));
        final rows=find.descendant(of:example,matching:find.byWidgetPredicate((w)=>w is RadioListTile<String>));
        final tiles=tester.widgetList<RadioListTile<String>>(rows).toList();
        expect(tiles.map((w)=>w.value),labels);
        expect(tiles.map((w)=>w.groupValue).toSet(),{selected});
        expect(tiles.map((w)=>(w.title as Text).data),labels.map(app.tr));
        expect(tiles.map((w)=>(w.subtitle as Text).data),details.map(app.tr));
        expect(find.descendant(of:example,matching:find.text(app.tr('Editor & rendering'))),findsOneWidget);
        expect(find.descendant(of:example,matching:find.text(app.tr(index==2?'Rendering budget':'Animations'))),findsOneWidget);
        expect(find.descendant(of:example,matching:find.text(app.tr(description))),index==3?findsOneWidget:findsNothing);
        if(index==3){
          final startupSwitch=find.descendant(of:example,matching:find.byType(SwitchListTile));
          expect(startupSwitch,findsOneWidget);
          final tile=tester.widget<SwitchListTile>(startupSwitch);
          expect((tile.title as Text).data,app.tr('Startup animation'));
          expect(tile.value,isTrue);
          expect(startupSwitch.hitTestable(),findsNothing);
          final translated=app.tr(article);
          final endings=RegExp(r'[.!?](?=\s|$)|[。！？؟।]').allMatches(translated).toList();
          expect(endings.length,3);
          final caption=translated.substring(endings[1].end,endings[2].end).trim();
          expect(find.text(caption),findsOneWidget,reason:'Show the relevant existing localized animation sentence');
        }
        expect(rows.hitTestable(),findsNothing,reason:'Illustrated preferences must never change settings');
        expect(find.ancestor(of:rows.first,matching:find.byType(IgnorePointer)).evaluate().any(
          (e)=>(e.widget as IgnorePointer).ignoring),isTrue);
        if(code=='en'||code=='nb'){
          await tester.ensureVisible(example);await tester.pumpAndSettle();
          final art=find.ancestor(of:example,matching:find.byType(RepaintBoundary)).first;
          final boundary=tester.renderObject<RenderRepaintBoundary>(art);
          final bytes=await tester.runAsync(()async{
            final image=await boundary.toImage();
            try{
              final bytes=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
              if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir)
                File('$dir/settings-$code-$index.png').writeAsBytesSync(bytes);
              return bytes;
            }finally{image.dispose();}
          });
          captures.add(bytes!);
        }
        expect(tester.takeException(),isNull);
      }
      if(captures.isNotEmpty)expect(captures[0],isNot(equals(captures[1])),reason:'Separate distinct settings panels');
      await fixture.readDetails(tester,app.tr(article));
      await fixture.readDetails(tester,app.tr(startup),title:app.tr('Startup animation'));
      expect(fixture.calls.length,calls,reason:'Illustrations and steps are offline and read-only');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
