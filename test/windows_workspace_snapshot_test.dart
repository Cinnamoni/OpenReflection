// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Windows workspace screenshot and pane boundaries',(tester)async{
    final boundary=GlobalKey();
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme=app.studioTheme(Brightness.dark);
    for(final ratio in [1.0,1.25,1.5,2.0]){
      tester.view.devicePixelRatio=ratio;
      tester.view.physicalSize=const Size(1200,600)*ratio;
      for(final direction in TextDirection.values){
        await tester.pumpWidget(MaterialApp(theme:theme,home:Directionality(
          textDirection:direction,child:RepaintBoundary(key:boundary,child:Scaffold(
            body:app.DesktopWorkspaceShell(layout:const app.DesktopWorkspaceLayout(),
              navigation:const Center(child:Icon(Icons.tune)),
              inspector:const Center(child:Text('Exposure')),
              canvas:ColoredBox(color:app.desktopCanvasColor(theme,contrast:false),
                child:const Center(child:AspectRatio(aspectRatio:.75,
                  child:ColoredBox(color:Color(0xff718596))))),
              filmstrip:const SizedBox(height:68),status:const SizedBox(height:34),
              onLayoutChanged:(_){},onLayoutSettled:(){}))))));
        await tester.pumpAndSettle();
        Finder by(String key)=>find.byKey(ValueKey('windows-$key'));
        Rect bounds(String key)=>tester.getRect(by(key));
        final nav=bounds('navigation-pane'),right=bounds('inspector-pane'),canvas=bounds('canvas-pane');
        final areas=[nav,bounds('navigation-divider'),canvas,bounds('inspector-divider'),right]
          ..sort((a,b)=>a.left.compareTo(b.left));
        expect(areas.first.left,0);
        expect(areas.last.right,1200);
        for(int i=1;i<areas.length;i++){
          expect(areas[i].left,closeTo(areas[i-1].right,.01));
          expect(areas[i].overlaps(areas[i-1]),isFalse);
        }
        expect(canvas.size,const Size(644,498));
        for(final id in ['navigation','inspector']){
          final pane=bounds('$id-pane'),action=bounds('toggle-$id');
          expect(pane.intersect(action),action);
          expect(by('toggle-$id').hitTestable(),findsOneWidget);
          expect(bounds('$id-divider').width,8);
        }
        expect(bounds('toggle-navigation').center.dy,bounds('toggle-inspector').center.dy);
        expect(tester.takeException(),isNull);
        if(ratio==1&&direction==TextDirection.ltr){
          final render=tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary));
          final png=await tester.runAsync(()async{
            final image=await render.toImage();
            try{return (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();}
            finally{image.dispose();}
          });
          expect(png,isNotNull);
          final data=base64Encode(png!);
          for(int i=0;i<data.length;i+=1600){
            print('ORBASE$i=${data.substring(i,(i+1600).clamp(0,data.length))}');
          }
        }
      }
    }
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
