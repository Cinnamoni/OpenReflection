// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture=HomeRefinementFixture();
  for(final desktop in [false,true]){
    testWidgets('Home and Library preview persists at double scale, desktop=$desktop',(tester)async{
      tester.view.devicePixelRatio=1;
      tester.view.physicalSize=desktop?const Size(1080,780):const Size(360,780);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var ink=true;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='settings')return {'presets':'{}','hardware':'skipper','libraryInkPreview':ink};
        if(call.method=='setting'){
          expect(call.arguments['key'],'libraryInkPreview');
          ink=call.arguments['value'] as bool;
          return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      final tile=find.widgetWithText(SwitchListTile,'E Ink preview');
      for(final initial in [true,false]){
        await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
          builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(
            textScaler:const TextScaler.linear(2)),child:child!),
          home:app.Workspace(null,null,key:UniqueKey(),initialCategory:'library',homeLibrary:true)));
        await tester.pumpAndSettle();
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        expect(tester.widget<SwitchListTile>(tile).value,initial);
        expect(tester.getSize(tile).height,greaterThanOrEqualTo(48));
        expect(tester.getSemantics(tile).label,contains('E Ink preview'));
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(ink,!initial);
        expect(tester.widget<SwitchListTile>(tile).value,ink);
      }
    },variant:TargetPlatformVariant.only(desktop?TargetPlatform.windows:TargetPlatform.android));
  }
  for(final ink in [true,false]){
    testWidgets('Project images use the same source on Home and in Library, ink=$ink',(tester)async{
      fixture.size(tester,const Size(1200,720));
      final reads=<String>[];
      fixture.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'settings':return {'hardware':'skipper','presets':'{}','animationMode':'Off','libraryInkPreview':ink};
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'languageCode':'en','projectTags':'{}'};
          case 'projects':return [['p0',1700000000000,null,100,10]];
          case 'libraryIndex':return '{"tags":{},"trash":[],"photos":[]}';
          case 'homeOriginal':
          case 'projectThumb':
            reads.add(call.method);
            return fixture.png;
        }
        return null;
      });
      addTearDown(()=>fixture.messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();
      await tester.pumpAndSettle();
      final source=ink?'projectThumb':'homeOriginal';
      expect(reads,[source]);
      await tester.tap(find.byKey(const ValueKey('windows-home-library')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('record-project/p0')),findsOneWidget);
      expect(reads,everyElement(source));
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
