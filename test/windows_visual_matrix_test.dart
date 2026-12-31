// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  final windows=TargetPlatformVariant.only(TargetPlatform.windows);
  Finder by(String id)=>find.byKey(ValueKey(id));
  for(final mode in ['Light','Dark','OLED','High contrast']){
    for(final density in app.DesktopVisualSettings.densities){
      testWidgets('Windows $mode $density keeps selection aligned across DPI changes',(tester)async{
        fixture.size(tester,const Size(1440,960));
        fixture.messenger.setMockMethodCallHandler(app.bridge,(call)async{
          switch(call.method){
            case 'claimLaunchAnimation':return false;
            case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
              'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
            case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off',
              'appearance':mode=='High contrast'?'Dark':mode,'highContrast':mode=='High contrast'};
            case 'desktopVisual':return jsonEncode({'style':'Shared','density':density});
            case 'projects':case 'list':return [];
          }
          return null;
        });
        app.main();
        await tester.pumpAndSettle();
        final tabs=[by('home-recent'),by('home-favourites'),by('home-sent')];
        final bar=by('home-library-tabs');
        expect(app.highContrast,mode=='High contrast');
        final theme=Theme.of(tester.element(bar));
        expect(theme.visualDensity.vertical,density=='Compact'?-1:0);
        if(mode=='OLED')expect(theme.colorScheme.surface,Colors.black);
        final initial=tabs.map(tester.getRect).toList();
        for(final ratio in [1.0,1.25,1.5,2.0]){
          tester.view.devicePixelRatio=ratio;
          tester.view.physicalSize=const Size(1440,960)*ratio;
          await tester.pumpAndSettle();
          for(final selected in [1,2,0]){
            await tester.tap(tabs[selected]);
            await tester.pumpAndSettle();
            final bounds=tester.getRect(bar);
            for(int i=0;i<3;i++){
              final rect=tester.getRect(tabs[i]);
              expect(rect,initial[i],reason:'DPI $ratio, selected $selected');
              expect(rect.top-bounds.top,closeTo(4,.01));
              expect(rect.height,density=='Compact'?34:38);
              expect(tester.widget<Semantics>(tabs[i]).properties.selected,i==selected);
              if(i>0)expect(rect.left,closeTo(initial[i-1].right,.01));
            }
            expect(tester.takeException(),isNull);
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
      },variant:windows);
    }
  }

  testWidgets('Windows selected row paints the theme surface outside its label',(tester)async{
    final theme=app.studioTheme(Brightness.dark);
    final key=GlobalKey();
    await tester.pumpWidget(MaterialApp(theme:theme,home:Center(child:RepaintBoundary(
      key:key,child:const SizedBox(width:280,child:Material(child:ListTile(
        selected:true,title:Text('Selected'))))))));
    await tester.pumpAndSettle();
    final boundary=tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    final pixel=await tester.runAsync(()async{
      final image=await boundary.toImage();
      try{
        final bytes=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
        final offset=4*((image.height~/2)*image.width+image.width-10);
        return Color.fromARGB(bytes.getUint8(offset+3),bytes.getUint8(offset),
          bytes.getUint8(offset+1),bytes.getUint8(offset+2));
      }finally{image.dispose();}
    });
    expect(pixel,theme.listTileTheme.selectedTileColor);
    expect(pixel,isNot(theme.colorScheme.surface));
  },variant:windows);

  testWidgets('F1 keeps Help search and the first Windows guide separate',(tester)async{
    fixture.size(tester,const Size(1440,960));
    fixture.mock(animationMode:'Off');
    app.main();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();
    final search=by('help-search'),guide=by('help-guide-windows-save');
    expect(search.hitTestable(),findsOneWidget);
    expect(guide.hitTestable(),findsOneWidget);
    expect(tester.getRect(search).overlaps(tester.getRect(guide)),isFalse);
    expect(tester.takeException(),isNull);
  },variant:windows);
}
