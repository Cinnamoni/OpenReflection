// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'image_fixture.dart';

// Each suite gets fresh mutable state and mock handlers; bytes are decoded once.
class HomeRefinementFixture {
  HomeRefinementFixture(){
    TestWidgetsFlutterBinding.ensureInitialized();
    setUpAll(() async {await app.loadLanguagePacks();});
    setUp(()=>app.norwegian=false);
    tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  }
  late final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final png=onePixelPng();
  final calls=<MethodCall>[];
  Future<Uint8List?> Function(String)? homeOriginal;
  Uint8List? recoveryPng;
  // The saved-photo route now waits for the actual PNG. Allow the engine's
  // async codec to finish before advancing the route's fake clock.
  Future<void> settleSavedReview(WidgetTester tester)async{
    await tester.pump();
    for(int i=0;i<12&&find.byType(app.Review).evaluate().isEmpty;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:40)));
      await tester.pump();
    }
    expect(find.byType(app.Review),findsOneWidget);
    await tester.pumpAndSettle();
  }

  void mock({String mode='Dark',String hardware='skipper',bool recent=true,bool saved=true,int count=2,bool olderTags=false,int savedCount=2,Completer<List<String>>? savedResponse,FutureOr<List<String>> Function(bool stars)? savedNames,bool failTagWrite=false,bool tagSucceeds=true,Completer<bool>? tagResponse,int failedSavedReads=0,bool throwSavedRead=false,String? failedThumb,bool throwThumb=false,Completer<Uint8List>? heldThumbs,Future<Uint8List?> Function(String)? thumbReply,bool starSucceeds=false,bool nb=false,bool proEdit=false,String? code,bool languageSaveSucceeds=true,int failListCall=0,bool removeSucceeds=false,bool lazyProjects=false,String? failProjectThumb,bool recoverProjectThumb=false,bool nullProjectThumb=false,bool changeProjectRevision=false,int failProjectListCall=0,bool nullProjectList=false,Completer<List<dynamic>?>? projectsResponse,bool removeProjectSucceeds=false,String? rejectProjectDelete,String? projectReadFailure,bool pinReadFails=false,bool saveProjectSucceeds=true,String? photoPickFailure,String? photoSourceFailure,Map<String,Map<String,Object>>? customTags,String? animationMode,String? renderBudget,List? workingSource,Completer<Map?>? draftReply,Completer<Map?>? renderReply,String? libraryIndex}){
    calls.clear();
    var currentCode=code??(nb?'nb':'en');
    final deleted=<String>{},deletedProjects=<String>{};var lists=0,projectLists=0,projectOpens=0,sourceReads=0,photoPicks=0;
    String? cachedTags;
    String tags()=>jsonEncode({'a':{'name':'Sunflower study'},'b':{'name':'Pastel kimono'},
          for(int i=2;i<count;i++)'p$i':{'name':'Illustration ${i+1}',
            if(olderTags&&i==count-1)'album':'Archived artwork',
            if(olderTags&&i==count-1)'star':true},...?customTags});
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      if(call.method=='homeOriginal'&&homeOriginal!=null)return homeOriginal!(call.arguments as String);
      if(call.method=='desktopThumbnailSource')return recoveryPng;
      if(call.method=='catalog')return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,'norwegian':currentCode=='nb','languageCode':currentCode,
        'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
        'projectTags':customTags==null?(cachedTags??=tags()):tags()};
      if(call.method=='settings')return {'presets':'{}','hardware':hardware,'appearance':mode,
        if(proEdit)'proEdit':true,
        if(animationMode!=null)'animationMode':animationMode,
        if(animationMode!=null)'motionConstrained':false,
        if(renderBudget!=null)'renderBudget':renderBudget,
        if(renderBudget=='Power saving')'constrained':true};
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
        return workingSource??[11,800,1000,1];
      }
      if(call.method=='inkProof'&&pinReadFails)throw PlatformException(code:'pin_read_failed');
      if(call.method=='draft')return draftReply!=null?draftReply.future:{'texture':22};
      if(call.method=='render')return renderReply!=null?renderReply.future:{'texture':33,'thumb':png};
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
      if(call.method=='libraryIndex')return libraryIndex;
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
      if(call.method=='thumb'&&thumbReply!=null)return thumbReply(call.arguments['name'] as String);
      if(call.method=='thumb'&&heldThumbs!=null)return heldThumbs.future;
      if(call.method=='thumb'||call.method=='saved')return png;
      return null;
    });
  }
  void size(WidgetTester tester,Size value,{double scale=1}){
    tester.view.physicalSize=value;tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=scale;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
}
