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
  const title='Projects, albums and favourites';
  const body='A heart marks a favourite project. Use the Favourites filter in Manage to find it. Hold a project in Manage to select for deletion, then tap other projects; the delete action asks for confirmation.';
  const unified='Tap the Library heading on Home to open the combined Recent, Favourites and Sent library. Use Sort and filter or search by photo or album. Recent › Manage and View all still open the separate collections.';
  const actions='Tap an item for actions. Hold an item to select several, then tap Actions. Compare two to four photos, export a ZIP or set an album. Edit is available when an editable project exists.';
  const recovery='Settings › Photo library › Auto-delete old projects is off by default. When enabled, saving or duplicating a project can move older non-favourites to Recently deleted. Tap the trash icon in Library, select an item and Restore within seven days. Empty trash removes it permanently.';
  const keep='After a successful send from the editor, Add to Favorites saves the frame-ready image and protects its linked editable project. Save as Profile stores the look, not the photo, crop or local masks. Select the named look later or set it as Default profile.';
  const linked='Use Save to Favourites when reviewing an image. A rendered favourite linked to an editable project also protects that project from automatic cleanup. Older standalone favourites remain separate.';
  const sent='Settings › Photo library › Keep sent photos keeps local copies of successful sends. Sent history limit defaults to 24; older entries move to Recently deleted when a new saved transfer exceeds the limit. Sharing via another app does not create a Sent entry.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Projects Help distinguishes Recent, Manage and favourites ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);app.appearance.value=i.isEven?"Light":"Dark";
      fixture.mockSettings(appearance:app.appearance.value);
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      for(final message in [body,unified,actions,recovery,keep,linked,sent])expect(language.strings.containsKey(message),isTrue);
      for(final (phrase,labels) in [(unified,['Library','Recent','Favourites','Sent','Sort and filter','Manage','View all']),
        (actions,['Actions','Edit']),(recovery,['Auto-delete old projects','Recently deleted','Restore','Empty trash']),
        (keep,['Add to Favorites','Save as Profile','Default profile']),(linked,['Save to Favourites']),
        (sent,['Keep sent photos','Sent history limit','Recently deleted'])]){
        for(final label in labels)expect(app.tr(phrase),contains(app.tr(label)),reason:'$code: $label');
      }
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-projects')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-projects')));
      expect(pager.childrenDelegate.estimatedChildCount,8);
      final images=<List<int>>[];
      for(final (index,kind) in ['projects-recent','projects-manage','projects-favourite','library-unified','library-actions','library-compare','library-recovery'].indexed){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        if(kind=='library-unified'){
          for(final icon in [Icons.favorite,Icons.hourglass_top,Icons.favorite_border]){
            expect(find.descendant(of:art,matching:find.byIcon(icon)),findsOneWidget);
          }
        }
        if(kind=='library-actions'){
          final dock=find.descendant(of:art,matching:find.byKey(const ValueKey('library-selection-dock-motion')));
          expect(dock,findsOneWidget);
          expect(tester.widget<Transform>(dock).transform.storage[13],0);
          for(final glyph in [Icons.favorite_border,Icons.delete_outline]){
            expect(find.descendant(of:dock,matching:find.byIcon(glyph)),findsOneWidget);
          }
          expect(find.descendant(of:dock,matching:find.widgetWithText(FilledButton,app.tr('Actions'))),findsOneWidget);
          expect(find.descendant(of:art,matching:find.text(app.trFormat('{count} selected',{'count':2}))),findsOneWidget);
          expect(find.descendant(of:art,matching:find.byIcon(Icons.check_circle)),findsNWidgets(2));
          for(final el in find.descendant(of:art,matching:find.byIcon(Icons.check_circle)).evaluate()){
            expect((el.widget as Icon).color,Colors.white);
          }
          expect(find.ancestor(of:dock,matching:find.byType(IgnorePointer)).evaluate().any(
            (e)=>(e.widget as IgnorePointer).ignoring),isTrue);
        }
        if(kind=='library-compare'){
          expect(find.descendant(of:art,matching:find.widgetWithText(ChoiceChip,'A')),findsOneWidget);
          expect(find.descendant(of:art,matching:find.widgetWithText(ChoiceChip,'B')),findsOneWidget);
          expect(find.descendant(of:art,matching:find.byKey(const ValueKey('library-difference-Brightness'))),findsOneWidget);
          expect(find.descendant(of:art,matching:find.widgetWithText(FilledButton,'${app.tr('Send')} A')).hitTestable(),findsNothing);
        }
        if(kind=='library-recovery'){
          // Recovery tiles identify deleted records by collection/title;
          // unlike the ordinary Library, their artwork is not displayed.
          expect(find.descendant(of:art,matching:find.text(app.tr('Projects')+'\n'+app.tr('Seascape'))),findsOneWidget);
          expect(find.descendant(of:art,matching:find.text(app.tr('You can restore these items for seven days.'))),findsOneWidget);
          expect(find.descendant(of:art,matching:find.byIcon(Icons.restore)),findsOneWidget);
          expect(find.descendant(of:art,matching:find.byIcon(Icons.check_circle)),findsNothing);
          final caption=find.byWidgetPredicate((w)=>w is Text&&w.data!=null&&
            w.data!.contains(app.tr('Library'))&&w.data!.contains(app.tr('Restore'))&&
            !w.data!.contains(app.tr('Auto-delete old projects')));
          expect(caption,findsOneWidget,reason:'The compact slide should describe the pictured recovery action');
          expect(find.text(app.tr(recovery)),findsNothing);
        }
        if(index>=2)await fixture.readDetails(tester,app.tr([body,unified,actions,actions,recovery][index-2]));
        expect(tester.takeException(),isNull);
        if(code=='en'||code=='nb'){
          await tester.ensureVisible(art);await tester.pumpAndSettle();
          final boundary=tester.renderObject<RenderRepaintBoundary>(art);
          final bytes=await tester.runAsync(()async{
            final image=await boundary.toImage(pixelRatio:1);
            final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
              await File('$dir/$code-$kind.png').writeAsBytes(png);
            }
            image.dispose();return png;
          });
          images.add(bytes!);
        }
      }
      if(images.isNotEmpty){
        expect(images[0],isNot(equals(images[1])));
        expect(images[1],isNot(equals(images[2])));
        expect(images[0],isNot(equals(images[2])));
        for(int i=0;i<images.length;i++)for(int j=0;j<i;j++)expect(images[i],isNot(equals(images[j])));
      }
      await tester.pageBack();await tester.pumpAndSettle();
      final list=find.byKey(const PageStorageKey('settings-help'));
      final position=tester.state<ScrollableState>(find.descendant(of:list,matching:find.byType(Scrollable)).first).position;
      position.jumpTo(0);await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-search')),findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Send and refresh the frame'));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-transfer')));
      final transfer=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-transfer')));
      expect(transfer.childrenDelegate.estimatedChildCount,6);
      transfer.controller!.jumpToPage(5);await tester.pumpAndSettle();
      final art=find.byKey(const ValueKey('help-art-transfer-keep'));
      expect(art,findsOneWidget);
      await fixture.readDetails(tester,app.tr(keep));
      if(code=='en'||code=='nb'){
        await tester.ensureVisible(art);await tester.pumpAndSettle();
          final boundary=tester.renderObject<RenderRepaintBoundary>(art);
        final bytes=await tester.runAsync(()async{
            final image=await boundary.toImage(pixelRatio:1);
          final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
          if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
            await File('$dir/$code-transfer-keep.png').writeAsBytes(png);
          }
          image.dispose();return png;
        });
        for(final image in images)expect(bytes,isNot(equals(image)));
      }
      await tester.pageBack();await tester.pumpAndSettle();
      tester.state<ScrollableState>(find.descendant(of:find.byKey(const PageStorageKey('settings-help')),matching:find.byType(Scrollable)).first).position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-search')),findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Saved photos: Favourites and Sent'));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-saved')));
      final saved=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-saved')));
      saved.controller!.jumpToPage(1);await tester.pumpAndSettle();
      await fixture.readDetails(tester,app.tr(linked));
      saved.controller!.jumpToPage(3);await tester.pumpAndSettle();
      // The sent-copy example now illustrates the actual linked proof
      // viewer and its return-to-fit action, not only the collection grid.
      final proofReset=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==app.tr('Reset zoom'));
      expect(proofReset,findsOneWidget);
      expect(find.byIcon(Icons.fit_screen_outlined),findsOneWidget);
      expect(find.ancestor(of:proofReset,matching:find.byType(IgnorePointer)).evaluate().any(
        (e)=>(e.widget as IgnorePointer).ignoring),isTrue);
      expect(find.ancestor(of:find.text(app.tr('Edit')),matching:find.byWidgetPredicate((w)=>w is OutlinedButton)),findsOneWidget);
      expect(find.ancestor(of:find.text(app.tr('Send')),matching:find.byWidgetPredicate((w)=>w is FilledButton)),findsOneWidget);
      await fixture.readDetails(tester,app.tr(sent));
      expect(tester.takeException(),isNull);
      expect(fixture.calls.length,calls);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
