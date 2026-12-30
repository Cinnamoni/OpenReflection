// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  test('Windows metadata fields are available in every language pack',(){
    expect(app.availableLanguages.map((language)=>language.code),contains('nb'));
    for(final language in app.availableLanguages){
      for(final key in ['Image metadata','Collection','Date','Exported']){
        expect(language.strings[key]?.trim()??'',isNotEmpty,reason:'${language.code} $key');
      }
    }
  });
  for(final desktop in [true,false]){
    testWidgets('Library Explorer navigation uses existing collections and album filters ($desktop)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      f.size(tester,desktop?const Size(1280,800):const Size(390,844));
      final calls=<String>[];
      final moves=<Map>[];
      final browse=<Map>[];
      final tags={
        'p1':{'name':'Alpha proof','album':'Field studies'},
        'p2':{'name':'Bravo proof','album':'Field studies'},
        'p3':{'name':'Gamma proof','album':'Night scenes'},
      };
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':'en','projectTags':jsonEncode(tags)};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'projects':return [
            for(var i=1;i<=3;i++)['p$i',1700000000000+i,f.png,1048576,1],
          ];
          case 'list':return [];
          case 'desktopBatchQueue':return null;
          case 'libraryIndex':return jsonEncode({'tags':tags,'trash':[
            {'kind':'project','id':'d1','token':'deleted-proof','date':1700000000100,
              'tags':{'name':'Deleted proof'},'size':100},
          ],'photos':[
            for(var i=1;i<=3;i++){'kind':'sent','id':'s$i','project':'p$i','date':1700000000010+i,
              'hash':'sent-$i','size':1048576},
            {'kind':'favorite','id':'f1','project':'p3','date':1700000000020,
              'hash':'favorite-1','size':100},
          ],'browse':{'2':{'order':'Name','filters':{'Sent':'Sent'}}}});
          case 'libraryAlbum':moves.add(call.arguments as Map);return true;
          case 'thumb':return f.png;
          case 'libraryBrowse':browse.add(jsonDecode(call.arguments as String) as Map);return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      final entry=desktop?find.byKey(const ValueKey('windows-home-library')):find.byTooltip('Manage library');
      await tester.tap(entry);await tester.pumpAndSettle();
      final rail=find.byKey(const ValueKey('windows-library-navigation'));
      final location=find.byKey(const ValueKey('windows-library-location'));
      final projects=find.byKey(const ValueKey('home-recent'));
      final favourites=find.byKey(const ValueKey('home-favourites'));
      final sent=find.byKey(const ValueKey('home-sent'));
      final trash=find.byKey(const ValueKey('windows-library-trash'));
      final root=find.byKey(const ValueKey('windows-library-location-root'));
      Finder album(String name)=>find.byKey(ValueKey('windows-library-album:$name'));
      Finder record(String key)=>find.byKey(ValueKey('record-$key'));
      bool? selected(Finder item)=>tester.widget<Semantics>(item).properties.selected;
      bool? enabled(Finder item)=>tester.widget<Semantics>(item).properties.enabled;
      Future<void> click(Finder target)async{await tester.tap(target);await tester.pumpAndSettle();}
      if(!desktop){
        expect(rail,findsNothing);
        expect(location,findsNothing);
        expect(album('Field studies'),findsNothing);
        await click(sent);
        expect(record('sent/s1'),findsOneWidget);
        expect(record('sent/s3'),findsOneWidget);
      }else{
        expect(rail,findsOneWidget);
        expect(location,findsOneWidget);
        expect(selected(projects),true);
        final navTile=find.descendant(of:projects,matching:find.byType(ListTile));
        expect(tester.getSize(navTile).height,inInclusiveRange(44,52));
        expect(tester.widget<ListTile>(navTile).visualDensity!.vertical,-1);
        expect(album('Field studies'),findsOneWidget);
        expect(album('Night scenes'),findsOneWidget);
        await click(sent);
        expect(selected(sent),true);
        expect(record('sent/s1'),findsOneWidget);
        expect(record('sent/s2'),findsOneWidget);
        expect(record('sent/s3'),findsOneWidget);
        await click(album('Field studies'));
        expect(selected(sent),false);
        expect(selected(album('Field studies')),true);
        expect(find.descendant(of:location,matching:find.text('Field studies')),findsOneWidget);
        expect(root,findsOneWidget);
        expect(record('sent/s1'),findsOneWidget);
        expect(record('sent/s2'),findsOneWidget);
        expect(record('sent/s3'),findsNothing);
        expect(browse.last['2']['order'],'Name');
        expect(browse.last['2']['filters'],{'Sent':'Sent','Album':'Field studies'});
        // Existing search remains in force when the location is changed.
        await tester.enterText(find.byType(TextField),'Alpha');await tester.pumpAndSettle();
        expect(record('sent/s1'),findsOneWidget);
        expect(record('sent/s2'),findsNothing);
        await click(root);
        expect(selected(sent),true);
        expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,'Alpha');
        expect(browse.last['2']['filters'],{'Sent':'Sent'});
        await tester.enterText(find.byType(TextField),'');await tester.pumpAndSettle();
        expect(record('sent/s3'),findsOneWidget);
        // A selected photo never disappears as a side effect of navigation.
        await tester.longPress(record('sent/s1'));await tester.pumpAndSettle();
        expect(find.text('1 selected'),findsOneWidget);
        expect(enabled(favourites),false);
        expect(enabled(album('Night scenes')),false);
        await click(find.byTooltip('Clear selection'));
        await click(album('Night scenes'));
        expect(record('sent/s1'),findsNothing);
        expect(record('sent/s3'),findsOneWidget);
        await click(favourites);
        expect(selected(favourites),true);
        expect(record('favorite/f1'),findsOneWidget);
        expect(album('Field studies'),findsNothing);
        expect(album('Night scenes'),findsOneWidget);
        await click(sent);
        expect(selected(album('Night scenes')),true);
        expect(record('sent/s3'),findsOneWidget);
        await click(trash);
        expect(selected(trash),true);
        expect(record('deleted-proof'),findsOneWidget);
        expect(album('Night scenes'),findsNothing);
        await click(projects);
        expect(selected(projects),true);
        expect(record('project/p1'),findsOneWidget);
        // Wide and narrow layouts have the same underlying browse state.
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(rail,findsOneWidget);
        expect(tester.takeException(),isNull);
        tester.platformDispatcher.textScaleFactorTestValue=1;
        tester.view.physicalSize=const Size(390,844);
        await tester.pumpAndSettle();
        expect(rail,findsNothing);
        expect(location,findsNothing);
        expect(selected(projects),true);
        // The existing compact tabs can horizontally scroll long localized labels.
        await tester.ensureVisible(sent);await tester.pumpAndSettle();
        await click(sent);
        expect(selected(sent),true);
        expect(record('sent/s3'),findsOneWidget);
        expect(record('sent/s1'),findsNothing);
        tester.view.physicalSize=const Size(1280,800);
        await tester.pumpAndSettle();
        expect(rail,findsOneWidget);
        expect(selected(album('Night scenes')),true);
        expect(calls.where((c)=>['render','draft','saveProject','libraryEdit','libraryPin','libraryAlbum','libraryTrash'].contains(c)),isEmpty);
        final source=record('sent/s3');
        await tester.tap(source,buttons:2,kind:PointerDeviceKind.mouse);
        await tester.pumpAndSettle();
        await click(find.text('Image metadata'));
        expect(find.byWidgetPredicate((w)=>w is SelectableText&&w.data=='Exported'),findsOneWidget);
        expect(find.byType(AlertDialog),findsOneWidget);
        expect(find.byWidgetPredicate((w)=>w is SelectableText&&w.data=='Night scenes'),findsOneWidget);
        final metadata=find.byKey(const ValueKey('windows-image-metadata'));
        final nameField=find.byKey(const ValueKey('windows-metadata-field-Name'));
        final value=find.descendant(of:nameField,matching:find.byType(SelectableText));
        Finder nameLabel()=>find.descendant(of:nameField,matching:find.text(app.tr('Name')));
        expect(tester.getRect(nameLabel()).right,lessThan(tester.getRect(value).left));
        // Wide desktop properties align in columns. In a narrow Arabic
        // dialog with magnified text the same selectable data stacks.
        app.selectAppLanguage('ar');
        tester.view.physicalSize=const Size(560,640);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(metadata)),TextDirection.rtl);
        expect(tester.getRect(value).top,greaterThan(tester.getRect(nameLabel()).bottom));
        expect(tester.widget<SelectableText>(value).data,'Gamma proof');
        expect(tester.takeException(),isNull);
        await click(find.descendant(of:metadata,matching:find.text(app.tr('Close'))));
        app.selectAppLanguage('en');
        tester.view.physicalSize=const Size(1280,800);
        tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
        expect(moves,isEmpty);
        expect(calls.where((c)=>['render','draft','saveProject','libraryEdit','libraryPin','libraryAlbum','libraryTrash'].contains(c)),isEmpty);
        final start=tester.getCenter(source);
        final drag=await tester.startGesture(start,kind:PointerDeviceKind.mouse);
        await drag.moveBy(const Offset(-30,0));await tester.pump();
        await drag.moveTo(tester.getCenter(album('Field studies')));await tester.pump();
        await drag.up();await tester.pumpAndSettle();
        expect(moves,[{'name':'s3','stars':false,'album':'Field studies'}]);
        final destinations=find.byKey(const ValueKey('windows-destinations'));
        await click(destinations);
        await click(find.widgetWithText(PopupMenuItem<String>,'Batch'));
        expect(find.byKey(const ValueKey('windows-batch-add')),findsOneWidget);
        await click(destinations);
        await click(find.widgetWithText(PopupMenuItem<String>,'Library'));
        expect(rail,findsOneWidget);
        expect(selected(sent),true);
        expect(calls.where((c)=>['render','draft','saveProject'].contains(c)),isEmpty);
        // Empty searches retain the real collection and filter controls.
        final empty=find.byKey(const ValueKey('windows-library-empty'));
        await tester.enterText(find.byType(TextField),'not-a-photo-123');
        await tester.pumpAndSettle();
        expect(empty,findsOneWidget);
        final message=find.descendant(of:empty,matching:find.text('No matching projects'));
        expect(message,findsOneWidget);
        expect(tester.widget<Text>(message).textAlign,TextAlign.center);
        expect(tester.getSize(empty).width,lessThanOrEqualTo(360));
        // The rail mirrors with magnified RTL labels; the empty state
        // remains visible in both rail and compact tab presentations.
        app.selectAppLanguage('ar');
        tester.platformDispatcher.textScaleFactorTestValue=2;
        tester.view.physicalSize=const Size(900,640);
        await tester.pumpAndSettle();
        expect(rail,findsOneWidget);
        expect(Directionality.of(tester.element(rail)),TextDirection.rtl);
        expect(find.descendant(of:empty,matching:find.text(app.tr('No matching projects'))),findsOneWidget);
        expect(tester.takeException(),isNull);
        tester.view.physicalSize=const Size(560,760);
        await tester.pumpAndSettle();
        expect(rail,findsNothing);
        expect(empty,findsOneWidget);
        expect(tester.takeException(),isNull);
        await tester.enterText(find.byType(TextField),'');
        await tester.pumpAndSettle();
        expect(empty,findsNothing);
        expect(record('sent/s3'),findsOneWidget);
        expect(calls.where((c)=>['render','draft','saveProject'].contains(c)),isEmpty);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.selectAppLanguage('en');
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
