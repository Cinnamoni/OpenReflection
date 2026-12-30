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
  const title='Desktop storage locations';
  const summary='Move or protect your local projects on Windows.';
  const warning='Keep your previous workspace until the new one opens with the projects you expect.';
  const bodies=[
    'Open Tools › Settings › Photo library › Desktop storage locations. Back up workspace creates a separate ZIP before moving projects.',
    'Choose a new destination and Apply on restart. The previous workspace stays intact. Choose cache folder changes only the cache. Enable portable mode copies the workspace beside the app and requires a writable application folder. Downloading the portable ZIP alone does not enable this mode.',
    'Cancel pending change if the destination is wrong. If interrupted writes need review, storage changes pause; existing files and recovery data are retained.',
  ];
  const labels=[['Workspace','Back up workspace','Desktop storage locations'],
    ['Workspace location','Cache location','Copy workspace to another folder','Choose cache folder','Enable portable mode'],
    ['Apply storage change on restart?','Apply on restart','Pending restart','Cancel pending change','Storage change paused until interrupted writes are reviewed.']];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows storage Help is localized and read-only ($code)',(tester)async{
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
    await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Enable portable mode'));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-windows-storage')));
    expect(find.text(app.tr(summary)),findsOneWidget);expect(find.text(app.tr(warning)),findsOneWidget);
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-windows-storage')));
    expect(pager.childrenDelegate.estimatedChildCount,4);
    final captures=<List<int>>[];
    for(int stage=0;stage<3;stage++){
      pager.controller!.jumpToPage(stage+1);await tester.pumpAndSettle();
      final example=find.byKey(ValueKey('help-example-windows-storage-$stage'));
      expect(example,findsOneWidget);
      for(final label in labels[stage]){
        final text=find.descendant(of:example,matching:find.text(app.tr(label)));
        expect(text,findsWidgets,reason:'Current UI label: $label');
      }
      expect(find.descendant(of:example,matching:find.byType(ListTile)).hitTestable(),findsNothing);
      expect(find.descendant(of:example,matching:find.byType(FilledButton)).hitTestable(),findsNothing);
      expect(find.ancestor(of:example,matching:find.byType(IgnorePointer)).evaluate().any((e)=>(e.widget as IgnorePointer).ignoring),isTrue);
      if(code=='en'||code=='nb'){
        await tester.ensureVisible(example);await tester.pumpAndSettle();
        final art=find.ancestor(of:example,matching:find.byType(RepaintBoundary)).first;
        final boundary=tester.renderObject<RenderRepaintBoundary>(art);
        final bytes=await tester.runAsync(()async{
          final image=await boundary.toImage();
          try{final data=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir)File('$dir/windows-storage-$code-$stage.png').writeAsBytesSync(data);
            return data;
          }finally{image.dispose();}
        });
        captures.add(bytes!);
      }
      expect(tester.takeException(),isNull);
    }
    if(captures.isNotEmpty){expect(captures[0],isNot(equals(captures[1])));expect(captures[1],isNot(equals(captures[2])));}
    for(final body in bodies)await f.readDetails(tester,app.tr(body));
    expect(f.calls.length,calls,reason:'Help must not move files or change settings');
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Android Help does not offer Windows-only storage actions',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.viewport(tester,const Size(390,844));await f.openSettings(tester);
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    await tester.enterText(find.byKey(const ValueKey('help-search')),title);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-windows-storage')),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
