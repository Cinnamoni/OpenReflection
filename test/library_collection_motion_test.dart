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
    ('Full',false,false,false,'en'),('Minimal',false,true,false,'en'),
    ('Adaptive',false,true,false,'en'),
    ('Off',false,false,false,'en'),('Full',true,false,true,'en'),
    ('Full',false,false,true,'en'),
    ('Full',false,false,false,'ar'),(null,false,true,false,'en'),
  ])testWidgets('Library collection entrances keep the header, scroll positions and raster cache (mode=$mode,reduced=$reduced,power=$power,locale=$language)',(tester)async{
    f.size(tester,large?const Size(320,780):const Size(390,844),scale:large?2:1);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    f.mock(code:language);
    var indexes=0,projects=0,proofs=0;
    final thumbs=<String,int>{};
    Map browse={};
    final writes=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':language};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
          if(mode!=null)'animationMode':mode,if(power)'renderBudget':'Power saving',if(power)'constrained':true};
        case 'projects':projects++;return [for(var i=0;i<48;i++)['p$i',1700000000000-i,f.png,100,1]];
        case 'libraryIndex':indexes++;return jsonEncode({'tags':{'p0':{'name':'Sunflower'}},
          'photos':[
            for(var i=0;i<6;i++){'kind':'sent','id':'s$i','project':'p$i','date':100-i,'hash':'raster$i','size':100},
            for(var i=0;i<4;i++){'kind':'favorite','id':'f$i','project':'p$i','date':90-i,'hash':'raster$i','size':100},
          ],'trash':[],'browse':browse});
        case 'list':return [];
        case 'thumb':
          final name=(call.arguments as Map)['name'] as String;
          thumbs[name]=(thumbs[name]??0)+1;return f.png;
        case 'libraryBrowse':browse=jsonDecode(call.arguments);return true;
        case 'librarySummaries':return '{}';
        case 'libraryProof':proofs++;return f.png;
        case 'libraryEdit':return jsonEncode(app.editorDefaults(1));
        default:writes.add(call.method);return null;
      }
    });
    app.main();await tester.pumpAndSettle();
    final manage=find.text(app.tr('Manage'));
    await tester.ensureVisible(manage);await tester.pumpAndSettle();
    await tester.tap(manage);await tester.pumpAndSettle();
    final motion=find.byKey(const ValueKey('library-collection-entrance'));
    final search=find.byType(TextField);
    final projectTab=find.byKey(const ValueKey('home-recent'));
    final sentTab=find.byKey(const ValueKey('home-sent'));
    final favTab=find.byKey(const ValueKey('home-favourites'));
    Finder tile(String identity)=>find.byKey(ValueKey('record-$identity'));
    final sign=language=='ar'?-1.0:1.0;
    final animate=!reduced&&mode!='Off'&&(mode!=null||!power);
    double offset()=>tester.widget<Transform>(motion).transform.storage[12];
    ScrollPosition position()=>tester.state<ScrollableState>(
      find.descendant(of:motion,matching:find.byType(Scrollable)).first).position;
    final header=tester.getRect(search);
    Future<void> capture(String stage)async{
      final dir=Platform.environment['OPENREFLECTION_COLLECTION_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||language!='en')return;
      await tester.runAsync(()async{
        final images=find.descendant(of:motion,matching:find.byType(Image)).evaluate().toList();
        await Future.wait([for(final e in images)precacheImage((e.widget as Image).image,e)]);
      });
      await tester.pump();
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$stage.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<void> tapTab(Finder tab)async{
      await tester.ensureVisible(tab);await tester.pump();
      expect(tab.hitTestable(),findsOneWidget);
      await tester.tap(tab);await tester.pump();
    }
    expect(offset(),0);
    position().jumpTo(position().maxScrollExtent*.6);await tester.pumpAndSettle();
    final previous=position().pixels,initialIndexes=indexes,initialProjects=projects;
    // Switching from projects to Sent brings its own grid into view;
    // the tab/header never moves and no old project tiles remain mounted.
    await tapTab(sentTab);
    expect(offset(),animate?12*sign:0);
    expect(tester.getRect(search),header);
    expect(tile('sent/s0'),findsOneWidget);
    expect(tile('project/p0'),findsNothing);
    await capture('initial');
    final firstRect=tester.getRect(tile('sent/s0'));
    final beforeReads=thumbs.values.fold(0,(a,b)=>a+b);
    await tester.pump(const Duration(milliseconds:45));
    if(animate)expect(offset()*sign,inExclusiveRange(0,12));else expect(offset(),0);
    expect(tester.getRect(search),header);
    await capture('mid');
    await tester.pumpAndSettle();
    expect(offset(),0);
    await capture('settled');
    final finalRect=tester.getRect(tile('sent/s0'));
    expect(firstRect.left-finalRect.left,closeTo(animate?12*sign:0,.02));
    expect(firstRect.size,finalRect.size);
    expect(thumbs.values.fold(0,(a,b)=>a+b),beforeReads);
    // The opposite direction settles, and a rapid retarget cannot open
    // the previous collection or duplicate its matching immutable rasters.
    await tapTab(favTab);
    expect(offset(),animate?-12*sign:0);
    await tester.pump(const Duration(milliseconds:40));
    expect(tile('favorite/f0'),findsOneWidget);
    await tapTab(sentTab);
    expect(offset(),animate?12*sign:0);
    expect(tile('favorite/f0'),findsNothing);
    expect(tile('sent/s0'),findsOneWidget);
    // Touch takes ownership without waiting for the movement to finish.
    await tester.tap(tile('sent/s0'));await tester.pumpAndSettle();
    expect(offset(),0);
    expect(find.text(app.tr('Preview')),findsOneWidget);
    expect(proofs,0);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(thumbs.values.fold(0,(a,b)=>a+b),beforeReads);
    await tapTab(projectTab);await tester.pumpAndSettle();
    expect(position().pixels,closeTo(previous,.01));
    expect(offset(),0);
    await tester.enterText(search,'Sunflower');await tester.pumpAndSettle();
    expect(offset(),0,reason:'Filtering does not replay collection motion');
    expect(tile('project/p0'),findsOneWidget);
    if(mode=='Full'&&!reduced&&!large&&language=='en'){
      // The popup-menu recovery route isn't a neighbouring tab.
      await tester.tap(find.byType(PopupMenuButton<String>).first);await tester.pumpAndSettle();
      await tester.tap(find.text('Recently deleted'));await tester.pumpAndSettle();
      expect(offset(),0);
      await tester.tap(find.byIcon(Icons.photo_library_outlined));await tester.pump();
      expect(offset(),0);
      await tester.pumpAndSettle();
    }
    expect(indexes,initialIndexes);expect(projects,initialProjects);
    expect(writes.where((m)=>['removeProject','libraryTrash','libraryPurge','libraryPin','saveProject','projectTags'].contains(m)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
