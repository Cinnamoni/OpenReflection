// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  const a='1234567890123456',b='1234567890123457',viewId='1234567890123458';
  Finder by(String key)=>find.byKey(ValueKey(key));
  for(final (language,scale,density,ratio) in [
    ('en',1.0,'Comfortable',1.25),('ar',2.0,'Compact',2.0),
  ])testWidgets('Windows Library removal review protects artwork and saved views ($language,$density)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    const wide=Size(1280,900);
    f.size(tester,wide);
    tester.view.devicePixelRatio=ratio;
    tester.view.physicalSize=wide*ratio;
    final tags={a:{'name':'Ink study'},b:{'name':'Still life'}};
    final projects=[a,b];
    final trash=<Map<String,dynamic>>[];
    final views=[app.DesktopSmartCollection(id:viewId,name:'Saved study',scope:0,
      order:'Recent',rules:const {}).toJson()];
    final writes=<MethodCall>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':jsonEncode(tags),'languageCode':language};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Light','animationMode':'Off'};
        case 'desktopVisual':return jsonEncode({'style':'Shared','density':density});
        case 'projects':return [for(final id in projects)[id,1700000000000,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':tags,'trash':trash,'photos':[],'browse':{}});
        case 'list':return [];
        case 'thumb':return f.png;
        case 'libraryEdit':return jsonEncode(app.editorDefaults(1));
        case 'libraryBrowse':return true;
        case 'desktopLibraryClassification':return '{}';
        case 'desktopSmartCollections':return jsonEncode(views);
        case 'removeDesktopSmartCollection':
          writes.add(call);views.clear();return jsonEncode(views);
        case 'libraryTrash':
          writes.add(call);final id=call.arguments['id'] as String;
          projects.remove(id);
          trash.add({'kind':'project','id':id,'token':'trash-$id','date':1700000000000,'tags':tags[id]});
          return 'trash-$id';
        case 'libraryPurge':
          writes.add(call);trash.removeWhere((row)=>row['token']==call.arguments);return true;
        case 'render':case 'draft':case 'saveProject':case 'libraryRestore':
          writes.add(call);return null;
      }
      return null;
    });
    final dialog=by('windows-library-removal-dialog'),cancel=by('windows-library-removal-cancel');
    final confirm=by('windows-library-removal-confirm'),smartConfirm=by('windows-smart-remove-confirm');
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> shortView(Finder action)async{
      tester.platformDispatcher.textScaleFactorTestValue=scale;
      tester.view.physicalSize=(scale==2?const Size(460,310):const Size(900,640))*ratio;
      await tester.pumpAndSettle();
      expect(dialog,findsOneWidget);
      final theme=Theme.of(tester.element(dialog));
      expect(theme.visualDensity.vertical,density=='Compact'?-1:0);
      expect(Directionality.of(tester.element(dialog)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
      await tester.ensureVisible(cancel);await tester.pumpAndSettle();
      expect(cancel.hitTestable(),findsOneWidget);
      await tester.ensureVisible(action);await tester.pumpAndSettle();
      expect(action.hitTestable(),findsOneWidget);
      expect(tester.getSize(action).height,greaterThanOrEqualTo(density=='Compact'?34:38));
      expect(tester.takeException(),isNull);
    }
    Future<void> fullView()async{
      tester.platformDispatcher.textScaleFactorTestValue=1;
      tester.view.physicalSize=wide*ratio;await tester.pumpAndSettle();
    }
    Future<void> selectAndDelete()async{
      await tester.longPress(by('record-project/$a'));await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);await tester.pumpAndSettle();
      expect(dialog,findsOneWidget);
    }
    try{
      app.main();await tester.pumpAndSettle();
      await tap(by('windows-home-library'));
      await selectAndDelete();
      expect(writes,isEmpty);
      // Cancel is the default keyboard action; Enter must never delete.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      expect(dialog,findsNothing);expect(writes,isEmpty);expect(projects,[a,b]);
      await selectAndDelete();await shortView(confirm);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
      expect(dialog,findsNothing);expect(writes,isEmpty);await fullView();
      await selectAndDelete();await shortView(confirm);await tap(confirm);
      expect(writes.map((c)=>c.method),['libraryTrash']);
      expect(writes.single.arguments,{'kind':'project','id':a});
      expect(projects,[b]);await fullView();

      // A permanent purge is distinct from ordinary trash and uses an error
      // role, while still reserving cancellation and explicit confirmation.
      await tap(by('windows-library-trash'));
      final empty=find.widgetWithText(TextButton,app.tr('Empty trash'));
      await tap(empty);await shortView(confirm);
      final button=tester.widget<FilledButton>(confirm);
      final colors=Theme.of(tester.element(confirm)).colorScheme;
      expect(button.style!.backgroundColor!.resolve({}),colors.error);
      expect(button.style!.foregroundColor!.resolve({}),colors.onError);
      await tap(cancel);
      expect(trash.single['token'],'trash-$a');expect(writes.length,1);await fullView();
      await tap(empty);await shortView(confirm);await tap(confirm);
      expect(writes.map((c)=>c.method),['libraryTrash','libraryPurge']);
      expect(writes.last.arguments,'trash-$a');expect(trash,isEmpty);await fullView();

      // Removing a saved collection must not modify its underlying records.
      await tap(by('home-recent'));
      await tap(by('windows-smart-menu'));await tap(by('windows-smart-open:$viewId'));
      await tap(by('windows-smart-remove'));await shortView(smartConfirm);
      await tap(cancel);expect(views.length,1);expect(writes.length,2);await fullView();
      expect(by('windows-smart-active'),findsOneWidget);
      await tap(by('windows-smart-remove'));await shortView(smartConfirm);
      await tap(smartConfirm);
      expect(writes.map((c)=>c.method),['libraryTrash','libraryPurge','removeDesktopSmartCollection']);
      expect(writes.last.arguments,viewId);expect(projects,[b]);expect(views,isEmpty);
      expect(by('windows-smart-active'),findsNothing);
      expect(tester.takeException(),isNull);
    }finally{
      await tester.pumpWidget(const SizedBox.shrink());
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      debugDefaultTargetPlatformOverride=null;
    }
  });

  for(final (mode,reduced) in [('Full',false),('Off',false),('Full',true)]){
    testWidgets('Windows Library removal waits for dialog exit ($mode, reduced $reduced)',(tester)async{
      f.size(tester,const Size(1280,900));
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final tags={a:{'name':'Ink study'},b:{'name':'Still life'}};
      final projects=[a,b];
      final trash=<Map<String,dynamic>>[];
      final views=[app.DesktopSmartCollection(id:viewId,name:'Saved study',scope:0,
        order:'Recent',rules:const {}).toJson()];
      final writes=<MethodCall>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'projectTags':jsonEncode(tags),'languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Light',
            'animationMode':mode,'motionConstrained':false};
          case 'projects':return [for(final id in projects)[id,1700000000000,f.png,100,1]];
          case 'libraryIndex':return jsonEncode({'tags':tags,'trash':trash,'photos':[],'browse':{}});
          case 'list':return [];
          case 'thumb':return f.png;
          case 'libraryEdit':return jsonEncode(app.editorDefaults(1));
          case 'libraryBrowse':return true;
          case 'desktopLibraryClassification':return '{}';
          case 'desktopSmartCollections':return jsonEncode(views);
          case 'removeDesktopSmartCollection':
            writes.add(call);views.clear();return jsonEncode(views);
          case 'libraryTrash':
            writes.add(call);final id=call.arguments['id'] as String;
            projects.remove(id);
            trash.add({'kind':'project','id':id,'token':'trash-$id','date':1700000000000,'tags':tags[id]});
            return 'trash-$id';
          case 'libraryPurge':
            writes.add(call);trash.removeWhere((row)=>row['token']==call.arguments);return true;
        }
        return null;
      });
      addTearDown(()=>f.messenger.setMockMethodCallHandler(app.bridge,null));
      final animate=mode=='Full'&&!reduced;
      final dialog=by('windows-library-removal-dialog');
      Future<void> tap(Finder button)async{
        await tester.ensureVisible(button);await tester.pumpAndSettle();
        await tester.tap(button);await tester.pumpAndSettle();
      }
      Future<void> complete(Finder button,{required String? expected})async{
        await tester.ensureVisible(button);await tester.pumpAndSettle();
        final route=ModalRoute.of(tester.element(button))!;
        expect(route.transitionDuration==Duration.zero,!animate);
        expect(route.reverseTransitionDuration==Duration.zero,!animate);
        final before=writes.length;
        final animation=route.animation!;
        var reversing=false;
        await tester.tap(button);await tester.pump();
        for(var frame=0;frame<25;frame++){
          if(animation.status==AnimationStatus.reverse){
            reversing=true;
            expect(writes.length,before,reason:'Keep saved records unchanged while confirmation closes');
          }
          await tester.pump(const Duration(milliseconds:16));
        }
        await tester.pumpAndSettle();
        expect(reversing,animate);
        expect(writes.length,before+(expected==null?0:1));
        if(expected!=null)expect(writes.last.method,expected);
        expect(dialog,findsNothing);
        expect(tester.takeException(),isNull);
      }
      try{
        app.main();await tester.pumpAndSettle();
        await tap(by('windows-home-library'));
        await tester.longPress(by('record-project/$a'));await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.delete);await tester.pumpAndSettle();
        await complete(by('windows-library-removal-cancel'),expected:null);
        expect(projects,[a,b]);
        await tester.longPress(by('record-project/$a'));await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.delete);await tester.pumpAndSettle();
        await complete(by('windows-library-removal-confirm'),expected:'libraryTrash');
        expect(projects,[b]);
        await tap(by('windows-library-trash'));
        await tap(find.widgetWithText(TextButton,app.tr('Empty trash')));
        await complete(by('windows-library-removal-confirm'),expected:'libraryPurge');
        expect(trash,isEmpty);
        await tap(by('home-recent'));
        await tap(by('windows-smart-menu'));await tap(by('windows-smart-open:$viewId'));
        await tap(by('windows-smart-remove'));
        await complete(by('windows-smart-remove-confirm'),expected:'removeDesktopSmartCollection');
        expect(views,isEmpty);expect(projects,[b]);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
