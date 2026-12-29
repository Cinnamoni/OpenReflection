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
  const homeBody='Favourites shows saved photos; Exported shows completed file saves if local copies are enabled. View all opens the full collection. Use the arrows to browse more photos.';
  const browse='In Manage, search with words from the title and album in any order. Common Latin accents are optional (cafe matches Café). Hold a shortened album name to see the full name. In Manage or View all for Favourites or Exported, scroll down to reveal Back to top in the toolbar.';
  const library='Tap the Library heading on Home to open the combined Recent, Favourites and Exported library. Use Sort and filter or search by photo or album. Manage and View all open the same Library, with All projects showing every working copy.';
  const warning='Deleting a project removes its saved edits and working copy, not your original photo or exported PNG. Uninstalling or clearing app storage can erase local projects.';
  const androidHome='Favourites shows saved frame-ready photos; Sent shows completed transfers if local copies are enabled. View all opens the full collection. Swipe the horizontal galleries or use the arrows if shown.';
  const androidLibrary='Tap the Library heading on Home to open the combined Recent, Favourites and Sent library. Use Sort and filter or search by photo or album. Manage and View all open the same Library, with All projects showing every working copy.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows Home and Projects Help teach actual exported history ($code)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final wide=i.isEven;
    f.viewport(tester,wide?const Size(980,660):const Size(360,620),scale:wide?1:2);
    app.selectAppLanguage(code);app.appearance.value=wide?'Light':'Dark';
    addTearDown(()=>app.selectAppLanguage('en'));
    f.mockSettings(appearance:wide?'Light':'Dark');
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(wide?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length,search=find.byKey(const ValueKey('help-search'));
    Future<void> open(String id,String query)async{
      await tester.enterText(search,query);await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(ValueKey('help-guide-$id')));
    }
    Future<Finder> page(String id,int i)async{
      final pager=tester.widget<PageView>(find.byKey(ValueKey('help-scenes-$id')));
      pager.controller!.jumpToPage(i+1);await tester.pumpAndSettle();
      final example=find.byKey(ValueKey('help-example-$id-$i'));expect(example,findsOneWidget);
      return example;
    }
    Future<void> capture(Finder example,String phase)async{
      final dir=Platform.environment['OPENREFLECTION_WINDOWS_LIBRARY_HELP_CAPTURE'];
      if(dir==null||!['en','nb'].contains(code))return;
      await tester.ensureVisible(example);await tester.pumpAndSettle();
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/$code-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    await open('home',app.tr('Find your way around Home'));
    final home=await page('home',2);
    final exported=find.descendant(of:home,matching:find.byKey(const ValueKey('home-sent')));
    expect(exported,findsOneWidget);
    expect(tester.widget<Semantics>(exported).properties.selected,isTrue,
      reason:'Use the actual Exported shelf in the Windows Home illustration');
    expect(find.descendant(of:home,matching:find.text(app.tr('Exported'))),findsOneWidget);
    await capture(home,'home');
    await f.readDetails(tester,app.tr(homeBody),title:app.tr('Switch library tabs'));
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    if(search.evaluate().isEmpty)await tester.scrollUntilVisible(search,-140,scrollable:find.byType(Scrollable).first);
    await tester.ensureVisible(search);await tester.pumpAndSettle();
    await open('projects',app.tr('Projects, albums and favourites'));
    final examples=await page('projects',3);
    expect(find.descendant(of:examples,matching:find.text(app.tr('Exported'))),findsOneWidget);
    await capture(examples,'library');
    final trash=await page('projects',6);
    expect(find.descendant(of:trash,matching:find.textContaining(app.tr('Exported'))),findsOneWidget);
    expect(find.descendant(of:trash,matching:find.text(app.tr('Restore'))),findsOneWidget);
    await f.readDetails(tester,app.tr(browse),title:app.tr('Browse large libraries'));
    await f.readDetails(tester,app.tr(library),title:app.tr('Library'));
    await f.readDetails(tester,app.tr(warning));
    if(code!='en')for(final body in [homeBody,browse,library,warning]){
      expect(app.tr(body),isNot(body));
    }
    expect(f.calls.length,calls);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Windows exact Help title precedes related body matches without changing chapter order',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.viewport(tester,const Size(360,620),scale:2);
    await f.openSettings(tester,nb:true);
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final search=find.byKey(const ValueKey('help-search'));
    await tester.enterText(search,app.tr('Favourites and exported photos'));await tester.pumpAndSettle();
    final exact=find.byKey(const ValueKey('help-guide-saved'));
    expect(exact,findsOneWidget,reason:'The full guide title ranks ahead of related Home content');
    await f.visibleTap(tester,exact);
    expect(find.byKey(const ValueKey('help-title-saved')),findsOneWidget);
    // The original chapter's previous and next navigation remains intact.
    expect(find.byTooltip(app.tr('Previous guide')),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    final related=find.byKey(const ValueKey('help-guide-home'));
    if(related.evaluate().isEmpty)await tester.scrollUntilVisible(related,140,scrollable:find.byType(Scrollable).first);
    expect(related,findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Android Home and Projects still use the physical Sent workflow',(tester)async{
    f.viewport(tester,const Size(390,844));await f.openSettings(tester);
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final search=find.byKey(const ValueKey('help-search'));
    await tester.enterText(search,'Find your way around Home');await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-home')));
    await f.readDetails(tester,androidHome,title:'Switch library tabs');
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    if(search.evaluate().isEmpty)await tester.scrollUntilVisible(search,-140,scrollable:find.byType(Scrollable).first);
    await tester.ensureVisible(search);await tester.pumpAndSettle();
    await tester.enterText(search,'Projects, albums and favourites');await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-projects')));
    await f.readDetails(tester,androidLibrary,title:'Library');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
