// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' show SemanticsAction, SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  tearDown(()=>app.selectAppLanguage('en'));
  const labels={
    'en':['Favourite Skipper Balanced','Remove Skipper Balanced from favourites'],
    'nb':['Legg Skipper Balansert til i favoritter','Fjern Skipper Balansert fra favoritter'],
    'es':['Añadir Skipper Balanced a favoritos','Quitar Skipper Balanced de favoritos'],
    'fr':['Ajouter Skipper Balanced aux favoris','Retirer Skipper Balanced des favoris'],
    'ar':['إضافة Skipper Balanced إلى المفضلة','إزالة Skipper Balanced من المفضلة'],
    'hi':['Skipper Balanced को पसंदीदा में जोड़ें','Skipper Balanced को पसंदीदा से हटाएँ'],
    'ja':['Skipper バランス をお気に入りに追加','Skipper バランス をお気に入りから削除'],
    'vi':['Thêm Skipper Balanced vào yêu thích','Bỏ yêu thích Skipper Balanced'],
    'zh':['收藏 Skipper 均衡','取消收藏 Skipper 均衡'],
  };
  for(final entry in labels.entries){
    testWidgets('Catalogue favourite action labels match the active language in both views: ${entry.key}',(tester)async{
      tester.view.physicalSize=const Size(390,844);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final semantics=tester.ensureSemantics();
      try{
        final png=onePixelPng(),shelves=<Map>[];
        int previews=0,renders=0;
        final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(app.bridge,(call)async{
          switch(call.method){
            case 'catalog':return {'optionShelf':'{}','Profile':['Default','Skipper Balanced','Skipper Refined','Skipper Ideal'],
              'Color':['Off','Skipper','Skipper Refined','Ideal'],'defaultColor':1,'Dither':['Profile default','Skipper Balanced'],
              'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':entry.key};
            case 'settings':return {'hardware':'skipper','presets':'{}','appearance':entry.key=='ar'?'Light':'Dark'};
            case 'projects':case 'list':return [];
            case 'pick':return true;
            case 'source':return [77,800,1000,1];
            case 'render':renders++;return {'texture':33};
            case 'draft':return {'texture':22};
            case 'snapshot':return png;
            case 'smartImage':return [];
            case 'optionPreview':previews++;return png;
            case 'optionShelf':shelves.add(jsonDecode(call.arguments as String));return true;
          }
          return null;
        });
        addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
        app.main();await tester.pumpAndSettle();
        Future<void> tap(Finder f)async{
          await tester.ensureVisible(f.last);await tester.pumpAndSettle();
          expect(f.last.hitTestable(),findsOneWidget);
          await tester.tap(f.last);await tester.pumpAndSettle();
        }
        expect(app.currentLanguage.code,entry.key);
        await tap(find.byKey(const ValueKey('home-choose-photo')));
        await tap(find.text(app.tr('Profile')));
        await tap(find.byTooltip('${app.tr('Profile')} options'));
        await tap(find.byKey(const ValueKey('option-choice-Profile')));
        await tester.enterText(find.byType(TextField),'Skipper Refined');await tester.pumpAndSettle();
        for(final view in ['Large thumbnails','List view']){
          await tap(find.byTooltip(app.tr('Thumbnail size')));await tap(find.text(app.tr(view)));
          final favourite=find.byTooltip(entry.value[0]),unfavourite=find.byTooltip(entry.value[1]);
          await tester.ensureVisible(favourite);await tester.pumpAndSettle();
          expect(favourite.hitTestable(),findsOneWidget,reason:'${entry.key} / $view');
          final addData=tester.getSemantics(favourite).getSemanticsData();
          expect(addData.tooltip,entry.value[0]);
          expect(addData.hasAction(SemanticsAction.tap),isTrue);
          expect(addData.hasFlag(SemanticsFlag.isButton),isTrue);
          final before=tester.getRect(favourite),beforePreview=previews,beforeRender=renders;
          await tester.tap(favourite);await tester.pumpAndSettle();
          expect(unfavourite.hitTestable(),findsOneWidget);
          final removeData=tester.getSemantics(unfavourite).getSemanticsData();
          expect(removeData.tooltip,entry.value[1]);
          expect(removeData.hasAction(SemanticsAction.tap),isTrue);
          expect(tester.getRect(unfavourite),before);
          expect(shelves.last['stars/Profile'],['Skipper Refined']);
          await tester.tap(unfavourite);await tester.pumpAndSettle();
          expect(favourite.hitTestable(),findsOneWidget);
          expect(shelves.last['stars/Profile'],isEmpty);
          expect(tester.getRect(favourite),before);
          expect(previews,beforePreview);expect(renders,beforeRender);
        }
        expect(shelves,hasLength(4));
        expect(tester.takeException(),isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }finally{semantics.dispose();}
    });
  }
}
