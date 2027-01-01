// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final language in ['en','ar'])testWidgets(
    'Windows dropped photos keep file identity and explicit choices at 200% ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      f.size(tester,const Size(1280,850));
      final paths=[for(int i=1;i<=12;i++)
        'C:\\Photos\\A long descriptive photograph filename with Unicode 写真 $i.png'];
      bool exited=false,overlap=false;
      final selected=<List>[],unexpected=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Full'};
          case 'projects':case 'list':return [];
          case 'photosPaths':
            overlap=overlap||!exited;
            selected.add(List.of(call.arguments as List));return null; // native read unavailable
          case 'photos':case 'pick':case 'render':case 'draft':case 'saveProject':case 'batchPaths':
            unexpected.add(call.method);return null;
        }
        return null;
      });
      Finder by(String key)=>find.byKey(ValueKey(key));
      final form=by('windows-form-dialog'),cancel=by('windows-drop-cancel'),
        collage=by('windows-drop-collage');
      Future<ModalRoute<dynamic>> drop()async{
        await f.messenger.handlePlatformMessage(WindowsFileActions.picker.name,
          const StandardMethodCodec().encodeMethodCall(MethodCall('filesDropped',paths)),(_){});
        await tester.pumpAndSettle();
        expect(form,findsOneWidget);expect(by('windows-drop-batch'),findsNothing);
        expect(tester.widget<Text>(by('windows-drop-count')).data,app.trFormat('{count} selected',{'count':12}));
        return ModalRoute.of(tester.element(form))!;
      }
      Future<void> checkShort()async{
        tester.view.physicalSize=const Size(460,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        for(int i=0;i<paths.length;i++){
          final filename=by('windows-drop-file-$i');
          await tester.ensureVisible(filename);await tester.pumpAndSettle();
          expect(tester.widget<SelectableText>(filename).data,paths[i].split('\\').last);
          expect(tester.getRect(form).contains(tester.getRect(filename).center),isTrue);
        }
        for(final button in [cancel,collage]){
          await tester.ensureVisible(button);await tester.pumpAndSettle();
          expect(button.hitTestable(),findsOneWidget);
          expect(tester.getSize(button).height,greaterThanOrEqualTo(34));
        }
        expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
        expect(selected,isEmpty);expect(tester.takeException(),isNull);
      }
      try{
        app.main();await tester.pumpAndSettle();
        await drop();await checkShort();
        await tester.ensureVisible(cancel);await tester.pumpAndSettle();
        await tester.tap(cancel);await tester.pumpAndSettle();
        expect(form,findsNothing);expect(selected,isEmpty);
        final route=await drop();route.completed.then((_)=>exited=true);
        await checkShort();
        await tester.ensureVisible(collage);await tester.pumpAndSettle();
        await tester.tap(collage);await tester.pump();
        expect(selected,isEmpty);
        await tester.pumpAndSettle();
        expect(exited,isTrue);expect(overlap,isFalse);
        expect(selected,[paths]);expect(unexpected,isEmpty);
        expect(form,findsNothing);expect(by('home-dashboard'),findsOneWidget);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
      }
    });
}
