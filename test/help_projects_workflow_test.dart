// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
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
      app.selectAppLanguage(code);fixture.mockSettings();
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
      expect(pager.childrenDelegate.estimatedChildCount,7);
      final images=<List<int>>[];
      for(final (index,kind) in ['projects-recent','projects-manage','projects-favourite','library-unified','library-actions','library-recovery'].indexed){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        if(index>=2)expect(find.text(app.tr([body,unified,actions,recovery][index-2])),findsWidgets);
        expect(tester.takeException(),isNull);
        if(code=='en'||code=='nb'){
          final painter=tester.widget<CustomPaint>(art).painter!;
          final bytes=await tester.runAsync(()async{
            final recorder=ui.PictureRecorder();
            painter.paint(Canvas(recorder),const Size(132,166));
            final picture=recorder.endRecording();
            final image=await picture.toImage(132,166);
            final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
              await File('$dir/$code-$kind.png').writeAsBytes(png);
            }
            image.dispose();picture.dispose();return png;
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
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-contents')),
        scrollable:find.descendant(of:find.byKey(const ValueKey('help-document-scroll')),matching:find.byType(Scrollable)).first);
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
      expect(find.text(app.tr(keep)),findsWidgets);
      if(code=='en'||code=='nb'){
        final painter=tester.widget<CustomPaint>(art).painter!;
        final bytes=await tester.runAsync(()async{
          final recorder=ui.PictureRecorder();
          painter.paint(Canvas(recorder),const Size(132,166));
          final picture=recorder.endRecording();
          final image=await picture.toImage(132,166);
          final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
          if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
            await File('$dir/$code-transfer-keep.png').writeAsBytes(png);
          }
          image.dispose();picture.dispose();return png;
        });
        for(final image in images)expect(bytes,isNot(equals(image)));
      }
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-contents')),
        scrollable:find.descendant(of:find.byKey(const ValueKey('help-document-scroll')),matching:find.byType(Scrollable)).first);
      tester.state<ScrollableState>(find.descendant(of:find.byKey(const PageStorageKey('settings-help')),matching:find.byType(Scrollable)).first).position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-search')),findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Saved photos: Favourites and Sent'));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-saved')));
      final saved=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-saved')));
      saved.controller!.jumpToPage(1);await tester.pumpAndSettle();
      expect(find.text(app.tr(linked)),findsWidgets);
      saved.controller!.jumpToPage(3);await tester.pumpAndSettle();
      expect(find.text(app.tr(sent)),findsWidgets);
      expect(tester.takeException(),isNull);
      expect(fixture.calls.length,calls);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
