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
  const title='Back up and restore workspace';
  const summary='Keep a separate copy of your projects and preferences.';
  const warning='A backup cannot recover edits made after it was saved. Keep your original files.';
  const bodies=[
    'Open Tools › Settings › Photo library › Back up workspace. Select the groups to include, including Saved collages for editable boards. Continue and save the ZIP in a safe location. The archive is not encrypted.',
    'Choose Restore workspace and select the groups you need. For media only, leave LUT and Settings unchecked. Continue and select your own backup ZIP. Existing files or conflicting settings stop the restore. Restart after a successful restore.',
  ];
  const labels=[['Back up workspace','This unencrypted ZIP contains private images, projects and settings. Store it securely.','Saved collages','Cancel','Continue'],
    ['Restore workspace','Only open your own backups. Existing files or conflicting settings stop the restore.','Projects','Favourites','Sent photos','Saved collages','LUT','Settings','Cancel','Continue']];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows backup Help is localized and read-only ($code)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.viewport(tester,const Size(760,540),scale:1.5);
    app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
    app.appearance.value=i.isEven?'Light':'Dark';f.mockSettings(appearance:app.appearance.value);
    for(final phrase in [title,summary,warning,...bodies,...labels.expand((row)=>row)]){
      expect(app.currentLanguage.strings.containsKey(phrase),isTrue,reason:'Missing translation: $phrase');
    }
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length;
    await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Restore workspace'));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-windows-backup')));
    expect(find.text(app.tr(summary)),findsOneWidget);expect(find.text(app.tr(warning)),findsOneWidget);
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-windows-backup')));
    expect(pager.childrenDelegate.estimatedChildCount,3);
    final captures=<List<int>>[];
    for(int stage=0;stage<2;stage++){
      pager.controller!.jumpToPage(stage+1);await tester.pumpAndSettle();
      final example=find.byKey(ValueKey('help-example-windows-backup-$stage'));
      expect(example,findsOneWidget);
      for(final label in labels[stage]){
        final text=find.descendant(of:example,matching:find.text(app.tr(label)));
        expect(text,findsWidgets,reason:'Current UI label: $label');
      }
      final checks=find.descendant(of:example,matching:find.byType(CheckboxListTile));
      expect(checks,findsNWidgets(6));
      {
        final items=tester.widgetList<CheckboxListTile>(checks).toList();
        expect(items.map((x)=>x.value),[true,true,true,true,stage==0,stage==0]);
      }
      expect(checks.hitTestable(),findsNothing);
      expect(find.descendant(of:example,matching:find.byType(FilledButton)).hitTestable(),findsNothing);
      expect(find.ancestor(of:example,matching:find.byType(IgnorePointer)).evaluate().any((e)=>(e.widget as IgnorePointer).ignoring),isTrue);
      if(code=='en'||code=='nb'){
        await tester.ensureVisible(example);await tester.pumpAndSettle();
        final art=find.ancestor(of:example,matching:find.byType(RepaintBoundary)).first;
        final boundary=tester.renderObject<RenderRepaintBoundary>(art);
        final bytes=await tester.runAsync(()async{
          final image=await boundary.toImage();
          try{final data=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir)File('$dir/windows-backup-$code-$stage.png').writeAsBytesSync(data);
            return data;
          }finally{image.dispose();}
        });
        captures.add(bytes!);
      }
      expect(tester.takeException(),isNull);
    }
    if(captures.isNotEmpty)expect(captures[0],isNot(equals(captures[1])));
    for(final body in bodies)await f.readDetails(tester,app.tr(body));
    expect(f.calls.length,calls,reason:'Help must not create/restore archives or change settings');
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Android Help retains its existing catalogue',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.viewport(tester,const Size(390,844));await f.openSettings(tester);
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    await tester.enterText(find.byKey(const ValueKey('help-search')),title);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-windows-backup')),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });

  testWidgets('Actual restore checklist labels match the guide without changing archive group IDs',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.viewport(tester,const Size(900,700));
    app.selectAppLanguage('ja');addTearDown(()=>app.selectAppLanguage('en'));
    f.mockSettings();
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null,initialCategory:'library',homeLibrary:true)));
    await tester.pumpAndSettle();
    Future<void> tapDialog(Finder target)async{
      await tester.ensureVisible(target);await tester.pump();
      await tester.tap(target);await tester.pump();
      await tester.pump(const Duration(milliseconds:350));
    }
    await tapDialog(find.text(app.tr('Restore workspace')));
    final checks=find.byType(CheckboxListTile);
    expect(checks,findsNWidgets(6));
    final titles=tester.widgetList<CheckboxListTile>(checks).map((w)=>(w.title as Text).data).toList();
    expect(titles,['Projects','Favourites','Sent photos','Saved collages','LUT','Settings'].map(app.tr).toList());
    expect(titles.first,isNot(app.tr('projects')),reason:'Japanese count suffix is not a group name');
    for(final label in ['LUT','Settings'])await tapDialog(find.widgetWithText(CheckboxListTile,app.tr(label)));
    await tapDialog(find.widgetWithText(FilledButton,app.tr('Continue')));await tester.pumpAndSettle();
    final request=f.calls.where((c)=>c.method=='workspaceRestore').single;
    expect(request.arguments,['projects','favourites','sent','collages']);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });

}
