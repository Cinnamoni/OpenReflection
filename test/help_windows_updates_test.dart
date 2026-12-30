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
  const title='Software updates on Windows';
  const summary='Keep the installed or portable edition up to date.';
  const warning='If the update fails, reopen the app and check Software updates again.';
  const bodies=[
    'Open Tools › Settings › Software updates. Installer copies with automatic updates enabled check for stable releases on startup and daily. Check for updates also starts a manual check.',
    'When the download is ready, finish your edits and close OpenReflection normally. Setup installs the update after installed copies close. Turn off Automatic updates to cancel the pending installation.',
    'Portable ZIP copies update manually. Open the official stable release, verify SHA256SUMS, close OpenReflection and extract the entire ZIP to a new folder. For an installed copy, use the Windows x64 installer.',
    'ZIP copies normally share a workspace. Check Settings › Photo library › Desktop storage locations. If Portable mode active is shown, keep the old app folder until the new copy shows your projects and Favourites.',
  ];
  const labels=[['Software updates','Automatic updates','Installed version','No update check yet','Check for updates'],
    ['Software updates','Automatic updates','Ready to install on exit','Open official stable release'],
    ['Software updates','Latest stable Windows release','Windows x64 installer','Portable ZIP','Open official stable release'],
    ['Desktop storage locations','Workspace location','Cache location','Portable mode active','Close']];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows software update Help is localized and read-only ($code)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.viewport(tester,const Size(760,540),scale:1.5);
    app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
    app.appearance.value=i.isEven?'Light':'Dark';f.mockSettings(appearance:app.appearance.value);
    for(final phrase in [title,summary,warning,'Check daily and download stable updates. Installation starts when you close OpenReflection. Turn this off to cancel a pending installation.',...bodies,...labels.expand((row)=>row)]){
      expect(app.currentLanguage.strings.containsKey(phrase),isTrue,reason:'Missing translation: $phrase');
    }
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length;
    await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Automatic updates'));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-windows-updates')));
    expect(find.text(app.tr(summary)),findsOneWidget);expect(find.text(app.tr(warning)),findsOneWidget);
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-windows-updates')));
    expect(pager.childrenDelegate.estimatedChildCount,5);
    final captures=<List<int>>[];
    for(int stage=0;stage<4;stage++){
      pager.controller!.jumpToPage(stage+1);await tester.pumpAndSettle();
      final example=find.byKey(ValueKey('help-example-windows-updates-$stage'));
      expect(example,findsOneWidget);
      for(final label in labels[stage]){
        final text=find.descendant(of:example,matching:find.text(app.tr(label)));
        expect(text,findsWidgets,reason:'Current UI label: $label');
      }
      expect(find.descendant(of:example,matching:find.byType(ListTile)).hitTestable(),findsNothing);
      expect(find.descendant(of:example,matching:find.byType(FilledButton)).hitTestable(),findsNothing);
      expect(find.descendant(of:example,matching:find.byType(SwitchListTile)).hitTestable(),findsNothing);
      expect(find.descendant(of:example,matching:find.byType(OutlinedButton)).hitTestable(),findsNothing);
      expect(find.ancestor(of:example,matching:find.byType(IgnorePointer)).evaluate().any((e)=>(e.widget as IgnorePointer).ignoring),isTrue);
      if(code=='en'||code=='nb'){
        await tester.ensureVisible(example);await tester.pumpAndSettle();
        final art=find.ancestor(of:example,matching:find.byType(RepaintBoundary)).first;
        final boundary=tester.renderObject<RenderRepaintBoundary>(art);
        final bytes=await tester.runAsync(()async{
          final image=await boundary.toImage();
          try{final data=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir)File('$dir/windows-updates-$code-$stage.png').writeAsBytesSync(data);
            return data;
          }finally{image.dispose();}
        });
        captures.add(bytes!);
      }
      expect(tester.takeException(),isNull);
    }
    if(captures.isNotEmpty){expect(captures[0],isNot(equals(captures[1])));expect(captures[1],isNot(equals(captures[2])));expect(captures[2],isNot(equals(captures[3])));}
    for(final body in bodies)await f.readDetails(tester,app.tr(body));
    expect(f.calls.length,calls,reason:'Help must not check, install, or open a release');
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Android Help retains the original update guide',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.viewport(tester,const Size(390,844));await f.openSettings(tester);
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    await tester.enterText(find.byKey(const ValueKey('help-search')),title);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-windows-updates')),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
