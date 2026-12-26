// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final crop in [false,true]){
    testWidgets('Colour accuracy keeps the inspected source region when resizing (crop=$crop)',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGMMKF/MwMDAwMDAxAAD2FgANjEBci055h0AAAAASUVORK5CYII=');
      final report={'image':png,'accuracy':png,if(crop)'crop':png,
        'bands':[60000,30000,18000,12000],'counts':[320000,320000,320000,320000,320000,320000],
        'outside':10000,'black':100,'white':100,'changes':20000,'error':.123};
      int reports=0,renders=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','advanced':true,'Profile':['Default','Anime','Manga','People'],
            'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'optionPreview':return png;
          case 'renderReport':reports++;return report;
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
          case 'saveProject':return true;
          case 'smartImage':return [];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
        await tester.pumpAndSettle();expect(f.hitTestable(),findsWidgets);
        await tester.tap(f.hitTestable().last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));
      final before=Map.of(last),count=renders;
      await tap(find.byTooltip('Tools'));
      final tool=find.text('Report');
      if(tool.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(tool,150,scrollable:find.byType(Scrollable).last);
      await tap(tool);await tap(find.text('Colour accuracy'));
      expect(reports,1);
      final viewer=find.byType(InteractiveViewer);
      expect(viewer,findsOneWidget);
      await tester.ensureVisible(viewer);await tester.pumpAndSettle();
      Rect viewport()=>tester.getRect(viewer);
      final stack=find.descendant(of:viewer,matching:find.byType(Stack)).first;
      Rect pixels(){
        final bounds=tester.getRect(stack);
        final width=math.min(bounds.width,bounds.height*.75);
        return Rect.fromCenter(center:bounds.center,width:width,height:width/.75);
      }
      double zoom()=>tester.getRect(stack).width/viewport().width;
      Offset region(){
        final rect=pixels(),centre=viewport().center;
        return Offset((centre.dx-rect.left)/rect.width,(centre.dy-rect.top)/rect.height);
      }
      final centre=viewport().center-const Offset(25,0);
      final first=await tester.startGesture(centre-const Offset(25,0),pointer:1);
      final second=await tester.startGesture(centre+const Offset(25,0),pointer:2);
      await tester.pump();
      await first.moveTo(centre-const Offset(95,0));await second.moveTo(centre+const Offset(95,0));
      await tester.pump(const Duration(milliseconds:60));
      await first.up();await second.up();await tester.pumpAndSettle();
      final scale=zoom(),inspected=region();
      expect(scale,greaterThan(1.4));
      expect(inspected.dx,lessThan(.49));
      if(crop){
        final layers=find.descendant(of:viewer,matching:find.byType(Image));
        expect(layers,findsNWidgets(2));
        expect(tester.getRect(layers.first),tester.getRect(layers.last));
      }
      tester.view.physicalSize=const Size(640,740);await tester.pumpAndSettle();
      expect(zoom(),closeTo(scale,.001));
      expect(region().dx,closeTo(inspected.dx,.01),reason:'The same part of the source must stay under the viewport center');
      expect(region().dy,closeTo(inspected.dy,.01));
      tester.view.physicalSize=const Size(640,360);await tester.pumpAndSettle();
      expect(zoom(),closeTo(scale,.001));
      expect(region().dx,closeTo(inspected.dx,.01));
      expect(region().dy,closeTo(inspected.dy,.01));
      tester.view.physicalSize=const Size(360,740);await tester.pumpAndSettle();
      expect(region().dx,closeTo(inspected.dx,.01));expect(region().dy,closeTo(inspected.dy,.01));
      if(crop){
        final slider=find.byType(Slider);
        await tester.ensureVisible(slider);await tester.pumpAndSettle();
        final track=tester.getRect(slider);
        await tester.tapAt(Offset(track.left+track.width*.25,track.center.dy));await tester.pumpAndSettle();
        expect(tester.widget<Slider>(slider).value,lessThan(.6));
        await tester.ensureVisible(viewer);await tester.pumpAndSettle();
        expect(zoom(),closeTo(scale,.001));
        expect(region().dx,closeTo(inspected.dx,.01));expect(region().dy,closeTo(inspected.dy,.01));
        final layers=find.descendant(of:viewer,matching:find.byType(Image));
        expect(tester.getRect(layers.first),tester.getRect(layers.last));
      }
      expect(reports,1);expect(renders,count);expect(last,before);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
