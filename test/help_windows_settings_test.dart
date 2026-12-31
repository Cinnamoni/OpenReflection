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
  const startup='In Settings › Editor & rendering › Animations, turn off Startup animation to skip the intro on your next launch. Other animations and rendering quality are unchanged. System reduced motion still applies.';
  const opening='Open Tools › Settings (Ctrl+Comma). Appearance › Theme offers Light, Dark and OLED. Windows appearance controls window style and density; High contrast increases text and control separation.';
  const cpu='Limits parallel render work, including the caller. Power saving may use fewer threads. Serial dithering and other app tasks are unchanged.';
  const cache='Limit cached decoded images; visible previews and rendering quality are unchanged.';
  const cpuLabels=['Automatic','1 render thread','2 render threads','3 render threads','4 render threads'];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows Help illustrates CPU and image cache preferences ($code)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.viewport(tester,const Size(760,540),scale:1.5);
    app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
    addTearDown(()=>app.selectAppLanguage('en'));
    f.mockSettings(appearance:app.appearance.value);
    for(final label in [opening,cpu,cache,startup,'Startup animation','Windows appearance','Desktop CPU utilisation',
      'Effective render thread limit','Image cache budget',...cpuLabels]){
      expect(app.currentLanguage.strings.containsKey(label),isTrue,reason:'Missing localized label: $label');
    }
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final reads=f.calls.length;
    await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Image cache budget'));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-settings')));
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-settings')));
    expect(pager.childrenDelegate.estimatedChildCount,7);
    pager.controller!.jumpToPage(1);await tester.pumpAndSettle();
    final themes=find.byKey(const ValueKey('help-example-settings-0'));
    expect(find.descendant(of:themes,matching:find.text(app.tr('System'))),findsNothing);
    pager.controller!.jumpToPage(2);await tester.pumpAndSettle();
    final appearance=find.byKey(const ValueKey('help-example-settings-1'));
    expect(find.descendant(of:appearance,matching:find.text(app.tr('Windows appearance'))),findsOneWidget);
    expect(find.descendant(of:appearance,matching:find.text(app.tr('Prefer Android Photo Picker'))),findsNothing);
    pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
    final animation=find.byKey(const ValueKey('help-example-settings-3'));
    final startupSwitch=find.descendant(of:animation,matching:find.byType(SwitchListTile));
    expect(startupSwitch,findsOneWidget);
    final startupTile=tester.widget<SwitchListTile>(startupSwitch);
    expect((startupTile.title as Text).data,app.tr('Startup animation'));
    expect(startupTile.value,isTrue);
    expect(startupSwitch.hitTestable(),findsNothing);
    final captures=<List<int>>[];
    for(final (index,labels,values,selected,group) in [
      (4,cpuLabels,[0,1,2,3,4],0,'Desktop CPU utilisation'),
      (5,[for(final mib in app.desktopCacheBudgets)'$mib MiB'],[16,32,64,128,256,512,1024,2048,4096],512,'Image cache budget'),
    ]){
      pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
      final example=find.byKey(ValueKey('help-example-settings-$index'));
      final Finder rows;
      if(index==4){
        rows=find.descendant(of:example,matching:find.byWidgetPredicate((w)=>w is RadioListTile<int>));
        final items=tester.widgetList<RadioListTile<int>>(rows).toList();
        expect(items.map((w)=>w.value),values);expect(items.map((w)=>w.groupValue).toSet(),{selected});
        expect(items.map((w)=>(w.title as Text).data),labels.map(app.tr));
        expect(find.descendant(of:example,matching:find.text(app.tr('Effective render thread limit'))),findsOneWidget);
      }else{
        rows=find.descendant(of:example,matching:find.byWidgetPredicate((w)=>w is DropdownButton<int>));
        final menus=tester.widgetList<DropdownButton<int>>(rows).toList();
        expect(menus,hasLength(2));
        expect(menus[0].items!.map((e)=>e.value),app.desktopDiskBudgets);
        expect(menus[0].value,32);
        expect(menus[1].items!.map((e)=>e.value),values);
        expect(menus[1].items!.map((e)=>(e.child as Text).data),labels);
        expect(menus[1].value,selected);
      }
      expect(find.descendant(of:example,matching:find.text(app.tr(group))),findsWidgets);
      expect(rows.hitTestable(),findsNothing);
      expect(find.ancestor(of:rows.first,matching:find.byType(IgnorePointer)).evaluate().any((e)=>(e.widget as IgnorePointer).ignoring),isTrue);
      if(code=='en'||code=='nb'){
        await tester.ensureVisible(example);await tester.pumpAndSettle();
        final art=find.ancestor(of:example,matching:find.byType(RepaintBoundary)).first;
        final boundary=tester.renderObject<RenderRepaintBoundary>(art);
        final bytes=await tester.runAsync(()async{
          final image=await boundary.toImage();
          try{final data=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir)File('$dir/windows-settings-$code-$index.png').writeAsBytesSync(data);
            return data;
          }finally{image.dispose();}
        });
        captures.add(bytes!);
      }
      expect(tester.takeException(),isNull);
    }
    if(captures.isNotEmpty)expect(captures[0],isNot(equals(captures[1])));
    await f.readDetails(tester,app.tr(opening));
    await f.readDetails(tester,app.tr(cpu));
    await f.readDetails(tester,app.tr(cache));
    await f.readDetails(tester,app.tr(startup),title:app.tr('Startup animation'));
    expect(f.calls.length,reads,reason:'Offline read-only examples');
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
