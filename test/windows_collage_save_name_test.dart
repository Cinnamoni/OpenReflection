// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/collage_store.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

class _RecordingCollages extends CollageStore{
  _RecordingCollages():super(Directory.systemTemp);
  final saves=<Map<String,dynamic>>[];
  final replacements=<String?>[];
  final photos=<List<Uint8List>>[];
  final ids=<String>[];
  bool dismissed=false,overlap=false;
  @override Future<String> save(Map<String,dynamic> data,int count,
      Future<Uint8List> Function(int) source,{String? replace,List<String?>? known,
      void Function(int,String)? remember})async{
    overlap=overlap||!dismissed;
    saves.add(Map.of(data));replacements.add(replace);
    photos.add([for(int i=0;i<count;i++)await source(i)]);
    final id=replace??'170000000000000${saves.length}';ids.add(id);return id;
  }
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadLanguagePacks);
  Finder by(String key)=>find.byKey(ValueKey(key));
  for(final language in ['en','ar'])testWidgets(
    'Windows collage naming retains draft and Save as identity at enlarged text ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      app.selectAppLanguage(language);
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      const wide=Size(1280,850);
      tester.view.devicePixelRatio=1;tester.view.physicalSize=wide;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store=_RecordingCollages(),png=onePixelPng();
      final crops=<int>[],unexpected=<String>[];
      int keeps=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'collageKeep':keeps++;return true;
          case 'collageCrop':crops.add(call.arguments['id'] as int);return png;
          case 'render':case 'draft':case 'design':case 'saveProject':case 'photos':
            unexpected.add(call.method);return null;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      final form=by('windows-form-dialog'),field=by('windows-collage-save-name'),
        cancel=by('windows-collage-save-cancel'),save=by('windows-collage-save-confirm');
      Finder editable()=>find.descendant(of:field,matching:find.byType(EditableText));
      String name()=>tester.widget<EditableText>(editable()).controller.text;
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      Future<void> open(String label)async{
        store.dismissed=false;
        await tap(find.byTooltip(app.tr('Tools')));
        final choice=find.text(app.tr(label));
        final popup=ModalRoute.of(tester.element(choice))!;
        bool closed=false;popup.completed.then((_)=>closed=true);
        await tester.tap(choice);await tester.pump();
        if(!closed)expect(form,findsNothing);
        await tester.pumpAndSettle();
        expect(closed,isTrue);expect(form,findsOneWidget);
        expect(tester.widget<EditableText>(editable()).focusNode.hasFocus,isTrue);
        ModalRoute.of(tester.element(form))!.completed.then((_)=>store.dismissed=true);
      }
      Future<void> shortView()async{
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
      Future<void> fullView()async{
        tester.view.physicalSize=wide;tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
      }
      try{
        await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),builder:(_,child)=>Directionality(
          textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
          home:app.LayoutEditor(store:store,initialPhotos:[
            for(int i=1;i<=2;i++){'id':i,'w':1200,'h':1600,'png':png}
          ])));
        for(int i=0;i<150&&keeps==0;i++){
          await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:15)));
          await tester.pump(const Duration(milliseconds:16));
        }
        expect(keeps,greaterThan(0));await tester.pumpAndSettle();
        final board=by('collage-board');
        expect(board,findsOneWidget);
        await open('Save collage');
        final firstDefault=name();
        expect(firstDefault,startsWith(app.tr('Collage')));
        expect(tester.widget<EditableText>(editable()).controller.selection.isCollapsed,isFalse);
        await tester.enterText(editable(),'Cancelled board');await tester.pumpAndSettle();
        await shortView();expect(name(),'Cancelled board');await tap(cancel);
        expect(store.saves,isEmpty);expect(crops,isEmpty);expect(form,findsNothing);await fullView();
        await open('Save collage');
        expect(name(),isNot('Cancelled board'));
        await tester.enterText(editable(),'First board');await tester.pumpAndSettle();
        await shortView();expect(name(),'First board');
        await tap(save);expect(store.saves.single['name'],'First board');
        expect(store.replacements,[null]);expect(crops,[1,2]);expect(form,findsNothing);
        await fullView();await open('Save collage');expect(name(),'First board');
        await tester.enterText(editable(),'Updated board');await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();
        expect(store.saves.last['name'],'Updated board');expect(form,findsNothing);
        expect(store.replacements,[null,store.ids.first]);
        await open('Save as');expect(name(),isNot('Updated board'));
        await tester.enterText(editable(),'Copy board');await tester.pumpAndSettle();
        await tap(save);expect(store.saves.last['name'],'Copy board');expect(form,findsNothing);
        expect(store.replacements,[null,store.ids.first,null]);
        expect(store.ids.last,isNot(store.ids.first));
        expect(store.photos.every((pair)=>pair.length==2&&listEquals(pair[0],png)&&listEquals(pair[1],png)),isTrue);
        expect(store.overlap,isFalse);expect(unexpected,isEmpty);expect(board,findsOneWidget);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
      }
    });
}
