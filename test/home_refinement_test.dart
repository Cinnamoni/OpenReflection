// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
  final calls=<MethodCall>[];
  void mock({String mode='Dark',String hardware='skipper',bool recent=true,bool saved=true,int count=2,bool olderTags=false,int savedCount=2,Completer<List<String>>? savedResponse,FutureOr<List<String>> Function(bool stars)? savedNames,bool failTagWrite=false,bool tagSucceeds=true,Completer<bool>? tagResponse,int failedSavedReads=0,bool throwSavedRead=false,String? failedThumb,bool throwThumb=false,bool starSucceeds=false,bool nb=false,String? code,bool languageSaveSucceeds=true,int failListCall=0,bool removeSucceeds=false,bool lazyProjects=false,String? failProjectThumb,bool recoverProjectThumb=false,bool nullProjectThumb=false,bool changeProjectRevision=false,int failProjectListCall=0,bool nullProjectList=false,Completer<List<dynamic>?>? projectsResponse,bool removeProjectSucceeds=false,String? rejectProjectDelete,String? projectReadFailure,bool pinReadFails=false,bool saveProjectSucceeds=true,String? photoPickFailure,String? photoSourceFailure,Map<String,Map<String,Object>>? customTags}){
    calls.clear();
    var currentCode=code??(nb?'nb':'en');
    final deleted=<String>{},deletedProjects=<String>{};var lists=0,projectLists=0,projectOpens=0,sourceReads=0,photoPicks=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      if(call.method=='catalog')return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,'norwegian':currentCode=='nb','languageCode':currentCode,
        'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
        'projectTags':jsonEncode({'a':{'name':'Sunflower study'},'b':{'name':'Pastel kimono'},
          for(int i=2;i<count;i++)'p$i':{'name':'Illustration ${i+1}',
            if(olderTags&&i==count-1)'album':'Archived artwork',
            if(olderTags&&i==count-1)'star':true},...?customTags})};
      if(call.method=='settings')return {'presets':'{}','hardware':hardware,'appearance':mode};
      if(call.method=='setLanguage'){
        if(languageSaveSucceeds)currentCode=call.arguments as String;
        return languageSaveSucceeds;
      }
      if(call.method=='projects'){
        projectLists++;
        if(projectLists==failProjectListCall){
          if(nullProjectList)return null;
          throw PlatformException(code:'project_list_failed');
        }
        if(projectsResponse!=null&&projectLists==1)return projectsResponse.future;
        List row(String id,int stamp)=>lazyProjects?[id,stamp,null,1000,
          stamp+(changeProjectRevision&&projectLists>1&&id=='a'?1:0)]:[id,stamp,png];
        if(lazyProjects)expect(call.arguments,isTrue);
        final result=recent?[row('a',1700000000000),row('b',1699990000000),
          for(int i=2;i<count;i++)row('p$i',1699990000000-i*100000)]:<List>[];
        return result.where((row)=>!deletedProjects.contains(row[0])).toList();
      }
      if(call.method=='openProject'){
        projectOpens++;
        if(projectOpens==1){
          if(projectReadFailure=='throw')throw PlatformException(code:'project_read_failed');
          if(projectReadFailure=='null')return null;
          if(projectReadFailure=='malformed')return '{"edit":null}';
        }
        return jsonEncode({'edit':{...app.editorDefaults(1),'fill':1},'past':[],'future':[],
          if(pinReadFails)'pin':app.editorDefaults(1)});
      }
      if(call.method=='pick'){
        photoPicks++;
        if(photoPicks==1){
          if(photoPickFailure=='cancel')return false;
          if(photoPickFailure=='throw')throw PlatformException(code:'photo_picker_failed');
          if(photoPickFailure=='null')return null;
        }
        return true;
      }
      if(call.method=='source'){
        sourceReads++;
        if(sourceReads==1){
          if(projectReadFailure=='source'||photoSourceFailure=='invalid')return [11,0,1000,1];
          if(photoSourceFailure=='null')return null;
          if(photoSourceFailure=='throw')throw PlatformException(code:'photo_source_failed');
        }
        return [11,800,1000,1];
      }
      if(call.method=='inkProof'&&pinReadFails)throw PlatformException(code:'pin_read_failed');
      if(call.method=='draft')return {'texture':22};
      if(call.method=='render')return {'texture':33,'thumb':png};
      if(call.method=='saveProject')return saveProjectSucceeds;
      if(call.method=='releaseSource')return true;
      if(call.method=='removeProject'){
        final ok=removeProjectSucceeds&&call.arguments!=rejectProjectDelete;
        if(ok)deletedProjects.add(call.arguments as String);
        return ok;
      }
      if(call.method=='projectThumb'){
        if(call.arguments==failProjectThumb){
          if(recoverProjectThumb)failProjectThumb=null;
          if(nullProjectThumb)return null;
          throw PlatformException(code:'thumb_failed');
        }
        return png;
      }
      if(call.method=='projectTags'){
        if(failTagWrite)throw PlatformException(code:'write_failed');
        if(tagResponse!=null)return tagResponse.future;
        return tagSucceeds;
      }
      if(call.method=='list'){
        lists++;if(lists==failListCall)throw PlatformException(code:'list_failed');
        if(savedResponse!=null)return savedResponse.future;
        if(savedNames!=null)return savedNames(call.arguments==true);
        final files=!saved?<String>[]:savedCount==2?
          (call.arguments==true?['a.e13','b.e13']:['c.e13','d.e13']):
          [for(int i=0;i<savedCount;i++)'${call.arguments==true?'f':'s'}$i.e13'];
        return files.where((name)=>!deleted.contains(name)).toList();
      }
      if(call.method=='remove'){
        if(removeSucceeds)deleted.add(call.arguments['name'] as String);
        return removeSucceeds;
      }
      if(call.method=='saved'&&failedSavedReads>0){
        failedSavedReads--;
        if(throwSavedRead)throw PlatformException(code:'read_failed');
        return null;
      }
      if(call.method=='thumb'&&failedThumb!=null&&call.arguments['name']==failedThumb){
        failedThumb=null;
        if(throwThumb)throw PlatformException(code:'thumb_failed');
        return null;
      }
      if(call.method=='star')return starSucceeds;
      if(call.method=='thumb'||call.method=='saved')return png;
      return null;
    });
  }
  setUp(()=>app.norwegian=false);
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  void size(WidgetTester tester,Size value,{double scale=1}){
    tester.view.physicalSize=value;tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=scale;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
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
    await tester.tap(find.descendant(of:tile('p3'),matching:find.byTooltip('Select project')));await tester.pumpAndSettle();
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
  testWidgets('Metadata-only project index lazily loads and shares thumbnails across Home and Manage',(tester)async{
    size(tester,const Size(390,844));mock(count:89,lazyProjects:true,failProjectThumb:'b');
    app.main();await tester.pumpAndSettle();
    expect(find.text('89 projects'),findsOneWidget);
    final reads=calls.where((c)=>c.method=='projectThumb');
    expect(reads.length,greaterThanOrEqualTo(2));expect(reads.length,lessThan(10));
    expect(find.byIcon(Icons.broken_image_outlined),findsOneWidget);
    final firstReads=reads.where((c)=>c.arguments=='a').length;
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    expect(reads.where((c)=>c.arguments=='a').length,firstReads);
    await tester.enterText(find.byType(TextField),'Illustration 89');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-p88')),findsOneWidget);
    expect(reads.where((c)=>c.arguments=='p88').length,1);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(reads.where((c)=>c.arguments=='a').length,firstReads);
    expect(reads.length,lessThan(30));
    expect(tester.takeException(),isNull);
  });
  for(final manage in [false,true]){
    for(final missing in [false,true]){
      testWidgets('One project thumbnail can retry from either gallery (Manage: $manage, missing: $missing)',(tester)async{
        size(tester,const Size(390,844));mock(count:2,lazyProjects:true,failProjectThumb:'b',
          recoverProjectThumb:true,nullProjectThumb:missing);
        app.main();await tester.pumpAndSettle();
        int reads(String id)=>calls.where((c)=>c.method=='projectThumb'&&c.arguments==id).length;
        final retry=find.byKey(const ValueKey('retry-project-thumbnail-b'));
        expect(retry,findsOneWidget);expect(reads('a'),1);expect(reads('b'),1);
        if(manage){await tester.tap(find.text('Manage'));await tester.pumpAndSettle();}
        expect(retry.hitTestable(),findsOneWidget);
        final semantics=tester.ensureSemantics();
        try{
          await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
        }finally{semantics.dispose();}
        await tester.tap(retry);await tester.pumpAndSettle();
        expect(retry,findsNothing);expect(reads('a'),1);expect(reads('b'),2);
        expect(calls.where((c)=>c.method=='openProject'),isEmpty);
        if(manage){await tester.pageBack();await tester.pumpAndSettle();}
        else{
          await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
          await tester.pageBack();await tester.pumpAndSettle();
        }
        expect(retry,findsNothing);expect(reads('b'),2);
        expect(tester.takeException(),isNull);
      });
    }
  }
  testWidgets('Changed thumbnail revision reloads only the affected project',(tester)async{
    size(tester,const Size(390,844));mock(count:2,lazyProjects:true,changeProjectRevision:true);
    app.main();await tester.pumpAndSettle();
    int reads(String id)=>calls.where((c)=>c.method=='projectThumb'&&c.arguments==id).length;
    expect(reads('a'),1);expect(reads('b'),1);
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(reads('a'),2);expect(reads('b'),1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Twenty projects show count and a four-column Manage grid',(tester)async{
    size(tester,const Size(390,844));mock(count:20);app.main();await tester.pumpAndSettle();
    expect(find.text('20 projects'),findsOneWidget);
    final carousel=find.descendant(of:find.byKey(const ValueKey('home-project-gallery')),
      matching:find.byType(Scrollable));
    final position=tester.state<ScrollableState>(carousel).position;
    position.jumpTo(position.maxScrollExtent);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-open-project-p19')),findsOneWidget);
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    expect(grid,findsOneWidget);expect(find.text('20 projects'),findsOneWidget);
    final a=find.byKey(const ValueKey('manage-project-a')),b=find.byKey(const ValueKey('manage-project-b'));
    expect(tester.getTopLeft(a).dy,tester.getTopLeft(b).dy);
    expect(find.descendant(of:a,matching:find.byType(Text)),findsNothing);
    expect(tester.getSize(a).height,closeTo(tester.getSize(a).width*4/3,.1));
    final menu=find.descendant(of:a,matching:find.byType(PopupMenuButton<String>));
    expect(tester.getSize(menu).height,greaterThanOrEqualTo(48));
    expect(tester.getTopLeft(b).dx,greaterThan(tester.getTopLeft(a).dx));
    expect(tester.getTopLeft(find.byKey(const ValueKey('manage-project-p3'))).dy,tester.getTopLeft(a).dy);
    expect(tester.getTopLeft(find.byKey(const ValueKey('manage-project-p4'))).dy,greaterThan(tester.getTopLeft(a).dy));
    await tester.enterText(find.byType(TextField),'Illustration 20');await tester.pumpAndSettle();
    expect(find.text('1 / 20 projects'),findsOneWidget);
    expect(find.descendant(of:grid,matching:find.text('Illustration 20')),findsNothing);
    final tile=find.byKey(const ValueKey('manage-project-p19'));
    final picture=find.descendant(of:tile,matching:find.byType(Image));
    await tester.longPress(picture);await tester.pumpAndSettle();
    expect(find.byTooltip('Delete selected'),findsOneWidget);
    await tester.tap(find.byTooltip('Deselect'));await tester.pumpAndSettle();
    expect(find.byTooltip('Delete selected'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Long Recent shelf supports page navigation and remembers its place',(tester)async{
    size(tester,const Size(390,844));mock(count:20);app.main();await tester.pumpAndSettle();
    final range=find.byKey(const ValueKey('home-recent-range'));
    final next=find.byKey(const ValueKey('home-recent-next'));
    final previous=find.byKey(const ValueKey('home-recent-previous'));
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    expect(tester.widget<IconButton>(previous).onPressed,isNull);
    await tester.tap(next);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    final offset=position().pixels;
    expect(offset,greaterThan(0));
    // Changing collection tabs must not lose the horizontal browse position.
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-recent')));await tester.pumpAndSettle();
    expect(position().pixels,closeTo(offset,1));
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    await tester.tap(previous);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    position().jumpTo(position().maxScrollExtent);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'19–20 / 20');
    expect(tester.widget<IconButton>(next).onPressed,isNull);
    expect(find.byKey(const ValueKey('home-open-project-p19')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final projects in [true,false]){
    testWidgets('Home keeps the same artwork across resize and rotation (projects: $projects)',(tester)async{
      size(tester,const Size(390,844));mock(count:20,savedCount:20);app.main();await tester.pumpAndSettle();
      if(!projects){await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();}
      final gallery=find.byKey(ValueKey(projects?'home-project-gallery':'home-saved-gallery'));
      final range=find.byKey(ValueKey(projects?'home-recent-range':'home-saved-range'));
      final next=find.byKey(ValueKey(projects?'home-recent-next':'home-saved-next'));
      for(int i=0;i<3;i++){await tester.tap(next);await tester.pumpAndSettle();}
      expect(tester.widget<Text>(range).data,'7–8 / 20');
      final anchor=find.byKey(ValueKey(projects?'home-open-project-p6':'home-saved-photo-f6.e13'));
      expect(anchor.hitTestable(),findsOneWidget);
      // The three-column portrait layout keeps the same first artwork.
      tester.view.physicalSize=const Size(560,844);await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'7–9 / 20');
      expect(anchor.hitTestable(),findsOneWidget);
      // Short landscape remounts the shelf in a two-column layout.
      tester.view.physicalSize=const Size(844,390);await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'7–8 / 20');
      expect(anchor.hitTestable(),findsOneWidget);
      tester.view.physicalSize=const Size(390,844);await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'7–8 / 20');
      expect(anchor.hitTestable(),findsOneWidget);
      // A fractional horizontal drag is retained, not snapped to a page.
      final pos=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
      pos.jumpTo(pos.pixels+20);await tester.pumpAndSettle();
      final offset=pos.pixels;
      tester.view.physicalSize=const Size(560,844);await tester.pumpAndSettle();
      tester.view.physicalSize=const Size(390,844);await tester.pumpAndSettle();
      final resized=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
      expect(resized.pixels,closeTo(offset,.1));
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Deleting a different saved photo does not reset the browsed artwork',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,removeSucceeds:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    final next=find.byKey(const ValueKey('home-saved-next'));
    for(int i=0;i<3;i++){await tester.tap(next);await tester.pumpAndSettle();}
    final range=find.byKey(const ValueKey('home-saved-range'));
    final anchor=find.byKey(const ValueKey('home-saved-photo-f6.e13'));
    expect(tester.widget<Text>(range).data,'7–8 / 20');
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('saved-library-options-f0.e13')));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'6–7 / 19');
    expect(anchor.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Manage searches all projects and expands to fit large text',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:30,olderTags:true);app.main();await tester.pumpAndSettle();
    final manage=find.text('Manage');
    if(manage.evaluate().isEmpty)await tester.scrollUntilVisible(manage,120,scrollable:find.descendant(
      of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(manage);await tester.pumpAndSettle();
    await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    final scope=find.byKey(const ValueKey('manage-projects-scope'));
    expect(find.text('24 / 30 projects'),findsOneWidget);
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,24);
    expect((tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount,2);
    await tester.enterText(find.byType(TextField),'Illustration 30');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-p29')),findsOneWidget);
    expect(find.text('All projects'),findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));await tester.pumpAndSettle();
    expect(find.text('24 / 30 projects'),findsOneWidget);
    // A favourite and an album which exist only outside the recent 24
    // must remain discoverable without flipping the scope manually.
    await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-p29')),findsOneWidget);
    await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
    final archive=find.widgetWithText(FilterChip,'Archived artwork');
    await tester.ensureVisible(archive);await tester.pumpAndSettle();
    await tester.tap(archive.hitTestable());await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-p29')),findsOneWidget);
    await tester.tap(archive);await tester.pumpAndSettle();
    await tester.tap(scope);await tester.pumpAndSettle();
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,30);
    expect(calls.where((call)=>call.method=='removeProject'),isEmpty);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Manage clears all filters and restores the original Recent or All scope',(tester)async{
    size(tester,const Size(390,844));mock(count:30,olderTags:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    final clear=find.byKey(const ValueKey('manage-clear-filters'));
    final scope=find.byKey(const ValueKey('manage-projects-scope'));
    final search=find.byType(TextField);
    int count()=>tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount!;
    expect(count(),24);expect(clear,findsNothing);
    final album=find.widgetWithText(FilterChip,'Archived artwork');
    await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
    expect(count(),1);
    await tester.tap(find.byType(DropdownButton<String>));await tester.pumpAndSettle();
    await tester.tap(find.text('Name').last);await tester.pumpAndSettle();
    await tester.ensureVisible(album);await tester.tap(album);await tester.pumpAndSettle();
    expect(find.byTooltip('Favourites').hitTestable(),findsOneWidget);
    expect(find.byType(DropdownButton<String>).hitTestable(),findsOneWidget);
    await tester.enterText(search,'Illustration 30');await tester.pumpAndSettle();
    expect(count(),1);expect(clear.hitTestable(),findsOneWidget);
    await tester.tap(clear);await tester.pumpAndSettle();
    expect(count(),24);expect(tester.widget<TextField>(search).controller!.text,isEmpty);
    expect(tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>)).value,'Recent');
    expect(tester.widget<FilterChip>(album).selected,isFalse);
    expect(clear,findsNothing);
    await tester.tap(scope);await tester.pumpAndSettle();
    expect(count(),30);
    await tester.enterText(search,'no such artwork');await tester.pumpAndSettle();
    expect(find.text('No matching projects'),findsOneWidget);expect(grid,findsNothing);
    expect(clear.hitTestable(),findsOneWidget);
    await tester.tap(clear);await tester.pumpAndSettle();
    expect(count(),30);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Manage distinguishes an empty project collection from a filtered search',(tester)async{
    size(tester,const Size(390,844));mock(removeProjectSucceeds:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    Finder image(String id)=>find.descendant(of:find.byKey(ValueKey('manage-project-$id')),matching:find.byType(Image));
    await tester.longPress(image('a'));await tester.pumpAndSettle();
    await tester.tap(image('b'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete selected'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    expect(find.text('No recent projects'),findsOneWidget);expect(find.text('No matching projects'),findsNothing);
    expect(find.byKey(const ValueKey('manage-clear-filters')),findsNothing);
    await tester.tap(find.text('Back to Home'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(find.text('No recent projects'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Filter recovery stays accessible at narrow width and large Bokmål text',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:30,nb:true,olderTags:true);
    app.main();await tester.pumpAndSettle();
    final manage=find.text('Administrer');
    if(manage.evaluate().isEmpty)await tester.scrollUntilVisible(manage,120,scrollable:find.descendant(
      of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(manage);await tester.tap(manage);await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Favoritter'));await tester.pumpAndSettle();
    final clear=find.byKey(const ValueKey('manage-clear-filters'));
    expect(clear.hitTestable(),findsOneWidget);
    expect(tester.getSize(clear).width,greaterThanOrEqualTo(47.99));
    await tester.tap(clear);await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'xyz');await tester.pumpAndSettle();
    expect(find.text('Ingen samsvarende prosjekter'),findsOneWidget);
    await tester.ensureVisible(clear);await tester.tap(clear);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-grid')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Library tabs load on demand and open the correct saved photos',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    expect(calls.where((call)=>call.method=='list'),isEmpty);
    final favourite=find.byKey(const ValueKey('home-favourites'));
    final recent=find.byKey(const ValueKey('home-recent'));
    final sent=find.byKey(const ValueKey('home-sent'));
    await tester.tap(favourite);await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(favourite).properties.selected,isTrue);
    expect(calls.where((call)=>call.method=='list').last.arguments,isTrue);
    expect(find.text('Continue editing'),findsNothing);
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    final photo=find.descendant(of:gallery,matching:find.byType(Image));
    expect(photo,findsNWidgets(2));
    await tester.tap(photo.first);await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);
    expect(calls.where((call)=>call.method=='saved').last.arguments,{'name':'a.e13','stars':true});
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.tap(sent);await tester.pumpAndSettle();
    expect(calls.where((call)=>call.method=='list').last.arguments,isFalse);
    expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(tester.widget<app.LibraryGrid>(find.byType(app.LibraryGrid)).stars,isFalse);
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.tap(recent);await tester.pumpAndSettle();
    expect(find.text('Continue editing'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-project-gallery')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Long saved shelves are lazy, complete and remember their own positions',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20);app.main();await tester.pumpAndSettle();
    expect(calls.where((call)=>call.method=='list'),isEmpty);
    final fav=find.byKey(const ValueKey('home-favourites'));
    final sent=find.byKey(const ValueKey('home-sent'));
    final range=find.byKey(const ValueKey('home-saved-range'));
    final next=find.byKey(const ValueKey('home-saved-next'));
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    final firstThumbs=calls.where((call)=>call.method=='thumb').length;
    expect(firstThumbs,greaterThanOrEqualTo(2));expect(firstThumbs,lessThan(20));
    await tester.tap(next);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    final favOffset=position().pixels;
    await tester.tap(sent);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    position().jumpTo(position().maxScrollExtent);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'19–20 / 20');
    expect(tester.widget<IconButton>(next).onPressed,isNull);
    final last=find.byKey(const ValueKey('home-saved-photo-s19.e13'));
    expect(last.hitTestable(),findsOneWidget);
    expect(calls.where((call)=>call.method=='thumb'&&call.arguments['name']=='s19.e13'),isNotEmpty);
    await tester.tap(last);await tester.pumpAndSettle();
    expect(calls.where((call)=>call.method=='saved').last.arguments,{'name':'s19.e13','stars':false});
    await tester.pageBack();await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'19–20 / 20');
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(position().pixels,closeTo(favOffset,1));
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    expect(tester.takeException(),isNull);
  });
  testWidgets('Warm saved tabs reuse lists and loaded preview bytes without a loading flash',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20);app.main();await tester.pumpAndSettle();
    final fav=find.byKey(const ValueKey('home-favourites'));
    final sent=find.byKey(const ValueKey('home-sent'));
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    await tester.tap(fav);await tester.pumpAndSettle();
    await tester.tap(sent);await tester.pumpAndSettle();
    final reads=calls.where((c)=>c.method=='thumb').length;
    expect(calls.where((c)=>c.method=='list').length,2);
    for(int i=0;i<5;i++){
      for(final tab in [fav,sent]){
        await tester.tap(tab);await tester.pump();
        expect(gallery,findsOneWidget);
        expect(find.byKey(const ValueKey('home-saved-loading')),findsNothing);
        expect(find.descendant(of:gallery,matching:find.byIcon(Icons.hourglass_empty_rounded)),findsNothing);
        await tester.pumpAndSettle();
      }
    }
    expect(calls.where((c)=>c.method=='list').length,2);
    expect(calls.where((c)=>c.method=='thumb').length,reads);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Home warm thumbnail cache remains bounded after browsing an 89-photo shelf',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:89);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    final position=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
    final step=position.viewportDimension*2.5;
    int firstReads()=>calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length;
    expect(firstReads(),1);
    for(int i=1;i<=8;i++){
      position.jumpTo((i*step).clamp(0.0,position.maxScrollExtent).toDouble());
      await tester.pumpAndSettle();
    }
    expect(calls.where((c)=>c.method=='thumb').length,greaterThan(24));
    position.jumpTo(0);await tester.pumpAndSettle();
    expect(firstReads(),2,reason:'Old thumbnail bytes were evicted rather than kept for the full collection.');
    expect(calls.where((c)=>c.method=='list').length,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Saved-tab cache shares an in-flight request and retries a failed list on return',(tester)async{
    size(tester,const Size(390,844));mock(failListCall:1,savedCount:20);app.main();await tester.pumpAndSettle();
    final fav=find.byKey(const ValueKey('home-favourites'));
    final recent=find.byKey(const ValueKey('home-recent'));
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(find.text('Could not load photos'),findsOneWidget);
    await tester.tap(recent);await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-gallery')),findsOneWidget);
    expect(calls.where((c)=>c.method=='list').length,2);
    final response=Completer<List<String>>();
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    mock(savedResponse:response);app.main();await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pump();
    await tester.tap(recent);await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pump();
    expect(calls.where((c)=>c.method=='list').length,1);
    response.complete(['a.e13','b.e13']);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-gallery')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Home revalidates cached saved collections after library mutations and leaving editor',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,removeSucceeds:true);app.main();await tester.pumpAndSettle();
    final fav=find.byKey(const ValueKey('home-favourites'));
    final sent=find.byKey(const ValueKey('home-sent'));
    final recent=find.byKey(const ValueKey('home-recent'));
    int lists(bool stars)=>calls.where((c)=>c.method=='list'&&c.arguments==stars).length;
    await tester.tap(fav);await tester.pumpAndSettle();
    await tester.tap(sent);await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(lists(true),1);expect(lists(false),1);
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('saved-library-options-f0.e13')));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-photo-f0.e13')),findsNothing);
    expect(lists(true),3);
    await tester.tap(sent);await tester.pumpAndSettle();
    expect(lists(false),2);
    await tester.tap(recent);await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(lists(true),4);expect(find.byKey(const ValueKey('home-saved-photo-f0.e13')),findsNothing);
    expect(tester.takeException(),isNull);
  });
  for(final throws in [false,true]){
    testWidgets('A late saved photo read failure is retryable without reloading the shelf (throws: $throws)',(tester)async{
      size(tester,const Size(390,844));mock(savedCount:30,failedSavedReads:1,throwSavedRead:throws);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
      final gallery=find.byKey(const ValueKey('home-saved-gallery'));
      final range=find.byKey(const ValueKey('home-saved-range'));
      final position=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
      position.jumpTo(position.maxScrollExtent);await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'29–30 / 30');
      final photo=find.byKey(const ValueKey('home-saved-photo-s29.e13'));
      final listCount=calls.where((c)=>c.method=='list').length;
      final thumbCount=calls.where((c)=>c.method=='thumb').length;
      await tester.tap(photo);await tester.pumpAndSettle();
      expect(find.text('Could not open photo'),findsOneWidget);
      expect(find.byType(app.Review),findsNothing);
      await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
      expect(find.byType(app.Review),findsOneWidget);
      expect(calls.where((c)=>c.method=='saved').length,2);
      await tester.pageBack();await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'29–30 / 30');
      expect(calls.where((c)=>c.method=='list').length,listCount);
      expect(calls.where((c)=>c.method=='thumb').length,thumbCount);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Cancel failed photo read and retry failures in View all',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,failedSavedReads:2);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-saved-photo-f0.e13')));await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='list').length,1);
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    await tester.tap(find.descendant(of:find.byType(app.LibraryGrid),matching:find.byType(Image)).first);
    await tester.pumpAndSettle();
    expect(find.text('Could not open photo'),findsOneWidget);
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final throws in [false,true]){
    testWidgets('Failed thumbnail can retry just that image (throws: $throws)',(tester)async{
      size(tester,const Size(390,844));mock(savedCount:20,failedThumb:'f0.e13',throwThumb:throws);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
      final retry=find.byKey(const ValueKey('home-retry-thumbnail-f0.e13'));
      expect(retry,findsOneWidget);
      expect(tester.getSize(retry).width,greaterThanOrEqualTo(48));
      final thumbCount=calls.where((c)=>c.method=='thumb').length;
      await tester.tap(retry);await tester.pumpAndSettle();
      expect(retry,findsNothing);
      expect(calls.where((c)=>c.method=='thumb').length,thumbCount+1);
      expect(calls.where((c)=>c.method=='saved'),isEmpty);
      expect(calls.where((c)=>c.method=='list').length,1);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Missing thumbnail does not prevent opening the saved photo',(tester)async{
    size(tester,const Size(390,844));mock(failedThumb:'a.e13');
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-retry-thumbnail-a.e13')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-saved-photo-a.e13')));await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);
    expect(calls.where((c)=>c.method=='saved').last.arguments,{'name':'a.e13','stars':true});
    await tester.pageBack();await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='list').length,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('A successful favourite save refreshes the library',(tester)async{
    size(tester,const Size(390,844));mock(starSucceeds:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-saved-photo-a.e13')));await tester.pumpAndSettle();
    await tester.tap(find.descendant(of:find.byType(app.Review),matching:find.byType(PopupMenuButton<String>)));
    await tester.pumpAndSettle();await tester.tap(find.text('Save to Favourites'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='star').length,1);
    expect(calls.where((c)=>c.method=='list').length,2);
    expect(tester.takeException(),isNull);
  });
  testWidgets('View all reuses only successful warm thumbnails for the active saved shelf',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20);app.main();await tester.pumpAndSettle();
    for(final stars in [true,false]){
      await tester.tap(find.byKey(ValueKey(stars?'home-favourites':'home-sent')));await tester.pumpAndSettle();
      final warm=calls.where((c)=>c.method=='thumb'&&c.arguments['stars']==stars)
        .map((c)=>c.arguments['name'] as String).toSet();
      expect(warm.length,greaterThanOrEqualTo(2));
      calls.clear();
      await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      final reads=calls.where((c)=>c.method=='thumb').toList();
      final duplicated=reads.where((c)=>warm.contains(c.arguments['name'])).length;
      debugPrint('FULL LIBRARY stars=$stars, warm=${warm.length}, new reads=${reads.length}, duplicate reads=$duplicated');
      expect(duplicated,0);
      expect(reads.length,greaterThan(0),reason:'Previously unseen photos are still loaded from the native store.');
      expect(calls.where((c)=>c.method=='list'&&c.arguments==stars).length,1);
      expect(find.text('20 photos'),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pageBack();await tester.pumpAndSettle();
    }
  });
  testWidgets('View all does not inherit a failed thumbnail from Home',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,failedThumb:'f0.e13',throwThumb:true);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-retry-thumbnail-f0.e13')),findsOneWidget);
    calls.clear();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length,1);
    expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f1.e13'),isEmpty);
    expect(find.byKey(const ValueKey('library-retry-thumbnail-f0.e13')),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Full library is image-first, lazy, and bounded with 89 favourites',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:89);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(find.text('89 photos'),findsOneWidget);
    final grid=find.byKey(const ValueKey('saved-library-grid'));
    final delegate=tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount,2);
    final images=find.descendant(of:grid,matching:find.byType(Image));
    expect(tester.widget<Image>(images.first).fit,BoxFit.contain);
    expect(calls.where((c)=>c.method=='thumb').length,lessThan(25));
    final pos=tester.state<ScrollableState>(find.descendant(of:grid,matching:find.byType(Scrollable))).position;
    final step=delegate.mainAxisExtent!*6;
    for(double offset=step;offset<pos.maxScrollExtent;offset+=step){
      pos.jumpTo(offset);await tester.pumpAndSettle();
    }
    pos.jumpTo(pos.maxScrollExtent);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('saved-library-photo-f88.e13')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('saved-library-photo-f88.e13')));
    await tester.pumpAndSettle();expect(find.byType(app.Review),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('saved-library-photo-f88.e13')),findsOneWidget);
    final firstReads=calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length;
    pos.jumpTo(0);await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length,firstReads+1);
    final lists=calls.where((c)=>c.method=='list').length;
    await tester.pageBack();await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='list').length,lists);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Sent library can reverse order and retry an initial list failure',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,failListCall:2);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(find.text('Could not load photos'),findsOneWidget);
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.text('20 photos'),findsOneWidget);
    final first=find.byKey(const ValueKey('saved-library-photo-s0.e13'));
    expect(first.hitTestable(),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('saved-library-sort')));await tester.pumpAndSettle();
    expect(find.text('Oldest first'),findsOneWidget);
    expect(find.byKey(const ValueKey('saved-library-photo-s19.e13')).hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final succeeds in [false,true]){
    testWidgets('Library delete confirms and reports the native outcome (success: $succeeds)',(tester)async{
      size(tester,const Size(390,844));mock(savedCount:20,removeSucceeds:succeeds);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
      await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      final menu=find.byKey(const ValueKey('saved-library-options-f0.e13'));
      Future<void> ask()async{
        await tester.tap(menu);await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
        expect(find.text('Delete this saved photo?'),findsOneWidget);
      }
      await ask();await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
      expect(calls.where((c)=>c.method=='remove'),isEmpty);
      await ask();await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
      expect(calls.where((c)=>c.method=='remove').length,1);
      expect(find.text(succeeds?'19 photos':'20 photos'),findsOneWidget);
      expect(menu,succeeds?findsNothing:findsOneWidget);
      if(!succeeds)expect(find.text('Could not delete photo. Please try again.'),findsOneWidget);
      await tester.pageBack();await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-saved-photo-f0.e13')),succeeds?findsNothing:findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Bokmål full library fits a narrow display with larger text',(tester)async{
    size(tester,const Size(320,700),scale:1.8);mock(nb:true,savedCount:20);
    app.main();await tester.pumpAndSettle();
    final favourite=find.byKey(const ValueKey('home-favourites'));
    if(favourite.evaluate().isEmpty)await tester.scrollUntilVisible(favourite,120,
      scrollable:find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(favourite);await tester.pumpAndSettle();
    await tester.tap(favourite);await tester.pumpAndSettle();
    final all=find.text('Vis alle');await tester.ensureVisible(all);await tester.pumpAndSettle();
    await tester.tap(all);await tester.pumpAndSettle();
    expect(find.text('20 bilder'),findsOneWidget);
    expect(find.byTooltip('Oppdater bilder'),findsOneWidget);
    expect(find.byTooltip('Bildevalg'),findsWidgets);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Bokmål Sent sort remains accessible at large text',(tester)async{
    size(tester,const Size(320,700),scale:1.8);mock(nb:true,savedCount:20);
    app.main();await tester.pumpAndSettle();
    final sent=find.byKey(const ValueKey('home-sent'));
    if(sent.evaluate().isEmpty)await tester.scrollUntilVisible(sent,120,
      scrollable:find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(sent);await tester.pumpAndSettle();
    await tester.tap(sent);await tester.pumpAndSettle();
    final all=find.text('Vis alle');await tester.ensureVisible(all);await tester.pumpAndSettle();
    await tester.tap(all);await tester.pumpAndSettle();
    final sort=find.byKey(const ValueKey('saved-library-sort'));
    expect(find.text('Nyeste først'),findsOneWidget);
    await tester.tap(sort);await tester.pumpAndSettle();
    expect(find.text('Eldste først'),findsOneWidget);expect(tester.takeException(),isNull);
  });
  testWidgets('Artwork-only menus identify the current project and its album',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:20,olderTags:true);
    app.main();await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final menu=find.descendant(of:gallery,matching:find.byTooltip('Project options')).first;
    if(gallery.evaluate().isEmpty)await tester.scrollUntilVisible(gallery,100,scrollable:find.descendant(
      of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(menu);await tester.pumpAndSettle();
    expect(find.text('Sunflower study'),findsNothing);
    await tester.tap(menu);await tester.pumpAndSettle();
    final heading=find.byKey(const ValueKey('project-menu-heading'));
    expect(find.descendant(of:heading,matching:find.text('Sunflower study')),findsOneWidget);
    final headingItem=find.ancestor(of:heading,matching:find.byType(PopupMenuItem<String>));
    expect(tester.widget<PopupMenuItem<String>>(headingItem).enabled,isFalse);
    await tester.tap(heading);await tester.pumpAndSettle();
    expect(heading,findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    final manage=find.text('Manage');
    await tester.ensureVisible(manage);await tester.pumpAndSettle();
    await tester.tap(manage);await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'Illustration 20');await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-p19'));
    final options=find.descendant(of:tile,matching:find.byType(PopupMenuButton<String>));
    expect(find.descendant(of:tile,matching:find.byType(Text)),findsNothing);
    await tester.tap(options);await tester.pumpAndSettle();
    expect(find.descendant(of:heading,matching:find.text('Illustration 20')),findsOneWidget);
    expect(find.descendant(of:heading,matching:find.text('Album: Archived artwork · Favourite project')),findsOneWidget);
    expect(find.text('Unfavourite'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Recent project menus edit title and album without opening Manage',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final menu=find.descendant(of:gallery,matching:find.byTooltip('Project options')).first;
    await tester.tap(menu);await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'New sunflower');await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(find.byKey(const ValueKey('home-open-project-a'))).properties.label,'New sunflower');
    expect(find.text('New sunflower'),findsNothing);
    var tags=jsonDecode(calls.where((c)=>c.method=='projectTags').last.arguments as String);
    expect(tags['a']['name'],'New sunflower');expect(tags['b']['name'],'Pastel kimono');
    await tester.tap(menu);await tester.pumpAndSettle();
    await tester.tap(find.text('Set album'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'Landscape studies');await tester.pumpAndSettle();await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    tags=jsonDecode(calls.where((c)=>c.method=='projectTags').last.arguments as String);
    expect(tags['a']['album'],'Landscape studies');
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    expect(find.widgetWithText(FilterChip,'Landscape studies'),findsOneWidget);
    expect(calls.where((c)=>c.method=='removeProject'||c.method=='copyProject'),isEmpty);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Home favourites are visible and shared with Manage filters',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    final artwork=find.byKey(const ValueKey('home-open-project-a'));
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final menu=find.descendant(of:gallery,matching:find.byTooltip('Project options')).first;
    expect(tester.widget<Semantics>(artwork).properties.label,'Sunflower study');
    await tester.tap(menu);await tester.pumpAndSettle();
    await tester.tap(find.text('Favourite'));await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(artwork).properties.label,'Sunflower study, Favourite project');
    expect(find.descendant(of:artwork,matching:find.byIcon(Icons.favorite)),findsOneWidget);
    final saved=jsonDecode(calls.where((c)=>c.method=='projectTags').last.arguments as String);
    expect(saved['a']['star'],isTrue);expect(saved['a']['name'],'Sunflower study');expect(saved['b']['name'],'Pastel kimono');
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-a'));
    expect(tile,findsOneWidget);expect(find.byKey(const ValueKey('manage-project-b')),findsNothing);
    expect(find.descendant(of:tile,matching:find.byIcon(Icons.favorite)),findsOneWidget);
    await tester.tap(find.descendant(of:tile,matching:find.byTooltip('Project options')));await tester.pumpAndSettle();
    await tester.tap(find.text('Unfavourite'));await tester.pumpAndSettle();
    expect(tile,findsNothing);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(artwork).properties.label,'Sunflower study');
    expect(tester.takeException(),isNull);
  });
  for(final throws in [false,true]){
    testWidgets('Failed favourite metadata is not shown or filtered (throws: $throws)',(tester)async{
      size(tester,const Size(390,844));mock(failTagWrite:throws,tagSucceeds:false);app.main();await tester.pumpAndSettle();
      final artwork=find.byKey(const ValueKey('home-open-project-a'));
      await tester.tap(find.byTooltip('Project options').first);await tester.pumpAndSettle();
      await tester.tap(find.text('Favourite'));await tester.pumpAndSettle();
      expect(tester.widget<Semantics>(artwork).properties.label,'Sunflower study');
      expect(find.text('Could not save project. Please try again.'),findsOneWidget);
      await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
      final tile=find.byKey(const ValueKey('manage-project-a'));
      await tester.tap(find.descendant(of:tile,matching:find.byTooltip('Project options')));await tester.pumpAndSettle();
      await tester.tap(find.text('Favourite'));await tester.pumpAndSettle();
      expect(find.descendant(of:tile,matching:find.byIcon(Icons.favorite)),findsNothing);
      await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
      expect(find.text('No matching projects'),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Manage locks competing metadata actions until acknowledgement',(tester)async{
    final response=Completer<bool>();
    size(tester,const Size(390,844));mock(tagResponse:response);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-a'));
    final menu=find.descendant(of:tile,matching:find.byType(PopupMenuButton<String>));
    await tester.tap(menu);await tester.pumpAndSettle();
    await tester.tap(find.text('Favourite'));
    await tester.pump(const Duration(milliseconds:300));
    expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isFalse);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled,isFalse);
    expect(find.descendant(of:tile,matching:find.byIcon(Icons.favorite)),findsNothing);
    expect(calls.where((c)=>c.method=='projectTags').length,1);
    response.complete(true);await tester.pumpAndSettle();
    expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
    expect(find.descendant(of:tile,matching:find.byIcon(Icons.favorite)),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Failed project rename retains the existing name',(tester)async{
    size(tester,const Size(390,844));mock(failTagWrite:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Project options').first);await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'Unsaved rename');await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(find.byKey(const ValueKey('home-open-project-a'))).properties.label,'Sunflower study');
    expect(find.text('Unsaved rename'),findsNothing);
    expect(find.text('Could not save project. Please try again.'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Saved shelves reserve artwork area while loading',(tester)async{
    final response=Completer<List<String>>();
    size(tester,const Size(390,844));mock(savedResponse:response);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pump();
    final loading=find.byKey(const ValueKey('home-saved-loading'));
    expect(loading,findsOneWidget);final reserved=tester.getSize(loading);
    response.complete(['a.e13','b.e13']);await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    expect(gallery,findsOneWidget);expect(tester.getSize(gallery).height,reserved.height);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Home language globe opens an explicit picker and saves the chosen language',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    final globe=find.byKey(const ValueKey('home-language'));
    final writes=()=>calls.where((c)=>c.method=='setLanguage');
    expect(find.byTooltip('Language: English'),findsOneWidget);
    expect(find.text('Norsk'),findsNothing);
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(find.text('Choose language'),findsOneWidget);
    final en=find.widgetWithText(ListTile,'English');
    final nb=find.widgetWithText(ListTile,'Norsk (Bokmål)');
    expect(tester.widget<ListTile>(en).selected,isTrue);
    expect(find.descendant(of:en,matching:find.text('Current language')),findsOneWidget);
    await tester.tap(en);await tester.pumpAndSettle();
    expect(writes(),isEmpty);
    await tester.tap(globe);await tester.pumpAndSettle();
    await tester.tap(nb);await tester.pumpAndSettle();
    expect(writes().length,1);expect(writes().last.arguments,'nb');
    expect(find.text('Velg bilde'),findsOneWidget);
    expect(find.byTooltip('Språk: Norsk (Bokmål)'),findsOneWidget);
    // Reopening the app reads the setting from the native catalogue.
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    app.main();await tester.pumpAndSettle();
    expect(find.byTooltip('Språk: Norsk (Bokmål)'),findsOneWidget);
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(nb).selected,isTrue);
    expect(find.descendant(of:nb,matching:find.text('Nåværende språk')),findsOneWidget);
    await tester.tap(en);await tester.pumpAndSettle();
    expect(find.text('Choose photo'),findsOneWidget);
    expect(writes().length,2);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Failed language save retains the current language at narrow size and large text',(tester)async{
    size(tester,const Size(320,700),scale:1.8);mock(languageSaveSucceeds:false);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-language')));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile,'Norsk (Bokmål)'));await tester.pumpAndSettle();
    expect(find.byTooltip('Language: English'),findsOneWidget);
    expect(find.text('Could not save language. Try again.'),findsOneWidget);
    expect(find.text('Velg bilde'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Empty saved collections show useful guidance',(tester)async{
    size(tester,const Size(390,844));mock(saved:false);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    expect(find.text('No favourites yet'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    expect(find.text('No sent photos yet'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final hasHistory in [false,true]){
    testWidgets('Other mode explains Sent without hiding direct transfer history (history: $hasHistory)',(tester)async{
      size(tester,const Size(390,844));mock(hardware:'other',saved:hasHistory,savedCount:20);
      app.main();await tester.pumpAndSettle();
      final fav=find.byKey(const ValueKey('home-favourites'));
      final sent=find.byKey(const ValueKey('home-sent'));
      final note=find.byKey(const ValueKey('home-direct-sent-only'));
      final detail=find.text('Shared images are not added to Sent. Save a prepared photo to Favourites for quick access.');
      await tester.tap(fav);await tester.pumpAndSettle();
      expect(note,findsNothing);
      await tester.tap(sent);await tester.pumpAndSettle();
      expect(note,findsOneWidget);
      expect(detail,hasHistory?findsNothing:findsOneWidget);
      expect(find.text('Photos sent to your frame appear here.'),findsNothing);
      await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('library-direct-sent-only')),hasHistory?findsOneWidget:findsNothing);
      if(hasHistory){
        expect(find.text('20 photos'),findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('saved-library-photo-s0.e13')));await tester.pumpAndSettle();
        expect(find.text('Share image'),findsOneWidget);
        expect(calls.where((c)=>c.method=='send'||c.method=='sharePhoto'),isEmpty);
      }else expect(detail,findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Other Sent guidance fits narrow Bokmål layout at large text',(tester)async{
    size(tester,const Size(320,700),scale:1.8);mock(hardware:'other',nb:true,savedCount:20);
    app.main();await tester.pumpAndSettle();
    final tab=find.byKey(const ValueKey('home-sent'));
    final scrollable=find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first;
    if(tab.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(tab,120,scrollable:scrollable);
    await tester.ensureVisible(tab);await tester.pumpAndSettle();await tester.tap(tab);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-direct-sent-only')),findsOneWidget);
    final view=find.text('Vis alle');
    if(view.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(view,120,scrollable:scrollable);
    await tester.ensureVisible(view);await tester.pumpAndSettle();await tester.tap(view);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('library-direct-sent-only')),findsOneWidget);
    expect(find.text('Kun direkte sendinger'),findsOneWidget);
    expect(find.byKey(const ValueKey('saved-library-grid')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final mode in ['Dark','Light','OLED']){
    testWidgets('Current layout remains usable on narrow screens with large text: '+mode,(tester)async{
      size(tester,const Size(320,640),scale:1.8);mock(mode:mode,recent:false);app.main();await tester.pumpAndSettle();
      final choose=find.text('Choose photo');
      if(choose.evaluate().isEmpty)await tester.scrollUntilVisible(choose,140);
      expect(choose,findsOneWidget);
      final collage=find.text('Create collage');
      if(collage.evaluate().isEmpty)await tester.scrollUntilVisible(collage,140);
      expect(collage,findsOneWidget);
      final favourites=find.byKey(const ValueKey('home-favourites'));
      if(favourites.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(favourites,120,
        scrollable:find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      await tester.tap(favourites);await tester.pumpAndSettle();
      final saved=find.byKey(const ValueKey('home-saved-gallery'));
      await tester.scrollUntilVisible(saved,100,scrollable:find.descendant(
        of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      expect(saved,findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  for(final code in ['fr','ar']){
    testWidgets('Selected Home tab stays visible after accessibility resize: $code',(tester)async{
      size(tester,const Size(390,844));mock(code:code,count:20,savedCount:20);
      app.main();await tester.pumpAndSettle();
      final sent=find.byKey(const ValueKey('home-sent'));
      await tester.tap(sent);await tester.pumpAndSettle();
      expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
      tester.view.physicalSize=const Size(320,780);
      tester.platformDispatcher.textScaleFactorTestValue=2.1;
      await tester.pumpAndSettle();
      final dashboard=find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first;
      final tabs=find.byKey(const ValueKey('home-library-tabs'));
      if(tabs.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(tabs,120,scrollable:dashboard);
      // Vertical scrolling must not incidentally reveal the selected horizontal tab.
      final frame=tester.getRect(tabs),selected=tester.getRect(sent);
      expect(selected.left,greaterThanOrEqualTo(frame.left-0.1));
      expect(selected.right,lessThanOrEqualTo(frame.right+0.1));
      expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
      final strip=find.byKey(const ValueKey('home-library-tab-scroll'));
      final position=tester.state<ScrollableState>(find.descendant(of:strip,matching:find.byType(Scrollable))).position;
      expect(position.pixels,greaterThan(0));
      // Deliberately browse back without selecting a tab. An unrelated rebuild
      // from opening/closing the language picker must not fight the swipe.
      position.jumpTo(0);await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-language')));await tester.pumpAndSettle();
      expect(find.byType(BottomSheet),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(position.pixels,closeTo(0,.1));
      expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
      final recent=find.byKey(const ValueKey('home-recent'));
      await tester.tap(recent);await tester.pumpAndSettle();
      expect(tester.widget<Semantics>(recent).properties.selected,isTrue);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Arabic artwork paging mirrors arrows and preserves shelf position',(tester)async{
    size(tester,const Size(390,844));mock(code:'ar',count:20,savedCount:20);
    app.main();await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final next=find.byKey(const ValueKey('home-recent-next'));
    final previous=find.byKey(const ValueKey('home-recent-previous'));
    final range=find.byKey(const ValueKey('home-recent-range'));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
    expect(position().axisDirection,AxisDirection.left);
    expect(tester.getCenter(next).dx,lessThan(tester.getCenter(previous).dx));
    expect((tester.widget<IconButton>(next).icon as Icon).icon!.matchTextDirection,isTrue);
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    await tester.tap(next);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    final offset=position().pixels;
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-recent')));await tester.pumpAndSettle();
    expect(position().pixels,closeTo(offset,1));
    await tester.tap(previous);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    expect(tester.takeException(),isNull);
  });

  for(final stars in [true,false]){
    for(final duringRefresh in [false,true]){
      testWidgets('Home receives current saved index without duplicate reads: $stars/$duringRefresh',(tester)async{
        var names=['old.e13','keep.e13','third.e13'];
        size(tester,const Size(390,844));
        mock(savedNames:(_)=>List.of(names));app.main();await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey(stars?'home-favourites':'home-sent')));await tester.pumpAndSettle();
        final old=find.byKey(const ValueKey('home-saved-photo-old.e13'));
        final fresh=find.byKey(const ValueKey('home-saved-photo-new.e13'));
        final keep=find.byKey(const ValueKey('home-saved-photo-keep.e13'));
        expect(old,findsOneWidget);
        expect(keep,findsOneWidget);
        if(!duringRefresh)names=['new.e13','keep.e13','third.e13'];
        await tester.tap(find.text('View all'));await tester.pumpAndSettle();
        if(duringRefresh){
          expect(find.byKey(const ValueKey('saved-library-photo-old.e13')),findsOneWidget);
          names=['new.e13','keep.e13','third.e13'];
          await tester.tap(find.byTooltip('Refresh photos'));await tester.pumpAndSettle();
        }
        expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
        expect(find.byKey(const ValueKey('saved-library-photo-old.e13')),findsNothing);
        final lists=calls.where((c)=>c.method=='list').length;
        await tester.pageBack();await tester.pumpAndSettle();
        expect(fresh,findsOneWidget);
        expect(old,findsNothing);
        expect(keep,findsOneWidget);
        expect(calls.where((c)=>c.method=='list').length,lists);
        expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='keep.e13').length,1);
        expect(tester.takeException(),isNull);
      });
    }
  }
  testWidgets('Full library refresh to empty clears old Home photos',(tester)async{
    var names=['old.e13','keep.e13'];
    size(tester,const Size(390,844));mock(savedNames:(_)=>List.of(names));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    names=[];
    await tester.tap(find.byTooltip('Refresh photos'));await tester.pumpAndSettle();
    expect(find.text('No favourites yet'),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.text('No favourites yet'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-saved-photo-old.e13')),findsNothing);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Late Home list cannot overwrite a newer full library snapshot',(tester)async{
    final older=Completer<List<String>>();
    var reads=0;
    size(tester,const Size(390,844));
    mock(savedNames:(_)=>++reads==1?older.future:['new.e13','keep.e13']);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pump();
    expect(find.byKey(const ValueKey('home-saved-loading')),findsOneWidget);
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
    older.complete(['old.e13','keep.e13']);await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-photo-new.e13')),findsOneWidget);
    expect(find.byKey(const ValueKey('home-saved-photo-old.e13')),findsNothing);
    expect(reads,2);
    expect(tester.takeException(),isNull);
  });

  for(final code in ['en','fr','ar']){
    testWidgets('Saved library failed refresh keeps photos and persistent retry: $code',(tester)async{
      var names=['old.e13','keep.e13'];
      size(tester,const Size(320,780),scale:1.8);
      mock(code:code,savedNames:(_)=>List.of(names),failListCall:3);
      app.main();await tester.pumpAndSettle();
      final fav=find.byKey(const ValueKey('home-favourites'));
      final scroll=find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first;
      if(fav.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(fav,120,scrollable:scroll);
      await tester.ensureVisible(fav);await tester.pumpAndSettle();
      await tester.tap(fav);await tester.pumpAndSettle();
      final all=find.text(app.tr('View all'));
      if(all.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(all,120,scrollable:scroll);
      await tester.ensureVisible(all);await tester.pumpAndSettle();await tester.tap(all);await tester.pumpAndSettle();
      final keep=find.byKey(const ValueKey('saved-library-photo-keep.e13'));
      expect(keep,findsOneWidget);
      await tester.tap(find.byTooltip(app.tr('Refresh photos')));await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds:10));await tester.pumpAndSettle();
      final error=find.byKey(const ValueKey('saved-library-refresh-error'));
      expect(error,findsOneWidget);
      expect(find.text(app.tr('Could not load photos')),findsOneWidget);
      expect(find.byKey(const ValueKey('saved-library-photo-old.e13')).hitTestable(),findsOneWidget);
      final grid=find.byKey(const ValueKey('saved-library-grid'));
      expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,2);
      expect(tester.getSize(grid).height,greaterThan(100));
      names=['new.e13','keep.e13'];
      await tester.tap(find.descendant(of:error,matching:find.text(app.tr('Retry'))));await tester.pumpAndSettle();
      expect(error,findsNothing);
      expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
      expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='keep.e13').length,1);
      await tester.tap(find.byType(BackButton));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-saved-photo-new.e13')),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('A failed empty-library refresh is not reported as an empty collection',(tester)async{
    var names=<String>[];
    size(tester,const Size(390,844));mock(savedNames:(_)=>List.of(names),failListCall:3);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(find.text('No favourites yet'),findsOneWidget);
    await tester.tap(find.byTooltip('Refresh photos'));await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:10));await tester.pumpAndSettle();
    expect(find.text('Could not load photos'),findsOneWidget);
    expect(find.text('No favourites yet'),findsNothing);
    names=['new.e13'];
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-photo-new.e13')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Current language stays first after choosing another installed pack',(tester)async{
    size(tester,const Size(393,851));mock(code:'vi');app.main();await tester.pumpAndSettle();
    final globe=find.byKey(const ValueKey('home-language'));
    final vietnamese=find.widgetWithText(ListTile,'Tiếng Việt');
    final japanese=find.widgetWithText(ListTile,'日本語');
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(vietnamese.hitTestable(),findsOneWidget);
    expect(tester.widget<ListTile>(vietnamese).selected,isTrue);
    await tester.tap(vietnamese);await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='setLanguage'),isEmpty);
    await tester.tap(globe);await tester.pumpAndSettle();
    final sheet=find.byType(BottomSheet);
    final scroll=find.descendant(of:sheet,matching:find.byType(Scrollable)).first;
    if(japanese.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(japanese,150,scrollable:scroll);
    await tester.ensureVisible(japanese);await tester.pumpAndSettle();
    await tester.tap(japanese);await tester.pumpAndSettle();
    expect(app.currentLanguage.code,'ja');
    expect(calls.where((c)=>c.method=='setLanguage').map((c)=>c.arguments),['ja']);
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(japanese.hitTestable(),findsOneWidget);
    expect(tester.widget<ListTile>(find.descendant(of:sheet,matching:find.byType(ListTile)).first).selected,isTrue);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Language selection after releasing editor memory can reopen the saved project',(tester)async{
    size(tester,const Size(393,851));mock(code:'vi');app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(app.tr('Home')));await tester.pumpAndSettle();
    final released=calls.indexWhere((c)=>c.method=='releaseSource');
    expect(released,greaterThan(calls.indexWhere((c)=>c.method=='saveProject')));
    expect(calls[released].arguments,1);
    final globe=find.byKey(const ValueKey('home-language'));
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile,'Tiếng Việt').hitTestable(),findsOneWidget);
    final japanese=find.widgetWithText(ListTile,'日本語');
    final scroll=find.descendant(of:find.byType(BottomSheet),matching:find.byType(Scrollable)).first;
    if(japanese.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(japanese,150,scrollable:scroll);
    await tester.ensureVisible(japanese);await tester.pumpAndSettle();
    await tester.tap(japanese);await tester.pumpAndSettle();
    expect(app.currentLanguage.code,'ja');
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    expect(find.text(app.tr('Done')),findsOneWidget);
    expect(calls.where((c)=>c.method=='openProject').length,2);
    expect(calls.where((c)=>c.method=='releaseSource').length,1);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Long project search starts at the first matching artwork',(tester)async{
    size(tester,const Size(390,844));mock(count:90);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    await tester.tap(find.byKey(const ValueKey('manage-projects-scope')));await tester.pumpAndSettle();
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
      of:grid,matching:find.byType(Scrollable)).first).position;
    position().jumpTo(position().maxScrollExtent*.70);await tester.pumpAndSettle();
    expect(position().pixels,greaterThan(500));
    await tester.enterText(find.byType(TextField),'Illustration');await tester.pumpAndSettle();
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,88);
    expect(position().pixels,0,reason:'Search must expose the first match, not retain the old deep offset.');
    expect(find.byKey(const ValueKey('manage-project-p2')).hitTestable(),findsOneWidget);
  });

  for(final code in ['en','ar']){
    testWidgets('Large Manage grid has quick return and resets sorting/search ($code)',(tester)async{
      final narrow=code=='ar';
      size(tester,narrow?const Size(320,780):const Size(393,851),scale:narrow?1.8:1);
      mock(count:90,code:code);app.main();await tester.pumpAndSettle();
      final manage=find.text(app.tr('Manage'));
      if(manage.evaluate().isEmpty)await tester.scrollUntilVisible(manage,120,scrollable:find.descendant(
        of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      await tester.ensureVisible(manage);await tester.pumpAndSettle();
      await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
      final grid=find.byKey(const ValueKey('manage-project-grid'));
      final scope=find.byKey(const ValueKey('manage-projects-scope'));
      final top=find.byTooltip(app.tr('Back to top'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
        of:grid,matching:find.byType(Scrollable)).first).position;
      Future<void> deep()async{
        position().jumpTo(position().maxScrollExtent*.8);await tester.pumpAndSettle();
        expect(position().pixels,greaterThan(position().viewportDimension));
        expect(top.hitTestable(),findsOneWidget);
      }
      expect(top,findsNothing);
      await tester.tap(scope);await tester.pumpAndSettle();
      await deep();await tester.tap(top);await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);
      expect(find.byKey(const ValueKey('manage-project-a')).hitTestable(),findsOneWidget);
      await deep();
      await tester.enterText(find.byType(TextField),'Illustration');await tester.pumpAndSettle();
      expect(position().pixels,0);expect(find.byKey(const ValueKey('manage-project-p2')).hitTestable(),findsOneWidget);
      await deep();
      final sort=find.byType(DropdownButton<String>);
      await tester.ensureVisible(sort);await tester.tap(sort.hitTestable());await tester.pumpAndSettle();
      await tester.tap(find.text(app.tr('Name')).last);await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);
      await deep();
      await tester.tap(find.byKey(const ValueKey('manage-clear-filters')).hitTestable());await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);
      expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,90);
      expect(calls.where((c)=>['removeProject','openProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
    testWidgets('Large saved photo grid jumps to the top without opening a photo ($code)',(tester)async{
      final narrow=code=='ar';
      size(tester,narrow?const Size(320,780):const Size(393,851),scale:narrow?1.8:1);
      mock(code:code,savedCount:90);app.main();await tester.pumpAndSettle();
      final tab=find.byKey(ValueKey(narrow?'home-sent':'home-favourites'));
      await tester.ensureVisible(tab);await tester.pumpAndSettle();await tester.tap(tab);await tester.pumpAndSettle();
      final all=find.text(app.tr('View all'));
      await tester.ensureVisible(all);await tester.pumpAndSettle();await tester.tap(all.hitTestable());await tester.pumpAndSettle();
      final grid=find.byKey(const ValueKey('saved-library-grid'));
      final top=find.byTooltip(app.tr('Back to top'));
      final first=find.byKey(ValueKey('saved-library-photo-${narrow?"s":"f"}0.e13'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
        of:grid,matching:find.byType(Scrollable)).first).position;
      expect(top,findsNothing);
      position().jumpTo(position().maxScrollExtent*.85);await tester.pumpAndSettle();
      expect(top.hitTestable(),findsOneWidget);
      final reads=calls.where((c)=>c.method=='thumb').length;
      await tester.tap(top);await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);expect(first.hitTestable(),findsOneWidget);
      expect(calls.where((c)=>c.method=='thumb').length-reads,lessThanOrEqualTo(16),
        reason:'Jump directly instead of loading intermediate rows.');
      expect(calls.where((c)=>['saved','remove'].contains(c.method)),isEmpty);
      expect(find.byTooltip(app.tr('Refresh photos')).hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }

  for(final code in ['en','ar']){
    testWidgets('Project search finds multilingual names and albums regardless of accent or term order ($code)',(tester)async{
      final narrow=code=='ar';
      size(tester,narrow?const Size(320,780):const Size(393,851),scale:narrow?1.8:1);
      mock(count:90,code:code,customTags:{
        'p89':{'name':'Café – Hội An','album':'Kyōto trip'},
        'p88':{'name':'Ålesund – sjø','album':'Høst'},
        'p87':{'name':'Đêm mùa hè','album':'Biển xanh'},
        'p86':{'name':'سَمَاء','album':'رحلة'},
        'p85':{'name':'桜の夜','album':'京都'},
        'p84':{'name':'दिन','album':'प्रकृति'},
        'p83':{'name':'दान','album':'प्रकृति'},
        'p82':{'name':'蓝色天空','album':'插画'},
        'p81':{'name':'Paper-cut 🌅','album':'Art'},
        'p80':{'name':'Café decomposed','album':'Notes'},
      });
      app.main();await tester.pumpAndSettle();
      final manage=find.text(app.tr('Manage'));
      if(manage.evaluate().isEmpty)await tester.scrollUntilVisible(manage,120,scrollable:find.descendant(
        of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      await tester.ensureVisible(manage);await tester.pumpAndSettle();
      await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
      final search=find.byType(TextField);
      final grid=find.byKey(const ValueKey('manage-project-grid'));
      Future<void> match(String query,String id)async{
        await tester.enterText(search,query);await tester.pumpAndSettle();
        expect(grid,findsOneWidget,reason:query);
        expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,1,reason:query);
        expect(find.byKey(ValueKey('manage-project-$id')).hitTestable(),findsOneWidget,reason:query);
      }
      await match('  kyoto   CAFE Hoi  ','p89');
      await match('host alesund sjo','p88');
      await match('bien dem mua','p87');
      await match('رحلة سماء','p86');
      await match('京都 桜','p85');
      await match('प्रकृति दिन','p84');
      await match('प्रकृति दान','p83');
      await match('插画 天空','p82');
      await match('🌅 paper cut','p81');
      await match('-','p81');
      await match('decomposed cafe','p80');
      await match('hội café kyōto','p89');
      await tester.tap(find.byTooltip(app.tr('Project options')));await tester.pumpAndSettle();
      expect(find.text('Café – Hội An'),findsOneWidget);
      expect(find.text(app.tr('Album')+': Kyōto trip'),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      await tester.enterText(search,'kyoto cafe missing');await tester.pumpAndSettle();
      expect(find.text(app.tr('No matching projects')),findsOneWidget);
      expect(calls.where((c)=>['projectTags','openProject','removeProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  for(final code in ['en','ar','ja']){
    testWidgets('Long album names leave other filters reachable ($code)',(tester)async{
      final narrow=code!='en';
      final width=narrow?320.0:393.0;
      final name=code=='ar'?'رحلة طويلة إلى مدينة جميلة بين الجبال والبحر والحدائق والزهور':
        code=='ja'?'京都の旅行で撮影した美しい景色と庭園と花のイラスト作品':
        'Illustrations from the long summer journey through mountains and seaside gardens';
      const short='Art';
      size(tester,Size(width,narrow?780:851),scale:narrow?1.8:1);
      mock(count:90,code:code,customTags:{
        'a':{'name':'Sunflower study','album':name},
        'b':{'name':'Pastel kimono','album':short},
      });
      app.main();await tester.pumpAndSettle();
      final manage=find.text(app.tr('Manage'));
      await tester.ensureVisible(manage);await tester.pumpAndSettle();
      await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
      final longChip=find.widgetWithText(FilterChip,name);
      final shortChip=find.widgetWithText(FilterChip,short);
      final grid=find.byKey(const ValueKey('manage-project-grid'));
      expect(longChip,findsOneWidget);
      expect(tester.getSize(longChip).width,lessThanOrEqualTo(width*.67),
        reason:'One album must not consume the entire horizontal strip.');
      await tester.ensureVisible(longChip);await tester.pumpAndSettle();
      expect(longChip.hitTestable(),findsOneWidget);
      expect(find.byTooltip(name),findsOneWidget);
      await tester.longPress(longChip);await tester.pumpAndSettle();
      expect(find.text(name),findsNWidgets(2),reason:'Long press reveals the complete album name.');
      expect(tester.widget<FilterChip>(longChip).selected,isFalse);
      await tester.pump(const Duration(seconds:2));await tester.pumpAndSettle();
      await tester.tap(longChip);await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(longChip).selected,isTrue);
      expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,1);
      expect(find.byKey(const ValueKey('manage-project-a')).hitTestable(),findsOneWidget);
      if(shortChip.evaluate().isEmpty)await tester.scrollUntilVisible(shortChip,100,
        scrollable:find.descendant(of:find.byType(ListView),matching:find.byType(Scrollable)).first);
      await tester.ensureVisible(shortChip);await tester.pumpAndSettle();
      await tester.tap(shortChip.hitTestable());await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(shortChip).selected,isTrue);
      expect(find.byKey(const ValueKey('manage-project-b')).hitTestable(),findsOneWidget);
      expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,1);
      expect(calls.where((c)=>['projectTags','openProject','removeProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  testWidgets('Manage opens a searched project before re-reading library index',(tester)async{
    size(tester,const Size(393,851));mock(count:90,lazyProjects:true);app.main();await tester.pumpAndSettle();
    int lists()=>calls.where((c)=>c.method=='projects').length;
    expect(lists(),1);
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'Illustration 90');await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-p89'));
    final artwork=find.descendant(of:tile,matching:find.byType(Image));
    await tester.tap(artwork);await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(calls.where((c)=>c.method=='openProject').map((c)=>c.arguments),['p89']);
    expect(lists(),1,reason:'Do not scan 90 project records on the critical path into the editor.');
    await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
    expect(lists(),2,reason:'Refresh on return after the edit instead.');
    expect(find.text('90 projects'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Manage opening failure refreshes only after cancelled retry',(tester)async{
    size(tester,const Size(393,851));mock(count:20,projectReadFailure:'throw',failProjectListCall:2);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-a'));
    await tester.tap(find.descendant(of:tile,matching:find.byType(Image)));await tester.pumpAndSettle();
    expect(find.text('Could not open project'),findsOneWidget);
    expect(calls.where((c)=>c.method=='projects').length,1,
      reason:'Opening the selected project is the first native operation.');
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='projects').length,2);
    expect(find.text('Could not load projects'),findsOneWidget);
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.text('20 projects'),findsOneWidget);
    expect(tester.widget<Semantics>(find.byKey(const ValueKey('home-open-project-a'))).properties.enabled,isTrue);
    expect(calls.where((c)=>['removeProject','saveProject'].contains(c.method)),isEmpty);
    expect(tester.takeException(),isNull);
  });

  for(final code in ['en','ar','ja']){
    testWidgets('Saved library status remains readable in compact windows ($code)',(tester)async{
      var names=<String>[];
      size(tester,const Size(393,851),scale:1);
      mock(code:code,hardware:'other',savedNames:(_)=>List.of(names),failListCall:3);
      app.main();await tester.pumpAndSettle();
      final sent=find.byKey(const ValueKey('home-sent'));
      await tester.ensureVisible(sent);await tester.tap(sent);await tester.pumpAndSettle();
      final all=find.text(app.tr('View all'));
      await tester.ensureVisible(all);await tester.tap(all.hitTestable());await tester.pumpAndSettle();
      expect(find.text(app.tr('No sent photos yet')),findsOneWidget);
      // A phone in split-screen or a compact landscape window.
      tester.view.physicalSize=code=='ja'?const Size(851,275):const Size(393,265);
      tester.platformDispatcher.textScaleFactorTestValue=2.2;
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull,reason:'The empty-library explanation must not overflow.');
      final detail=find.text(app.tr('Shared images are not added to Sent. Save a prepared photo to Favourites for quick access.'));
      expect(detail,findsOneWidget);
      await tester.ensureVisible(detail);await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(app.tr('Refresh photos')));await tester.pumpAndSettle();
      expect(find.text(app.tr('Could not load photos')),findsOneWidget);
      expect(tester.takeException(),isNull,reason:'The retry action must be accessible at large text sizes.');
      final retry=find.text(app.tr('Retry'));
      await tester.ensureVisible(retry);await tester.pumpAndSettle();
      expect(retry.hitTestable(),findsOneWidget);
      names=['new.e13'];
      await tester.tap(retry);
      tester.view.physicalSize=const Size(393,851);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
      expect(calls.where((c)=>c.method=='saved'||c.method=='remove'),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  for(final manage in [true,false]){
    testWidgets('Full library keeps the browsed row during rotation (Manage: $manage)',(tester)async{
      size(tester,const Size(393,851));mock(count:90,savedCount:90);app.main();await tester.pumpAndSettle();
      if(manage){
        await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('manage-projects-scope')));await tester.pumpAndSettle();
      }else{
        await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
        await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      }
      final grid=find.byKey(ValueKey(manage?'manage-project-grid':'saved-library-grid'));
      final anchor=find.byKey(ValueKey(manage?'manage-project-p40':'saved-library-photo-f40.e13'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
        of:grid,matching:find.byType(Scrollable)).first).position;
      SliverGridDelegateWithFixedCrossAxisCount geometry()=>
        tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      final initial=geometry();
      final initialStride=initial.mainAxisExtent!+initial.mainAxisSpacing;
      position().jumpTo((40~/initial.crossAxisCount+.08)*initialStride);
      await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget);
      tester.view.physicalSize=const Size(851,393);
      await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget,reason:'Rotation must not jump to an unrelated artwork.');
      final rotated=geometry();
      expect(position().pixels,closeTo((40~/rotated.crossAxisCount+.08)*(rotated.mainAxisExtent!+rotated.mainAxisSpacing),1));
      tester.view.physicalSize=const Size(393,851);
      await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget);
      expect(position().pixels,closeTo((40~/initial.crossAxisCount+.08)*initialStride,1));
      tester.platformDispatcher.textScaleFactorTestValue=1.8;
      await tester.pumpAndSettle();
      final enlarged=geometry();
      expect(anchor.hitTestable(),findsOneWidget,reason:'Changing text size should also retain the browsed item.');
      expect(position().pixels,closeTo((40~/enlarged.crossAxisCount+.08)*(enlarged.mainAxisExtent!+enlarged.mainAxisSpacing),1));
      await tester.tap(find.byTooltip('Back to top'));await tester.pumpAndSettle();
      expect(position().pixels,0);
      expect(calls.where((c)=>['openProject','saved','removeProject','remove'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  for(final stars in [true,false]){
    testWidgets('Saved collection refresh keeps the browsed photo when entries change ($stars)',(tester)async{
      var names=[for(int i=0;i<90;i++)'photo$i.e13'];
      size(tester,const Size(393,851));mock(savedNames:(_)=>List.of(names),removeSucceeds:true);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey(stars?'home-favourites':'home-sent')));await tester.pumpAndSettle();
      await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      final grid=find.byKey(const ValueKey('saved-library-grid'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(of:grid,matching:find.byType(Scrollable)).first).position;
      final geom=tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      final stride=geom.mainAxisExtent!+geom.mainAxisSpacing;
      final anchor=find.byKey(const ValueKey('saved-library-photo-photo40.e13'));
      final refresh=find.byTooltip('Refresh photos');
      position().jumpTo((40~/geom.crossAxisCount+.10)*stride);await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget);
      names=[for(int i=0;i<10;i++)'fresh$i.e13',...names];
      await tester.tap(refresh);await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget,reason:'New entries should not push the browsed photo out of view.');
      expect(position().pixels,closeTo((50~/geom.crossAxisCount+.10)*stride,1));
      names=names.where((n)=>!n.startsWith('fresh')&&n!='photo40.e13').toList();
      await tester.tap(refresh);await tester.pumpAndSettle();
      expect(anchor,findsNothing);
      final next=find.byKey(const ValueKey('saved-library-photo-photo41.e13'));
      expect(next.hitTestable(),findsOneWidget,reason:'Use the nearest surviving artwork if the anchor was removed.');
      expect(position().pixels,closeTo((40~/geom.crossAxisCount+.10)*stride,1));
      await tester.tap(find.byTooltip('Back to top'));await tester.pumpAndSettle();
      names=['latest.e13',...names];
      await tester.tap(refresh);await tester.pumpAndSettle();
      expect(position().pixels,0,reason:'At the top, show newly inserted photos.');
      expect(find.byKey(const ValueKey('saved-library-photo-latest.e13')).hitTestable(),findsOneWidget);
      expect(calls.where((c)=>['saved','remove'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  testWidgets('Manage keeps the browsed row after deleting earlier projects',(tester)async{
    size(tester,const Size(393,851));mock(count:90,removeProjectSucceeds:true);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('manage-projects-scope')));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    Finder tile(String id)=>find.byKey(ValueKey('manage-project-$id'));
    Finder image(String id)=>find.descendant(of:tile(id),matching:find.byType(Image));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
      of:grid,matching:find.byType(Scrollable)).first).position;
    final geom=tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    final stride=geom.mainAxisExtent!+geom.mainAxisSpacing;
    expect(geom.crossAxisCount,4);
    await tester.longPress(image('a'));await tester.pumpAndSettle();
    for(final id in ['b','p2','p3']){
      await tester.tap(image(id));await tester.pumpAndSettle();
    }
    expect(find.text('4 selected'),findsOneWidget);
    position().jumpTo((40~/geom.crossAxisCount+.1)*stride);await tester.pumpAndSettle();
    expect(tile('p40').hitTestable(),findsOneWidget);
    await tester.tap(find.byTooltip('Delete selected'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    expect(position().pixels,closeTo((36~/geom.crossAxisCount+.1)*stride,1));
    expect(tile('p40').hitTestable(),findsOneWidget);
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,86);
    expect(calls.where((c)=>c.method=='removeProject').map((c)=>c.arguments),['a','b','p2','p3']);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Manage keeps the active album and nearest artwork after moving a project',(tester)async{
    size(tester,const Size(393,851));mock(count:90,customTags:{
      'a':{'name':'Sunflower study','album':'Landscape'},'b':{'name':'Pastel kimono','album':'Landscape'},
      for(var i=2;i<70;i++)'p$i':{'name':'Illustration ${i+1}','album':'Landscape'},
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final album=find.widgetWithText(FilterChip,'Landscape');
    await tester.tap(album);await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    Finder tile(String id)=>find.byKey(ValueKey('manage-project-$id'));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
      of:grid,matching:find.byType(Scrollable)).first).position;
    final geom=tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    final stride=geom.mainAxisExtent!+geom.mainAxisSpacing;
    position().jumpTo((40~/geom.crossAxisCount+.1)*stride);await tester.pumpAndSettle();
    await tester.tap(find.descendant(of:tile('p40'),matching:find.byTooltip('Project options')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set album'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'Other');await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(album).selected,isTrue);
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,69);
    expect(tile('p40'),findsNothing);
    expect(tile('p41').hitTestable(),findsOneWidget);
    expect(position().pixels,closeTo((40~/geom.crossAxisCount+.1)*stride,1));
    expect(tester.takeException(),isNull);
  });
  testWidgets('Manage bulk selection respects the current listed scope',(tester)async{
    size(tester,const Size(393,851));mock(count:90,removeProjectSucceeds:true,customTags:{
      'a':{'name':'Sunflower study','album':'Trip'},
      for(var i=80;i<90;i++)'p$i':{'name':'Illustration ${i+1}','album':'Trip'},
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    Finder image(String id)=>find.descendant(of:find.byKey(ValueKey('manage-project-$id')),matching:find.byType(Image));
    final all=find.byTooltip('Select all listed projects');
    expect(all,findsNothing);
    await tester.longPress(image('a'));await tester.pumpAndSettle();
    await tester.tap(all);await tester.pumpAndSettle();
    expect(find.text('24 selected'),findsOneWidget);
    expect(tester.widget<IconButton>(find.byKey(const ValueKey('manage-select-listed'))).onPressed,isNull);
    expect(calls.where((c)=>c.method=='removeProject'),isEmpty);
    await tester.tap(find.byTooltip('Delete selected'));await tester.pumpAndSettle();
    expect(find.text('Delete 24 projects?'),findsOneWidget);
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='removeProject'),isEmpty);
    await tester.tap(find.byTooltip('Clear selection'));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip,'Trip'));await tester.pumpAndSettle();
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,11);
    await tester.longPress(image('a'));await tester.pumpAndSettle();
    await tester.tap(all);await tester.pumpAndSettle();
    expect(find.text('11 selected'),findsOneWidget);
    await tester.tap(find.byTooltip('Delete selected'));await tester.pumpAndSettle();
    expect(find.text('Delete 11 projects?'),findsOneWidget);
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='removeProject').map((c)=>c.arguments).toSet(),
      {'a',for(var i=80;i<90;i++)'p$i'});
    expect(find.text('24 / 79 projects'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Manage bulk selection is accessible on a narrow large-text phone',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:30);
    app.main();await tester.pumpAndSettle();
    final manage=find.text('Manage');
    await tester.ensureVisible(manage);await tester.pumpAndSettle();
    await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
    final artwork=find.descendant(of:find.byKey(const ValueKey('manage-project-a')),matching:find.byType(Image));
    await tester.ensureVisible(artwork);await tester.longPress(artwork);await tester.pumpAndSettle();
    final all=find.byTooltip('Select all listed projects');
    expect(all.hitTestable(),findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('manage-select-listed'))).shortestSide,greaterThanOrEqualTo(48));
    await tester.tap(all);await tester.pumpAndSettle();
    expect(find.text('24 selected'),findsOneWidget);
    expect(find.byTooltip('Clear selection').hitTestable(),findsOneWidget);
    expect(find.byTooltip('Delete selected').hitTestable(),findsOneWidget);
    expect(calls.where((c)=>c.method=='removeProject'),isEmpty);
    expect(tester.takeException(),isNull);
  });
  for(final fail in [false,true]){
    testWidgets('Manage selected album saves atomically and retains selection on error ($fail)',(tester)async{
      size(tester,const Size(393,851));mock(count:6,tagSucceeds:!fail,customTags:{
        'a':{'name':'Sunflower study','album':'Old','star':true},
        'b':{'name':'Pastel kimono','album':'Old'},
        'p2':{'name':'Illustration 3','album':'Old'},
        'p3':{'name':'Illustration 4','album':'Keep'},
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip,'Old'));await tester.pumpAndSettle();
      Finder image(String id)=>find.descendant(of:find.byKey(ValueKey('manage-project-$id')),matching:find.byType(Image));
      await tester.longPress(image('a'));await tester.pumpAndSettle();
      await tester.tap(image('b'));await tester.pumpAndSettle();
      final action=find.byKey(const ValueKey('manage-set-selected-album'));
      await tester.tap(action);await tester.pumpAndSettle();
      expect(find.text('Set album for selection (2)'),findsOneWidget);
      await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
      expect(calls.where((c)=>c.method=='projectTags'),isEmpty);
      expect(find.text('2 selected'),findsOneWidget);
      await tester.tap(action);await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField),'New');await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));await tester.pumpAndSettle();
      final writes=calls.where((c)=>c.method=='projectTags').toList();
      expect(writes.length,1);
      final tags=jsonDecode(writes.single.arguments as String);
      expect(tags['a'],{'name':'Sunflower study','album':'New','star':true});
      expect(tags['b']['album'],'New');expect(tags['p2']['album'],'Old');expect(tags['p3']['album'],'Keep');
      expect(calls.where((c)=>c.method=='removeProject'),isEmpty);
      if(fail){
        expect(find.text('2 selected'),findsOneWidget);
        expect(image('a'),findsOneWidget);expect(image('b'),findsOneWidget);
        expect(find.text('Could not save project. Please try again.'),findsOneWidget);
      }else{
        expect(find.byKey(const ValueKey('manage-selected-count')),findsNothing);
        expect(tester.widget<FilterChip>(find.widgetWithText(FilterChip,'Old')).selected,isTrue);
        expect(image('a'),findsNothing);expect(image('b'),findsNothing);expect(image('p2'),findsOneWidget);
      }
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Bulk album action fits narrow large-text layout',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:30);
    app.main();await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Manage'));await tester.pumpAndSettle();
    await tester.tap(find.text('Manage').hitTestable());await tester.pumpAndSettle();
    final artwork=find.descendant(of:find.byKey(const ValueKey('manage-project-a')),matching:find.byType(Image));
    await tester.ensureVisible(artwork);await tester.longPress(artwork);await tester.pumpAndSettle();
    final action=find.byKey(const ValueKey('manage-set-selected-album'));
    expect(action.hitTestable(),findsOneWidget);
    await tester.tap(action);await tester.pumpAndSettle();
    expect(find.text('Set album for selection (1)'),findsOneWidget);
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(find.text('1 selected'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Mixed album selection requires an explicit removal action', (tester)async{
    size(tester,const Size(393,851));mock(count:4,customTags:{
      'a':{'name':'Sunflower study','album':'Old','star':true},
      'b':{'name':'Pastel kimono','album':'Other'},
      'p2':{'name':'Illustration 3','album':'Old'},
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    Finder image(String id)=>find.descendant(of:find.byKey(ValueKey('manage-project-$id')),matching:find.byType(Image));
    await tester.longPress(image('a'));await tester.pumpAndSettle();
    await tester.tap(image('b'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('manage-set-selected-album')));await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Save')).onPressed,isNull);
    expect(calls.where((c)=>c.method=='projectTags'),isEmpty);
    await tester.tap(find.text('Remove from albums'));await tester.pumpAndSettle();
    final writes=calls.where((c)=>c.method=='projectTags').toList();
    expect(writes.length,1);final tags=jsonDecode(writes.single.arguments as String);
    expect(tags['a'],{'name':'Sunflower study','star':true});
    expect(tags['b'],{'name':'Pastel kimono'});
    expect(tags['p2']['album'],'Old');
    expect(find.byKey(const ValueKey('manage-selected-count')),findsNothing);
    expect(calls.where((c)=>c.method=='removeProject'),isEmpty);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Home album picker reuses existing album names without typing',(tester)async{
    size(tester,const Size(393,851));mock(count:6,customTags:{
      'b':{'name':'Pastel kimono','album':'Café sketches','star':true},
      'p2':{'name':'Illustration 3','album':'Daylight'},
    });
    app.main();await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    await tester.tap(find.descendant(of:gallery,matching:find.byTooltip('Project options')).first);
    await tester.pumpAndSettle();await tester.tap(find.text('Set album'));await tester.pumpAndSettle();
    final choice=find.byKey(const ValueKey('album-choice-Café sketches'));
    expect(choice.hitTestable(),findsOneWidget);
    expect(tester.getSize(choice).height,greaterThanOrEqualTo(48));
    expect(tester.widget<TextField>(find.descendant(of:find.byType(TextFormField),matching:find.byType(TextField))).autofocus,isFalse);
    await tester.tap(choice);await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='projectTags'),isEmpty);
    await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    final writes=calls.where((c)=>c.method=='projectTags').toList();
    expect(writes.length,1);final tags=jsonDecode(writes.single.arguments as String);
    expect(tags['a']['album'],'Café sketches');expect(tags['a']['name'],'Sunflower study');
    expect(tags['b'],{'name':'Pastel kimono','album':'Café sketches','star':true});
    expect(tester.takeException(),isNull);
  });
  testWidgets('Bulk album picker finds accents in large libraries at narrow size',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:30,customTags:{
      'a':{'name':'Sunflower study','album':'Existing'},
      'b':{'name':'Pastel kimono','album':'Existing'},
      for(var i=2;i<28;i++)'p$i':{'name':'Illustration ${i+1}','album':'Album $i'},
      'p28':{'name':'Art','album':'Café · outdoor art'},
    });
    app.main();await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Manage'));await tester.pumpAndSettle();
    await tester.tap(find.text('Manage').hitTestable());await tester.pumpAndSettle();
    final artwork=find.descendant(of:find.byKey(const ValueKey('manage-project-a')),matching:find.byType(Image));
    await tester.ensureVisible(artwork);await tester.longPress(artwork);await tester.pumpAndSettle();
    final action=find.byKey(const ValueKey('manage-set-selected-album'));
    await tester.tap(action);await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'cafe');await tester.pumpAndSettle();
    final choice=find.byKey(const ValueKey('album-choice-Café · outdoor art'));
    await tester.ensureVisible(choice);await tester.pumpAndSettle();
    expect(choice.hitTestable(),findsOneWidget);
    await tester.tap(choice);await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='projectTags'),isEmpty);
    await tester.ensureVisible(find.text('Save'));await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    final writes=calls.where((c)=>c.method=='projectTags').toList();
    expect(writes.length,1);final tags=jsonDecode(writes.single.arguments as String);
    expect(tags['a']['album'],'Café · outdoor art');expect(tags['b']['album'],'Existing');
    expect(tester.takeException(),isNull);
  });

  for(final fail in [false,true]){
    testWidgets('Manage bulk favourites add mixed selection atomically ($fail)',(tester)async{
      size(tester,const Size(393,851));mock(count:6,tagSucceeds:!fail,customTags:{
        'a':{'name':'Sunflower study','album':'Old','star':true},
        'b':{'name':'Pastel kimono','album':'Other'},
        'p2':{'name':'Illustration 3','album':'Old'},
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
      Finder art(String id)=>find.descendant(of:find.byKey(ValueKey('manage-project-$id')),matching:find.byType(Image));
      await tester.longPress(art('a'));await tester.pumpAndSettle();
      await tester.tap(art('b'));await tester.pumpAndSettle();
      final action=find.byKey(const ValueKey('manage-set-selected-favourites'));
      expect(find.descendant(of:action,matching:find.text('Favourite')),findsOneWidget);
      await tester.tap(action);await tester.pumpAndSettle();
      final writes=calls.where((c)=>c.method=='projectTags').toList();
      expect(writes.length,1);final tags=jsonDecode(writes.single.arguments as String);
      expect(tags['a'],{'name':'Sunflower study','album':'Old','star':true});
      expect(tags['b'],{'name':'Pastel kimono','album':'Other','star':true});
      expect(tags['p2'],{'name':'Illustration 3','album':'Old'});
      if(fail){
        expect(find.text('2 selected'),findsOneWidget);
        expect(find.text('Could not save project. Please try again.'),findsOneWidget);
      }else{
        expect(find.byKey(const ValueKey('manage-selected-count')),findsNothing);
        await tester.longPress(art('a'));await tester.pumpAndSettle();
        await tester.tap(art('b'));await tester.pumpAndSettle();
        expect(find.descendant(of:action,matching:find.text('Unfavourite')),findsOneWidget);
        await tester.tap(action);await tester.pumpAndSettle();
        final updated=jsonDecode(calls.where((c)=>c.method=='projectTags').last.arguments as String);
        expect(updated['a'],{'name':'Sunflower study','album':'Old'});
        expect(updated['b'],{'name':'Pastel kimono','album':'Other'});
        expect(updated['p2'],{'name':'Illustration 3','album':'Old'});
      }
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Bulk favourite is accessible in narrow large text Manage',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:30);
    app.main();await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Manage'));await tester.pumpAndSettle();
    await tester.tap(find.text('Manage').hitTestable());await tester.pumpAndSettle();
    final artwork=find.descendant(of:find.byKey(const ValueKey('manage-project-a')),matching:find.byType(Image));
    await tester.ensureVisible(artwork);await tester.longPress(artwork);await tester.pumpAndSettle();
    final action=find.byKey(const ValueKey('manage-set-selected-favourites'));
    expect(action.hitTestable(),findsOneWidget);
    await tester.tap(action);await tester.pumpAndSettle();
    expect(jsonDecode(calls.where((c)=>c.method=='projectTags').single.arguments as String)['a']['star'],isTrue);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Long Bokmål bulk favourite labels remain reachable with large text',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:30,nb:true,customTags:{
      'a':{'name':'Sunflower study','star':true},
    });
    app.main();await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Administrer'));await tester.pumpAndSettle();
    await tester.tap(find.text('Administrer').hitTestable());await tester.pumpAndSettle();
    final artwork=find.descendant(of:find.byKey(const ValueKey('manage-project-a')),matching:find.byType(Image));
    await tester.ensureVisible(artwork);await tester.longPress(artwork);await tester.pumpAndSettle();
    final action=find.byKey(const ValueKey('manage-set-selected-favourites'));
    expect(action.hitTestable(),findsOneWidget);
    expect(find.descendant(of:action,matching:find.text('Fjern fra favoritter')),findsOneWidget);
    await tester.tap(action);await tester.pumpAndSettle();
    final tags=jsonDecode(calls.where((c)=>c.method=='projectTags').single.arguments as String);
    expect(tags['a'],{'name':'Sunflower study'});
    expect(tester.takeException(),isNull);
  });

}
