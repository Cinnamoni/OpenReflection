// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  const look=r'C:\Styles\Fjell 写真.ORLOOK',lut=r'\\server\share\Warm Paper.orlut';
  test('Document associations accept one absolute .orlook or .orlut only and reuse native importers',()async{
    expect(WindowsFileActions.launchDocumentPath([look]),look);
    expect(WindowsFileActions.launchDocumentPath([lut]),lut);
    for(final args in <List<String>>[
      [],[look,lut],['relative.orlook'],['https://example.com/a.orlut'],
      [r'C:\Styles\legacy.bin'],[r'C:\Styles\photo.png'],
      [r'\\.\C:\a.orlut'],[r'\\?\C:\a.orlook'],[look+'\u0000'],
      [r'C:\Styles\host:stream.orlook'],[r'\\server\share\host:stream.orlut'],
      [r'C:\Styles\bad?.orlut'],[r'C:\Styles\bad"name.orlook'],[r'C:\Styles\.orlook'],
    ])expect(WindowsFileActions.launchDocumentPath(args),isNull);
    final requests=<List>[];
    final actions=WindowsFileActions((method,args,{paths})async{
      requests.add([method,args,paths]);return true;
    });
    await actions.invoke('importLookPath',look);
    await actions.invoke('importPlusPath',lut);
    expect(requests,[['importLook',null,[look]],['importPlus',null,[lut]]]);
    await expectLater(actions.invoke('importLookPath',lut),throwsArgumentError);
    await expectLater(actions.invoke('importPlusPath',look),throwsArgumentError);
    await expectLater(actions.invoke('importLookPath',[look,lut]),throwsArgumentError);
    await expectLater(actions.invoke('importPlusPath',r'C:\Styles\legacy.bin'),throwsArgumentError);
    await expectLater(actions.invoke('importLookPath',r'C:\Styles\host:stream.orlook'),throwsArgumentError);
    await expectLater(actions.invoke('importPlusPath',r'\\server\share\host:stream.orlut'),throwsArgumentError);
    expect(requests.length,2);
  });

  for(final mode in ['look-save','look-cancel','look-invalid','look-duplicate','lut-save','lut-cancel','lut-invalid','lut-narrow-en-cancel','lut-narrow-ar-save','android','multiple','stream']){
    testWidgets('Document startup requires explicit consent and never opens an editor ($mode)',(tester)async{
      debugDefaultTargetPlatformOverride=mode=='android'?TargetPlatform.android:TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final narrow=mode.startsWith('lut-narrow'),arabic=mode=='lut-narrow-ar-save';
      final selectedLut=narrow?r'C:\Styles\Warm Paper calibration table with a long descriptive filename for the studio.orlut':lut;
      bool routeExited=false,importBeforeExit=false;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final calls=<MethodCall>[];
      final initial=Completer<void>();
      int reads=0;
      Map bank={'Existing':{'Brightness':4},if(mode=='look-duplicate')'Fjell':{'Brightness':12}};
      final original=Map.of(bank);
      bool installed=false;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'languageCode':arabic?'ar':'en','projectTags':'{}'};
          case 'settings':
            if(reads++==0)await initial.future;
            return {'presets':jsonEncode(bank),'hardware':'skipper','animationMode':narrow?'Full':'Off','privatePlus':installed};
          case 'projects':case 'list':return [];
          case 'importLookPath':
            return jsonEncode({'format':'orlook-1','name':'Fjell','settings':{
              'Profile':0,'Color':mode=='look-invalid'?900:1,'Dither':0,'Texture':0,'Filter':0,
              'Brightness':8,'rotation':90,'unexpected':2}});
          case 'presets':bank=jsonDecode(call.arguments as String) as Map;return true;
          case 'importPlusPath':
            if(narrow&&!routeExited)importBeforeExit=true;
            if(mode=='lut-invalid')throw PlatformException(code:'invalid_lut');
            installed=true;return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      final isLut=mode.startsWith('lut'),isLook=mode.startsWith('look');
      final hasDialog=(isLook&&mode!='look-invalid')||isLut;
      final arguments=mode=='multiple'?[look,lut]:mode=='stream'?[r'C:\Styles\host:stream.orlook']:[isLut?selectedLut:look];
      app.main(arguments);
      await tester.pump();await tester.pump(const Duration(milliseconds:120));
      expect(reads,1);
      expect(calls.where((c)=>c.method=='importLookPath'||c.method=='importPlusPath'),isEmpty);
      initial.complete();
      for(int i=0;i<12;i++)await tester.pump(const Duration(milliseconds:30));
      expect(calls.where((c)=>c.method=='presets'||c.method=='importPlusPath'),isEmpty,reason:'No mutation until confirmation');
      // Inspect recorded requests in the test body, not inside the native
      // mock. The latter runs in the MethodChannel's asynchronous zone; an
      // assertion thrown there becomes an ordinary import error.
      final lookCalls=calls.where((c)=>c.method=='importLookPath').toList();
      expect(lookCalls.map((c)=>c.arguments),isLook?[look]:isEmpty);
      if(hasDialog){
        final dialog=isLut?find.byKey(const ValueKey('windows-form-dialog')):find.byType(AlertDialog);
        expect(dialog,findsOneWidget,reason:'Calls: ${calls.map((c)=>c.method).toList()}; '
          'visible messages: ${find.byType(SnackBar).evaluate().map((e)=>(e.widget as SnackBar).content)}');
        expect(find.byKey(const ValueKey('home-dashboard')),findsNothing);
        final cancel=mode.endsWith('cancel');
        if(narrow){
          final route=ModalRoute.of(tester.element(dialog))!;
          route.completed.then((_)=>routeExited=true);
          expect(route.transitionDuration,greaterThan(Duration.zero));
          tester.view.physicalSize=const Size(460,340);
          tester.platformDispatcher.textScaleFactorTestValue=2;
          // Startup keeps an indeterminate progress indicator behind this
          // modal. Advance the route and layout deterministically instead of
          // waiting for that deliberately continuous animation to settle.
          await tester.pump();
          await tester.pump(const Duration(milliseconds:250));
          final filename=find.byKey(const ValueKey('windows-lut-import-filename'));
          await tester.ensureVisible(filename);await tester.pump();
          expect(tester.widget<SelectableText>(filename).data,selectedLut.split('\\').last);
          expect(tester.widget<SelectableText>(filename).textDirection,TextDirection.ltr);
          expect(tester.getRect(dialog).contains(tester.getRect(filename).center),isTrue);
          final cancelButton=find.byKey(const ValueKey('windows-lut-import-cancel'));
          expect(tester.widget<TextButton>(cancelButton).autofocus,isTrue);
          final action=cancel?cancelButton:find.byKey(const ValueKey('windows-lut-import-save'));
          await tester.ensureVisible(action);await tester.pump();
          expect(action.hitTestable(),findsOneWidget);
          expect(calls.where((c)=>c.method=='importPlusPath'),isEmpty);
          await tester.tap(action);
          await tester.pump();
          expect(calls.where((c)=>c.method=='importPlusPath'),isEmpty);
        }else{
          await tester.tap(find.descendant(of:dialog,matching:find.text(cancel?'Cancel':'Save')));
        }
      }else{
        expect(find.byType(AlertDialog),findsNothing);
      }
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
      expect(calls.where((c)=>['pick','pickPaths','source','render','draft','importLook','importPlus'].contains(c.method)),isEmpty);
      expect(calls.where((c)=>c.method=='importLookPath').length,isLook?1:0);
      expect(calls.where((c)=>c.method=='importPlusPath').map((c)=>c.arguments),isLut&&!mode.endsWith('cancel')?[selectedLut]:isEmpty);
      expect(calls.where((c)=>c.method=='presets').length,mode=='look-save'?1:0);
      expect(calls.where((c)=>c.method=='recordRecentFile').map((c)=>c.arguments),mode=='look-save'?[look]:isEmpty);
      expect(installed,mode=='lut-save'||mode=='lut-narrow-ar-save');
      if(narrow){expect(routeExited,isTrue);expect(importBeforeExit,isFalse);}
      if(mode=='look-save'){
        expect(bank['Fjell'],{'Profile':0,'Color':1,'Dither':0,'Texture':0,'Filter':0,'Brightness':8});
        expect(bank['Existing'],original['Existing']);
      }else{
        expect(bank,original,reason:'Cancelled or invalid files cannot change saved looks');
      }
      final documentCalls=calls.where((c)=>c.method=='importLookPath'||c.method=='importPlusPath').length;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(calls.where((c)=>c.method=='importLookPath'||c.method=='importPlusPath').length,documentCalls);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
      app.selectAppLanguage('en');
    });
  }
}
