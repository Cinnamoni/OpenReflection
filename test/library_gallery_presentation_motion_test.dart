// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (mode,reduced,power,large,language) in [
    ('Full',false,false,false,'en'),('Full',false,true,true,'en'),
    ('Minimal',false,true,false,'en'),('Adaptive',false,true,false,'en'),
    ('Off',false,false,false,'en'),('Full',true,false,false,'en'),
    ('Full',false,false,false,'ar'),(null,false,true,false,'en'),
  ])testWidgets('Grid, Focus Carousel and Museum enter without replacing focus or replaying photo motion ($mode,$reduced,$power,$large,$language)',(tester)async{
    f.size(tester,large?const Size(360,780):const Size(390,844),scale:large?2:1);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    f.mock(code:language);
    final png=(await tester.runAsync(()async{
      final recorder=ui.PictureRecorder(),canvas=Canvas(recorder);
      canvas.drawRect(const Rect.fromLTWH(0,0,120,160),Paint()..color=const Color(0xff7298bc));
      canvas.drawCircle(const Offset(82,40),20,Paint()..color=const Color(0xfff9cf9a));
      canvas.drawPath(Path()..moveTo(0,160)..lineTo(42,59)..lineTo(86,142)..lineTo(120,91)..lineTo(120,160)..close(),Paint()..color=const Color(0xff465d7d));
      canvas.drawRect(const Rect.fromLTWH(0,145,120,15),Paint()..color=const Color(0xff32736d));
      final picture=recorder.endRecording(),image=await picture.toImage(120,160);
      final bytes=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
      image.dispose();picture.dispose();return bytes;
    }))!;
    const n=16;
    int indexes=0,projects=0,proofs=0;final thumbs=<String,int>{},writes=<String>[];
    Map browse={};
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':language};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
          if(mode!=null)'animationMode':mode,if(power)'renderBudget':'Power saving',if(power)'constrained':true,
          if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':projects++;return [for(int i=0;i<n;i++)['p$i',100-i,f.png,100,1]];
        case 'libraryIndex':indexes++;return jsonEncode({'tags':{for(int i=0;i<n;i++)'p$i':{'name':'Artwork $i'}},
          'photos':[for(int i=0;i<n;i++){'kind':'favorite','id':'f$i','project':'p$i','date':100-i,'hash':'h$i','size':100}],
          'trash':[],'browse':browse});
        case 'list':return [];
        case 'thumb':final name=call.arguments['name'] as String;thumbs[name]=(thumbs[name]??0)+1;return png;
        case 'libraryProof':proofs++;return png;
        case 'librarySummaries':return '{}';
        case 'libraryBrowse':browse=jsonDecode(call.arguments);return true;
        default:writes.add(call.method);return null;
      }
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder);await tester.pumpAndSettle();
      expect(finder.hitTestable(),findsOneWidget);
      await tester.tap(finder);await tester.pumpAndSettle();
    }
    await tap(find.text(app.tr('Manage')));await tap(find.byKey(const ValueKey('home-favourites')));
    final grid=find.byType(GridView),toggle=find.byKey(const ValueKey('library-favourites-gallery-toggle'));
    final motion=find.byKey(const ValueKey('library-collection-entrance'));
    final pages=find.byKey(const ValueKey('favourites-gallery-pages'));
    final wall=find.byKey(const ValueKey('museum-gallery-wall'));
    final prints=find.byKey(const ValueKey('museum-gallery-prints'));
    final counter=find.byKey(const ValueKey('favourites-gallery-position'));
    final search=find.byType(TextField);
    final header=tester.getRect(search);
    final animate=!reduced&&mode!='Off'&&(mode!=null||!power);
    final sign=language=='ar'?-1.0:1.0;
    double offset()=>tester.widget<Transform>(motion).transform.storage[12];
    void focus(int i)=>expect(tester.widget<Text>(counter).data,app.trFormat('{current} of {total}',{'current':i+1,'total':n}));
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_PRESENTATION_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||language!='en')return;
      await tester.runAsync(()async{
        final imgs=find.descendant(of:motion,matching:find.byType(Image)).evaluate().toList();
        await Future.wait([for(final e in imgs)precacheImage((e.widget as Image).image,e)]);
      });
      await tester.pump();
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    void headerStable(){expect(tester.getRect(search),header);}
    Finder record(int i)=>find.byKey(ValueKey('record-favorite/f$i'));
    void warmArtwork(int i){
      expect(record(i),findsOneWidget);
      expect(find.descendant(of:record(i),matching:find.byIcon(Icons.hourglass_empty_rounded)),findsNothing,
        reason:'A previously decoded focused thumbnail must not flash the loading plate');
    }
    Future<void> transition(Finder button,int direction,{required Finder present,required Finder absent,required String phase,required int focused})async{
      expect(button.hitTestable(),findsOneWidget);
      await tester.tap(button);await tester.pump();
      expect(present,findsOneWidget);expect(absent,findsNothing);
      print('PRESENTATION $mode $language $phase offset=${offset()}');
      expect(offset(),animate?direction*sign*12:0);
      warmArtwork(focused);
      if(search.evaluate().isNotEmpty)headerStable();
      await capture('$phase-start');
      await tester.pump(const Duration(milliseconds:45));
      if(animate)expect(offset()*direction*sign,inExclusiveRange(0,12));
      else expect(offset(),0);
      if(search.evaluate().isNotEmpty)headerStable();
      await capture('$phase-mid');
      // Touch on the actual new content immediately settles the small
      // entrance and leaves the currently focused artwork in place.
      final stage=present==wall?prints:present;
      final gesture=await tester.startGesture(tester.getCenter(stage));await tester.pump();
      expect(offset(),0);await gesture.cancel();await tester.pumpAndSettle();
      await capture('$phase-settled');
    }
    expect(grid,findsOneWidget);expect(offset(),0);
    // Real decoded thumbnails as on a warm, settled gallery, not merely
    // native futures that have completed their byte reads.
    await tester.runAsync(()async{
      final images=find.descendant(of:grid,matching:find.byType(Image)).evaluate().toList();
      await Future.wait([for(final e in images)precacheImage((e.widget as Image).image,e)]);
    });
    await tester.pumpAndSettle();warmArtwork(0);
    int decodeWidth(int i)=> (tester.widget<Image>(
      find.descendant(of:record(i),matching:find.byType(Image)).first).image as ResizeImage).width!;
    final gridDecode=decodeWidth(0);
    final beforeIndexes=indexes,beforeProjects=projects;
    await transition(toggle,1,present:pages,absent:grid,phase:'carousel',focused:0);
    // The preserved smaller raster is temporary, not a quality downgrade.
    final activeImages=find.descendant(of:record(0),matching:find.byType(Image));
    await tester.runAsync(()async{
      await Future.wait([for(final e in activeImages.evaluate())precacheImage((e.widget as Image).image,e)]);
    });
    await tester.pumpAndSettle();
    expect(activeImages,findsOneWidget);
    expect(decodeWidth(0),greaterThan(gridDecode),reason:'Focused artwork upgrades to the requested decode size');
    focus(0);
    await tap(find.byTooltip(app.tr('Next photo')));focus(1);expect(offset(),0);
    await transition(find.byTooltip(app.tr('Gallery room')),1,present:wall,absent:pages,phase:'museum',focused:1);
    focus(1);
    await tap(find.byTooltip(app.tr('Next photo')));focus(2);expect(offset(),0);
    await transition(find.byTooltip(app.tr('Focus Carousel')),-1,present:pages,absent:wall,phase:'carousel-back',focused:2);
    focus(2);
    await tap(find.byTooltip(app.tr('Full screen')));
    expect(offset(),0,reason:'Entering fullscreen must not replay view-switch motion');
    focus(2);expect(search,findsNothing);
    await transition(find.byTooltip(app.tr('Gallery room')),1,present:wall,absent:pages,phase:'museum-full',focused:2);
    focus(2);
    await transition(find.byTooltip(app.tr('Focus Carousel')),-1,present:pages,absent:wall,phase:'carousel-full',focused:2);
    focus(2);
    await tap(find.byTooltip(app.tr('Close')));expect(offset(),0);
    headerStable();focus(2);
    await transition(toggle,-1,present:grid,absent:pages,phase:'grid',focused:2);
    expect(find.byKey(const ValueKey('record-favorite/f2')),findsOneWidget);
    await tester.enterText(search,'Artwork 2');await tester.pumpAndSettle();
    expect(offset(),0,reason:'Filtering is not an explicit view change');
    expect(indexes,beforeIndexes);expect(projects,beforeProjects);expect(proofs,0);
    expect(thumbs.values.every((n)=>n==1),isTrue,reason:'View switches reuse the same immutable thumbnail cache');
    expect(writes.where((m)=>['libraryTrash','libraryPurge','libraryPin','saveProject','projectTags','removeProject'].contains(m)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
