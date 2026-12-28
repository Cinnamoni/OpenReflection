// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Exporting saved legacy finishes matches their applied settings without rewriting the recipe',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final catalog={'optionShelf':'{}','Profile':['Default','Manga'],'Color':['Off','Skipper'],'defaultColor':1,
      'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off','Linen',''],
      'Filter':['Natural','Gallery',''],'languageCode':'en'};
    final base={'Profile':0,'Color':1,'Dither':1,'Texture':1,'Filter':1,'Brightness':13};
    final legacy={...base,'Texture':99,'Filter':2,'fill':1,'zoom':2,'@x0':42};
    final legacyOther={...base,'Texture':2,'Filter':-1,'Brightness':8};
    final saved=jsonEncode({'Legacy':legacy,'Other legacy':legacyOther,'Valid':base});
    final exported=<Map>[],presetWrites=<Object?>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return catalog;
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':saved};
        case 'projects':case 'list':return [];
        case 'exportLook':exported.add(jsonDecode(call.arguments as String) as Map);return true;
        case 'presets':presetWrites.add(call.arguments);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byTooltip('Settings'));
    final looks=find.text('Saved looks');
    if(looks.evaluate().isEmpty)await tester.scrollUntilVisible(looks,160);
    await tap(looks);
    Future<void> export(String name)async{
      final action=find.text('Export .orlook');
      await tester.ensureVisible(action);await tester.pumpAndSettle();
      await tester.tap(action);await tester.pump();
      await tester.pump(const Duration(milliseconds:350));
      // Settings shows its busy indicator while the chooser is open.
      final choice=find.descendant(of:find.byType(BottomSheet),matching:find.text(name));
      expect(choice.hitTestable(),findsOneWidget);
      await tester.tap(choice);await tester.pump();await tester.pumpAndSettle();
    }
    await export('Legacy');
    print('Legacy export count ${exported.length}');
    expect(exported,hasLength(1));
    await export('Other legacy');await export('Valid');await export('Legacy');
    expect(exported,hasLength(4));
    for(final (index,name,recipe) in [(0,'Legacy',legacy),(1,'Other legacy',legacyOther),(2,'Valid',base),(3,'Legacy',legacy)]){
      final expected=app.migrateLook(recipe,catalog)..removeWhere((key,_)=>['fill','zoom','@x0'].contains(key));
      expect(exported[index],{'format':'orlook-1','name':name,'settings':expected});
      expect(app.portableLook(exported[index]['settings'],catalog),expected);
    }
    // Incoming documents are still validated strictly. Only the stored
    // legacy export path supplies the same effective finish as the editor.
    expect(()=>app.portableLook(legacy,catalog),throwsFormatException);
    expect(()=>app.portableLook(legacyOther,catalog),throwsFormatException);
    expect(presetWrites,isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
