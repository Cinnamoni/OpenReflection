// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'support/windows_workspace_baseline.dart';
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
          final difference=await tester.runAsync(()async{
            final codec=await ui.instantiateImageCodec(base64Decode(windowsWorkspacePng));
            final reference=(await codec.getNextFrame()).image;
            final actual=await render.toImage();
            try{
              if(actual.width!=reference.width||actual.height!=reference.height){
                return 'Unexpected screenshot size ${actual.width} x ${actual.height}';
              }
              final expected=(await reference.toByteData())!;
              final painted=(await actual.toByteData())!;
              int count=0,first=-1;
              for(int i=0;i<expected.lengthInBytes;i+=4){
                if(expected.getUint32(i)==painted.getUint32(i))continue;
                if(first<0)first=i~/4;
                count++;
              }
              return count==0?'': '$count different pixels, first at '
                  '(${first%actual.width}, ${first~/actual.width})';
            }finally{reference.dispose();actual.dispose();codec.dispose();}
          });
          expect(difference,isEmpty,reason:'Review changed Windows artwork geometry and colours.');
        }
      }
    }
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
