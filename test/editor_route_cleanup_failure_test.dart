// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final route in ['catalogue','audition','Selective','Lab']){
    testWidgets('A failed native cleanup does not break the editor after closing $route',(tester)async{
      tester.view.physicalSize=const Size(360,740);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final cleanups=<String>[];
      bool closing=false;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','Golden Hour','People','Cel Shade'],
            'defaultColor':1,'Color':['Off','Skipper','Amber Light'],'Dither':['Profile default','Atkinson','Adaptive',
              'Adaptive ordered','Serpentine Jarvis','No Dithering'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'full':[4]};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':route=='Selective'||route=='Lab'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'optionPreview':case 'snapshot':case 'inkProof':return png;
          case 'closeOptions':case 'clearLab':
            if(closing){
              cleanups.add(call.method);
              throw PlatformException(code:'cleanup',message:'Native option host closed');
            }
            return null;
          case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
          case 'saveProject':case 'setting':return true;
          case 'smartImage':return [];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));
      if(route=='catalogue'||route=='audition'){
        await tap(find.text('Profile'));await tap(find.byTooltip('Profile options'));
        if(route=='catalogue'){
          await tap(find.byKey(const ValueKey('option-choice-Profile')));
          expect(find.byType(TextField),findsOneWidget);
          await tester.enterText(find.byType(TextField),'Anime');
          await tester.pumpAndSettle();
          closing=true;
          await tap(find.text('Anime Classic').hitTestable());
          expect(find.byType(TextField),findsNothing);
          expect(last['Profile'],1);
          closing=false;
          await tap(find.byKey(const ValueKey('option-done')));
        }else{
          await tap(find.byTooltip('Try options live'));
          expect(find.widgetWithText(AppBar,'Try options live'),findsOneWidget);
          await tap(find.text('Anime Classic').hitTestable().last);
          closing=true;
          await tap(find.widgetWithText(FilledButton,'Apply'));
          expect(find.widgetWithText(AppBar,'Try options live'),findsNothing);
          expect(last['Profile'],1);
        }
      }else if(route=='Selective'){
        await tap(find.text('Adjust'));await tap(find.byTooltip('Adjust options'));
        final item=find.text('Selective');
        if(item.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(
          item,150,scrollable:find.byType(Scrollable).last);
        await tap(item);expect(find.widgetWithText(AppBar,'Selective'),findsOneWidget);
        await tester.drag(find.byType(Image).last,const Offset(40,35));await tester.pumpAndSettle();
        closing=true;
        await tap(find.widgetWithText(TextButton,'Apply'));
        expect(find.widgetWithText(AppBar,'Selective'),findsNothing);
        expect(last['@count'],greaterThan(0));
      }else{
        await tap(find.byTooltip('Tools'));await tap(find.text('Lab'));
        expect(find.widgetWithText(AppBar,'Lab'),findsOneWidget);
        tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>).at(1)).onChanged!(2);
        await tester.pumpAndSettle();
        closing=true;
        await tap(find.widgetWithText(TextButton,'Use A'));
        expect(find.widgetWithText(AppBar,'Lab'),findsNothing);
        expect(last['Color'],2);
        expect(cleanups,contains('clearLab'));
      }
      expect(cleanups,contains('closeOptions'));
      expect(tester.takeException(),isNull);
      closing=false;
      expect(find.byTooltip('Tools'),findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
