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
  for(final language in ['en','ar'])testWidgets(
    'Windows Library metadata form preserves names and album membership ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      const wide=Size(1280,850);
      f.size(tester,wide);
      Map tags={'a':{'name':'Sunflower study','album':'Field studies','star':true},
        'b':{'name':'Pastel kimono','album':'Field studies'}};
      final calls=<String>[],writes=<Map>[];
      bool dismissed=false,overlap=false;
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':language,'projectTags':jsonEncode(tags)};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'projects':return [['a',1700000000000,f.png,100,1],['b',1699990000000,f.png,100,1]];
          case 'list':return [];
          case 'libraryIndex':return jsonEncode({'tags':tags,'photos':[],'trash':[]});
          case 'libraryEdit':return jsonEncode(app.editorDefaults(1));
          case 'projectTags':
            overlap=overlap||!dismissed;
            tags=jsonDecode(call.arguments as String) as Map;writes.add(tags);return true;
          case 'thumb':return f.png;
          case 'libraryBrowse':return true;
        }
        return null;
      });
      Finder by(String key)=>find.byKey(ValueKey(key));
      final form=by('windows-form-dialog'),field=by('windows-metadata-name'),
        cancel=by('windows-metadata-cancel'),save=by('windows-metadata-save');
      final a=by('record-project/a'),b=by('record-project/b');
      Finder editable()=>find.descendant(of:field,matching:find.byType(EditableText));
      TextEditingController controller()=>tester.widget<EditableText>(editable()).controller;
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      Future<void> full()async{
        tester.view.physicalSize=wide;tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
      }
      Future<void> open(String action,String initial,String label)async{
        dismissed=false;
        await tap(a);
        final option=find.widgetWithText(ListTile,app.tr(action));
        if(option.evaluate().isEmpty){
          await tester.scrollUntilVisible(option,120,
            scrollable:find.descendant(of:by('windows-tool-dialog'),matching:find.byType(Scrollable)).last);
        }
        await tap(option);
        expect(form,findsOneWidget);
        expect(controller().text,initial);
        expect(controller().selection,TextSelection(baseOffset:0,extentOffset:initial.length));
        expect(tester.widget<EditableText>(editable()).focusNode.hasFocus,isTrue);
        expect(find.descendant(of:field,matching:find.text(app.tr(label))),findsOneWidget);
        ModalRoute.of(tester.element(form))!.completed.then((_)=>dismissed=true);
      }
      Future<void> compact()async{
        tester.view.physicalSize=const Size(460,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        for(final target in [field,cancel,save]){
          await tester.ensureVisible(target);await tester.pumpAndSettle();
          expect(target.hitTestable(),findsOneWidget);
        }
        expect(tester.takeException(),isNull);
      }
      try{
        app.main();await tester.pumpAndSettle();
        await tap(by('windows-home-library'));
        await open('Rename','Sunflower study','Name');
        await tester.enterText(editable(),'Cancelled name');await tester.pumpAndSettle();
        await compact();expect(controller().text,'Cancelled name');await tap(cancel);
        expect(writes,isEmpty);expect(form,findsNothing);await full();
        await open('Rename','Sunflower study','Name');
        await tester.enterText(editable(),'  New sunflower  ');await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();
        expect(writes.single['a']['name'],'New sunflower');
        expect(writes.single['a']['album'],'Field studies');
        expect(form,findsNothing);
        await open('Set album','Field studies','Album');
        await tester.enterText(editable(),'');await tester.pumpAndSettle();
        await compact();await tap(save);
        expect(writes.length,2);expect(writes.last['a'],{'name':'New sunflower','star':true});
        expect(writes.last['b'],{'name':'Pastel kimono','album':'Field studies'});
        expect(overlap,isFalse);expect(form,findsNothing);await full();
        expect(a,findsOneWidget);expect(b,findsOneWidget);
        expect(calls.where((m)=>['render','draft','saveProject','libraryAlbum','libraryTrash','copyProject'].contains(m)),isEmpty);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
      }
    });
}
