// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final type in ['EPUB','PDF','CBZ'])testWidgets('Reader uses its actual document-specific menu ($type)',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    app.selectAppLanguage('en');
    final png=onePixelPng(),requests=<Map>[];
    Map book({bool mono=true,bool manga=false,int size=46,int margin=56})=>
      {'page':2,'count':40,'preview':png,'type':type,'mono':mono,'manga':manga,'size':size,'margin':margin};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','appearance':'Dark'};
        case 'book':return book();
        case 'page':final request=Map.of(call.arguments as Map);requests.add(request);
          return book(mono:request['mono'],manga:request['manga'],size:request['size'],margin:request['margin']);
        case 'closeBook':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(home:const app.Workspace(null,null),theme:app.studioTheme(Brightness.dark)));
    await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200);
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.text('Reading'));await tap(find.text('Open book'));
    final reader=find.byType(app.Reader);
    expect(reader,findsOneWidget);
    final image=find.descendant(of:reader,matching:find.byType(Image));
    await tester.runAsync(()=>precacheImage(tester.widget<Image>(image).image,tester.element(image)));
    await tester.pumpAndSettle();
    final viewer=find.descendant(of:reader,matching:find.byType(InteractiveViewer));
    final prior=tester.state(viewer);
    final arrival=find.byKey(const ValueKey('reader-page-arrival'));
    final menu=find.descendant(of:reader,matching:find.byType(PopupMenuButton<String>));
    await tap(menu);
    final entries=find.byWidgetPredicate((w)=>w is PopupMenuItem<String>);
    expect(entries.evaluate().map((e)=>(e.widget as PopupMenuItem<String>).value),
      ['mono','manga',if(type=='EPUB')...['size+','size-'],'margin+','margin-']);
    final checked=find.byWidgetPredicate((w)=>w is CheckedPopupMenuItem<String>);
    expect(checked.evaluate().map((e)=>(e.widget as CheckedPopupMenuItem<String>).checked),[true,false]);
    final item=find.text(type=='EPUB'?'Larger text':'Wider margins');
    await tester.tap(item);await tester.pump();
    await tester.runAsync(()=>precacheImage(MemoryImage(png),tester.element(reader)));
    await tester.pumpAndSettle();
    expect(requests,hasLength(1));
    expect(requests.single['page'],2);
    expect(requests.single['mono'],true);expect(requests.single['manga'],false);
    expect(requests.single['size'],type=='EPUB'?50:46);
    expect(requests.single['margin'],type=='EPUB'?56:68);
    expect(find.text('3 of 40'),findsOneWidget);
    expect(tester.widget<Transform>(arrival).transform.storage[12],0);
    expect(tester.state(viewer),same(prior),reason:'Same-page options must not turn or reset the viewer');
    expect(tester.takeException(),isNull);
  });
}
