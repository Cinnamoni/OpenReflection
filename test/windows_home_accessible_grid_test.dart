// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  final windows=TargetPlatformVariant.only(TargetPlatform.windows);
  Finder by(String id)=>find.byKey(ValueKey(id));

  for(final (code,density) in [('en','Comfortable'),('ar','Compact')]){
    testWidgets('Windows Home retains its artwork workspace at 200% text: $code $density',(tester)async{
      f.size(tester,const Size(1440,960),scale:1);
      final calls=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'desktopVisual':return jsonEncode({'style':'Shared','density':density});
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'projectTags':'{}','languageCode':code};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'claimLaunchAnimation':return false;
          case 'projects':return [for(var i=0;i<60;i++)['p$i',1700000000000-i*10000,f.png]];
          case 'list':return [for(var i=0;i<32;i++)'s$i.e13'];
          case 'thumb':return f.png;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      final grid=by('home-project-gallery'),rail=find.byKey(const PageStorageKey('windows-home-actions'));
      final size=by('windows-home-size');
      int columns(Finder gallery)=> (tester.widget<GridView>(gallery).gridDelegate as
        SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount;
      final standard=columns(grid);
      final normalRail=tester.getSize(rail).width;
      expect(normalRail,272);
      expect(Theme.of(tester.element(rail)).visualDensity, density=='Compact'?
        const VisualDensity(horizontal:-1,vertical:-1):VisualDensity.standard);

      // Keep display scaling distinct from accessibility text scaling.
      for(final ratio in [1.0,1.25,2.0]){
        tester.view.devicePixelRatio=ratio;
        tester.view.physicalSize=const Size(1440,960)*ratio;
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(tester.getSize(rail).width,greaterThan(normalRail));
        expect(tester.getSize(grid).width,greaterThanOrEqualTo(640));
        expect(tester.widget<GridView>(grid).scrollDirection,Axis.vertical);
        expect(columns(grid),lessThan(standard));
        expect(by('windows-home-folder').hitTestable(),findsOneWidget);
        expect(size.hitTestable(),findsOneWidget);
        expect(find.text(app.tr('Manage')).hitTestable(),findsOneWidget);
        final railRect=tester.getRect(rail),gridRect=tester.getRect(grid);
        if(code=='ar'){
          expect(Directionality.of(tester.element(grid)),TextDirection.rtl);
          expect(railRect.left,greaterThan(gridRect.right));
        }else{
          expect(railRect.right,lessThan(gridRect.left));
        }
        expect(tester.takeException(),isNull);
      }
      final accessibleStandard=columns(grid);
      calls.clear();
      await tester.tap(size);await tester.pumpAndSettle();
      expect(find.widgetWithText(CheckedPopupMenuItem<app.DesktopLibraryThumbnailSize>,app.tr('Compact thumbnails')),findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
      expect(find.widgetWithText(CheckedPopupMenuItem<app.DesktopLibraryThumbnailSize>,app.tr('Compact thumbnails')),findsNothing);
      await tester.tap(size);await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckedPopupMenuItem<app.DesktopLibraryThumbnailSize>,app.tr('Compact thumbnails')));await tester.pumpAndSettle();
      final compact=columns(grid);
      expect(compact,greaterThan(accessibleStandard));
      await tester.tap(by('home-sent'));await tester.pumpAndSettle();
      final saved=by('home-saved-gallery');
      expect(tester.widget<GridView>(saved).scrollDirection,Axis.vertical);
      expect(columns(saved),accessibleStandard);
      expect(find.text(app.tr('View all')).hitTestable(),findsOneWidget);
      await tester.tap(by('home-recent'));await tester.pumpAndSettle();
      expect(columns(grid),compact);
      // Shrinking the window still uses the compact shelf; widening restores
      // the same collection-specific size without altering any project.
      tester.view.physicalSize=const Size(700,850)*tester.view.devicePixelRatio;
      await tester.pumpAndSettle();
      expect(size,findsNothing);
      expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
      expect(tester.takeException(),isNull);
      tester.view.physicalSize=const Size(1440,960)*tester.view.devicePixelRatio;
      await tester.pumpAndSettle();
      expect(size.hitTestable(),findsOneWidget);
      expect(columns(grid),compact);
      expect(calls.where((m)=>['pick','openProject','render','draft','saveProject','libraryEdit'].contains(m)),isEmpty);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },variant:windows);
  }

  testWidgets('Roomy empty Windows Home keeps the drop and import actions at 200%',(tester)async{
    f.size(tester,const Size(1120,700),scale:2);
    f.mock(recent:false,animationMode:'Off');
    app.main();await tester.pumpAndSettle();
    expect(by('windows-home-drop').hitTestable(),findsOneWidget);
    expect(by('windows-home-size').hitTestable(),findsOneWidget);
    expect(by('home-choose-photo').hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:windows);

  testWidgets('Android large text keeps the touch workspace', (tester)async{
    f.size(tester,const Size(1440,960),scale:2);
    f.mock(count:20,animationMode:'Off');
    app.main();await tester.pumpAndSettle();
    expect(by('windows-home-size'),findsNothing);
    expect(by('windows-home-folder'),findsNothing);
    expect(by('home-choose-photo').hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
}
