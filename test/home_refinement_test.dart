// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixtures=HomeRefinementFixture();
  final mock=fixtures.mock;
  final size=fixtures.size;
  final calls=fixtures.calls;
  final png=fixtures.png;
  for(final mode in ['Dark','Light','OLED']){
  testWidgets('Home tap, label and contrast guidelines: $mode',(tester)async{
    final semantics=tester.ensureSemantics();
    try{
    size(tester,const Size(390,844));mock(mode:mode,count:20,savedCount:20);app.main();await tester.pumpAndSettle();
    await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester,meetsGuideline(textContrastGuideline));
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester,meetsGuideline(textContrastGuideline));
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester,meetsGuideline(textContrastGuideline));
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.longPress(find.text('OpenReflection'));await tester.pumpAndSettle();
    expect(find.text('Preview timing'),findsOneWidget);
    }finally{semantics.dispose();}
  });
  }
  testWidgets('Existing creation actions and two complete image cards are preserved',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    expect(find.text('Create'),findsOneWidget);expect(find.text('Choose photo'),findsOneWidget);
    expect(find.text('Create collage'),findsOneWidget);expect(find.text('Continue editing'),findsOneWidget);
    expect(find.byTooltip('Settings'),findsOneWidget);
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final images=find.descendant(of:gallery,matching:find.byType(Image));
    expect(images,findsNWidgets(2));
    for(final widget in tester.widgetList<Image>(images)){
      expect(widget.fit,BoxFit.contain);
    }
    final left=tester.getRect(images.first),right=tester.getRect(images.last);
    expect(left.left,lessThan(right.left));expect(right.right,lessThanOrEqualTo(390));
    // The small menu is over the artwork, with a full-sized hit target.
    final menus=find.descendant(of:gallery,matching:find.byType(PopupMenuButton<String>));
    expect(menus,findsNWidgets(2));
    expect(tester.getRect(menus.first).bottom,closeTo(left.bottom,1));
    expect(tester.getSize(menus.first).height,greaterThanOrEqualTo(48));
    expect(find.text('Sunflower study'),findsNothing);expect(find.text('Pastel kimono'),findsNothing);
    expect(find.byKey(const ValueKey('home-recent-range')),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Compact creation actions expose more artwork without reducing tap targets',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    final photo=find.byKey(const ValueKey('home-choose-photo'));
    final collage=find.byKey(const ValueKey('home-create-collage'));
    final a=tester.getRect(photo),b=tester.getRect(collage);
    expect(a.top,b.top);
    expect(a.height,greaterThanOrEqualTo(48));
    expect(a.height,lessThanOrEqualTo(104));
    expect(a.width,greaterThanOrEqualTo(48));expect(b.width,greaterThanOrEqualTo(48));
    final first=find.descendant(of:find.byKey(const ValueKey('home-project-gallery')),matching:find.byType(Image)).first;
    expect(tester.getTopLeft(first).dy,lessThan(440));
    final resume=find.byKey(const ValueKey('home-continue-project'));
    expect(resume.hitTestable(),findsOneWidget);
    expect(tester.widget<TextButton>(resume).onPressed,isNotNull);
    expect(tester.getSize(resume).height,greaterThanOrEqualTo(48));
    expect(tester.takeException(),isNull);
  });
  for(final (width,scale,mode) in [(360.0,1.0,'Dark'),(360.0,1.25,'Dark'),(320.0,1.8,'Light'),(390.0,1.0,'OLED')]){
    testWidgets('Library selector is one row at $width / $scale / $mode',(tester)async{
      size(tester,Size(width,780),scale:scale);mock(mode:mode,count:89);app.main();await tester.pumpAndSettle();
      final recent=find.byKey(const ValueKey('home-recent'));
      final favourites=find.byKey(const ValueKey('home-favourites'));
      final sent=find.byKey(const ValueKey('home-sent'));
      if(!recent.hitTestable().evaluate().isNotEmpty)await tester.scrollUntilVisible(recent,100);
      final a=tester.getRect(recent),b=tester.getRect(favourites),c=tester.getRect(sent);
      expect(a.top,b.top);expect(b.top,c.top);expect(a.bottom,b.bottom);expect(b.bottom,c.bottom);
      expect(a.right,b.left);expect(b.right,c.left);
      expect(a.height,greaterThanOrEqualTo(48));expect(a.width,greaterThanOrEqualTo(48));
      expect(b.width,greaterThanOrEqualTo(48));expect(c.width,greaterThanOrEqualTo(48));
      expect(find.text('Recent'),findsOneWidget);expect(find.text('Sent'),findsOneWidget);
      expect(tester.widget<Semantics>(recent).properties.label,'Recent projects');
      expect(tester.widget<Semantics>(sent).properties.label,'Sent photos');
      expect(tester.widget<Semantics>(recent).properties.selected,isTrue);
      if(c.right>width) {
        await tester.ensureVisible(sent);
        await tester.pumpAndSettle();
      }
      await tester.tap(sent);await tester.pumpAndSettle();
      expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
      expect(tester.takeException(),isNull);
    });
  }
  for(final (viewport,columns) in [(const Size(280,700),1),(const Size(360,800),2),
      (const Size(600,900),3),(const Size(800,1024),4)]){
    testWidgets('Complete artwork cards at ${viewport.width} logical pixels',(tester)async{
      size(tester,viewport);mock(count:20,savedCount:20);app.main();await tester.pumpAndSettle();
      final gallery=find.byKey(const ValueKey('home-project-gallery'));
      final range=find.byKey(const ValueKey('home-recent-range'));
      expect(tester.widget<Text>(range).data,'1–$columns / 20');
      final bounds=tester.getRect(gallery);
      final first=find.byKey(const ValueKey('home-open-project-a'));
      final last=find.byKey(ValueKey('home-open-project-${columns==1?'a':columns==2?'b':'p${columns-1}'}'));
      expect(tester.getRect(first).left,closeTo(bounds.left,.1));
      expect(tester.getRect(last).right,closeTo(bounds.right,.1));
      final label=tester.widget<Semantics>(first).properties;
      expect(label.label,'Sunflower study');expect(label.button,isTrue);expect(label.onTap,isNotNull);
      await tester.ensureVisible(find.byKey(const ValueKey('home-recent-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-recent-next')));await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'${columns+1}–${columns*2} / 20');
      final favourite=find.byKey(const ValueKey('home-favourites'));
      await tester.ensureVisible(favourite);await tester.pumpAndSettle();
      await tester.tap(favourite);await tester.pumpAndSettle();
      final savedRange=find.byKey(const ValueKey('home-saved-range'));
      expect(tester.widget<Text>(savedRange).data,'1–$columns / 20');
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Landscape puts creation beside artwork and leaves first image visible',(tester)async{
    size(tester,const Size(844,390));mock(count:20);app.main();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-landscape-layout')),findsOneWidget);
    final creation=tester.getRect(find.byKey(const ValueKey('home-choose-photo')));
    final gallery=tester.getRect(find.byKey(const ValueKey('home-project-gallery')));
    expect(creation.right,lessThan(gallery.left));
    expect(gallery.top,lessThan(250));
    expect(find.byKey(const ValueKey('home-open-project-a')).hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Recent reserves artwork space while the initial index is loading',(tester)async{
    final response=Completer<List<dynamic>?>();
    size(tester,const Size(390,844));mock(projectsResponse:response);
    app.main();await tester.pump();await tester.pump(const Duration(milliseconds:300));
    final loading=find.byKey(const ValueKey('home-project-loading'));
    expect(loading,findsOneWidget);expect(find.text('No recent projects'),findsNothing);
    final height=tester.getSize(loading).height;
    response.complete([['a',1700000000000,png],['b',1699990000000,png]]);
    await tester.pumpAndSettle();
    expect(loading,findsNothing);
    expect(tester.getSize(find.byKey(const ValueKey('home-project-gallery'))).height,height);
    expect(tester.takeException(),isNull);
  });
  for(final missing in [false,true]){
    testWidgets('Recent first-read failure is not an empty library (null: $missing)',(tester)async{
      size(tester,const Size(390,844));mock(failProjectListCall:1,nullProjectList:missing);
      app.main();await tester.pumpAndSettle();
      expect(find.text('Could not load projects'),findsOneWidget);
      expect(find.text('No recent projects'),findsNothing);
      await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-saved-gallery')),findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('home-recent')));await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
      expect(find.text('Could not load projects'),findsNothing);
      expect(find.text('2 projects'),findsOneWidget);
      expect(calls.where((c)=>c.method=='projects').length,2);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Failed refresh keeps old projects visible but disables edits until retry',(tester)async{
    size(tester,const Size(390,844));mock(count:20,failProjectListCall:2);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.text('Could not load projects'),findsOneWidget);
    expect(find.text('20 projects'),findsOneWidget);
    final open=find.byKey(const ValueKey('home-open-project-a'));
    expect(tester.widget<Semantics>(open).properties.enabled,isFalse);
    expect(tester.widget<TextButton>(find.byKey(const ValueKey('home-continue-project'))).onPressed,isNull);
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(open).properties.enabled,isTrue);
    expect(find.text('Could not load projects'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Cancelling the Android photo picker leaves Home unchanged and ready',(tester)async{
    size(tester,const Size(390,844));mock(photoPickFailure:'cancel');app.main();await tester.pumpAndSettle();
    final choose=find.byKey(const ValueKey('home-choose-photo'));
    await tester.tap(choose);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(find.text('Could not open photo'),findsNothing);
    expect(calls.where((c)=>c.method=='source'||c.method=='render'||c.method=='saveProject'),isEmpty);
    await tester.tap(choose);await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final failure in ['throw','null']){
    testWidgets('Photo picker failure offers one explicit retry ($failure)',(tester)async{
      size(tester,const Size(390,844));mock(photoPickFailure:failure);app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      expect(find.text('Could not open photo'),findsOneWidget);
      expect(calls.where((c)=>c.method=='source'||c.method=='render'||c.method=='saveProject'),isEmpty);
      await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
      expect(find.text('Done'),findsOneWidget);
      expect(calls.where((c)=>c.method=='pick').length,2);
      expect(tester.takeException(),isNull);
    });
  }
  for(final failure in ['throw','null','invalid']){
    testWidgets('Selected photo source can retry without reopening the system picker ($failure)',(tester)async{
      size(tester,const Size(390,844));mock(photoSourceFailure:failure);app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      expect(find.text('Could not open photo'),findsOneWidget);
      expect(find.text('Try loading the selected image again. Your library has not changed.'),findsOneWidget);
      expect(calls.where((c)=>c.method=='render'||c.method=='saveProject'),isEmpty);
      await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
      expect(find.text('Done'),findsOneWidget);
      expect(calls.where((c)=>c.method=='pick').length,1);
      expect(calls.where((c)=>c.method=='source').length,2);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Cancel failed source loading and keep existing working projects accessible',(tester)async{
    size(tester,const Size(390,844));mock(photoSourceFailure:'invalid');app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(find.text('2 projects'),findsOneWidget);
    expect(calls.where((c)=>c.method=='render'||c.method=='saveProject'),isEmpty);
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(calls.where((c)=>c.method=='openProject').last.arguments,'a');
    expect(tester.takeException(),isNull);
  });
  for(final failure in ['throw','null','malformed','source']){
    testWidgets('Failed project opening can be retried without starting the editor ($failure)',(tester)async{
      size(tester,const Size(390,844));mock(projectReadFailure:failure);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
      expect(find.text('Could not open project'),findsOneWidget);
      expect(calls.where((c)=>c.method=='render'||c.method=='saveProject'),isEmpty);
      await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-dashboard')),findsNothing);
      expect(find.text('Done'),findsOneWidget);
      expect(calls.where((c)=>c.method=='openProject').map((c)=>c.arguments).toList(),['a','a']);
      expect((calls.where((c)=>c.method=='render').last.arguments as Map)['fill'],1);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Cancel a failed project read and open another project instead',(tester)async{
    size(tester,const Size(390,844));mock(projectReadFailure:'throw');
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(find.text('2 projects'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(calls.where((c)=>c.method=='render'||c.method=='saveProject'),isEmpty);
    await tester.tap(find.byKey(const ValueKey('home-open-project-b')));await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(calls.where((c)=>c.method=='openProject').map((c)=>c.arguments).toList(),['a','b']);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Unavailable optional A/B image keeps project and pin metadata intact',(tester)async{
    size(tester,const Size(390,844));mock(pinReadFails:true);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(find.text('Could not open project'),findsNothing);
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    final save=calls.where((c)=>c.method=='saveProject').last.arguments as Map;
    expect(jsonDecode(save['state'])['pin'],isNotNull);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Home releases only the saved working source and can reopen it',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    expect(PaintingBinding.instance.imageCache.maximumSizeBytes,32*1024*1024);
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
    final released=calls.indexWhere((c)=>c.method=='releaseSource');
    expect(released,greaterThan(calls.indexWhere((c)=>c.method=='saveProject')));
    expect(calls[released].arguments,1);
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Home does not release the source when saving fails',(tester)async{
    size(tester,const Size(390,844));mock(saveProjectSucceeds:false);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='releaseSource'),isEmpty);
    expect(find.text('Done'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('A confirmed project deletion stays removed even when refresh fails',(tester)async{
    size(tester,const Size(390,844));mock(failProjectListCall:2,removeProjectSucceeds:true);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Project options').first);await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    expect(find.text('Could not load projects'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-open-project-a')),findsNothing);
    expect(find.byKey(const ValueKey('home-open-project-b')),findsOneWidget);
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.text('1 project'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-open-project-a')),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Manage retains failed deletion selections and removes only confirmed projects',(tester)async{
    size(tester,const Size(390,844));mock(removeProjectSucceeds:true,rejectProjectDelete:'b');
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    Finder image(String id)=>find.descendant(of:find.byKey(ValueKey('manage-project-$id')),matching:find.byType(Image));
    await tester.longPress(image('a'));await tester.pumpAndSettle();
    await tester.tap(image('b'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete selected'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-a')),findsNothing);
    expect(find.byKey(const ValueKey('manage-project-b')),findsOneWidget);
    expect(find.byTooltip('Deselect'),findsOneWidget);
    expect(find.text('Could not delete some projects. Please try again.'),findsOneWidget);
    expect(calls.where((c)=>c.method=='removeProject').map((c)=>c.arguments).toList(),['a','b']);
    expect(find.text('1 selected'),findsOneWidget);
    await tester.tap(find.byTooltip('Clear selection'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.text('1 project'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-open-project-b')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Manage selection mode displays count and exits without losing filters',(tester)async{
    size(tester,const Size(390,844));mock(count:30);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'Illustration');await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    Finder tile(String id)=>find.byKey(ValueKey('manage-project-$id'));
    await tester.longPress(find.descendant(of:tile('p2'),matching:find.byType(Image)));await tester.pumpAndSettle();
    expect(find.text('1 selected'),findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled,isFalse);
    expect(find.descendant(of:grid,matching:find.byType(PopupMenuButton<String>)),findsNothing);
    await tester.tap(find.descendant(of:tile('p3'),matching:find.byTooltip('Select for deletion')));await tester.pumpAndSettle();
    expect(find.text('2 selected'),findsOneWidget);
    expect(find.byTooltip('Deselect'),findsNWidgets(2));
    await tester.tap(find.byTooltip('Delete selected'));await tester.pumpAndSettle();
    expect(find.text('Delete 2 projects?'),findsOneWidget);
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(find.text('2 selected'),findsOneWidget);
    expect(calls.where((c)=>c.method=='removeProject'),isEmpty);
    // System Back cancels the mode, not the whole gallery or current query.
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(grid,findsOneWidget);expect(find.byKey(const ValueKey('manage-selected-count')),findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,'Illustration');
    expect(tester.widget<TextField>(find.byType(TextField)).enabled,isTrue);
    expect(find.text('28 / 30 projects'),findsOneWidget);
    await tester.longPress(find.descendant(of:tile('p2'),matching:find.byType(Image)));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Clear selection'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-selected-count')),findsNothing);
    expect(find.descendant(of:grid,matching:find.byType(PopupMenuButton<String>)),findsWidgets);
    expect(tester.takeException(),isNull);
  });
}
