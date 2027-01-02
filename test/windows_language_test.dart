// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadLanguagePacks);
  tearDown(()=>app.selectAppLanguage('en'));

  test('Desktop commands follow the active pack without changing identifiers',(){
    const command=app.DesktopCommand('newTab','File','Open photo in new tab');
    for(final pack in app.availableLanguages){
      app.selectAppLanguage(pack.code);
      for(final key in [command.label,command.menu,'Search commands','Batch processing',
          'Compare original and rendered','Preview analysis','Colour calibration workspace',
          'Send to Skipper via phone NFC','Show filmstrip','Default export folder']){
        expect(pack.strings,contains(key));
        if(pack.locale.languageCode!='en')expect(app.tr(key),isNot(key),reason:'${pack.code} $key');
      }
      expect(command.matches('${app.tr(command.menu)} ${app.tr(command.label)}'),isTrue);
      expect(command.id,'newTab');
      final pattern=app.tr('Name future exports using [source] and [index]. Originals are unchanged. Existing names get a unique suffix.');
      expect(pattern,contains('[source]'));
      expect(pattern,contains('[index]'));
    }
  });

  test('Compact editor captions and zoom controls exist in every language pack',(){
    const keys=['Quick','Pro','Compare dithers','Detach preview','Zoom in','Zoom out','Loupe','Split comparison','E Ink simulation','Original','Adjusted','Rendered'];
    for(final pack in app.availableLanguages){
      app.selectAppLanguage(pack.code);
      for(final key in keys){
        expect(pack.strings,contains(key),reason:'${pack.code} $key');
        expect(pack.strings[key]!.trim(),isNotEmpty);
        expect(app.tr(key),pack.strings[key]);
      }
    }
  });

  test('Windows profile replacement decisions are translated in every language pack',(){
    const keys=['Replace adjustments?','Keep tone adjustments','Apply entire profile'];
    for(final pack in app.availableLanguages){
      app.selectAppLanguage(pack.code);
      for(final key in keys){
        expect(pack.strings,contains(key),reason:'${pack.code}: $key');
        expect(pack.strings[key]!.trim(),isNotEmpty);
        expect(app.tr(key),pack.strings[key]);
        if(pack.locale.languageCode!='en')expect(app.tr(key),isNot(key),reason:pack.code);
      }
    }
  });

  test('Live Windows and shared labels do not fall back in any language pack',(){
    const keys=["Six-colour raster · Render complete","Source","Source will be enlarged","Check cropped edges","E Ink simulation is preview only","Review output","Modified settings","Name this history step (this session)","Show names","Favourites only","Sort by name","Remove","Latest","Zoom relative to fit","Actual pixels","Fit to window","Browse in panel","Lanczos3","Preview only","Turn off E Ink simulation","Show all projects","Exported this session","Select","A–D · Wheel to zoom · Drag to pan · Enter to apply","Invert selection","Pairing code","Open"];
    for(final pack in app.availableLanguages){
      app.selectAppLanguage(pack.code);
      for(final key in keys){
        final value=pack.strings[key];
        expect(value,isNotNull,reason:'${pack.code}: $key');
        expect(value!.trim(),isNotEmpty);
        expect(app.tr(key),value);
        if(pack.locale.languageCode!='en'&&key!='Lanczos3'&&!(key=='Source'&&pack.code=='fr'))
          expect(value,isNot(key),reason:'${pack.code}: $key');
        if(key=='Lanczos3')expect(value,key);
      }
    }
  });

  test('Queue maintenance and renderer or Library sync recovery labels are translated',(){
    const keys=["Clear completed","Retry failed","Clear all","Remove all jobs from the queue? Exported files will be kept.","Cannot reach the paired device. Check Wi-Fi and open OpenReflection on both devices.","Sync timed out. Check the connection and try again.","Pair with Windows again to update the PC address.","Could not update the Library. Check available storage.","Renderer stopped. Recover the last saved photo to continue.","Select the highlighted photo again after renderer recovery.","The renderer is taking longer than expected.","Stop renderer","Temporary photo recovery unavailable","Estimated retry"];
    for(final pack in app.availableLanguages){
      app.selectAppLanguage(pack.code);
      for(final key in keys){
        expect(pack.strings,contains(key),reason:'${pack.code}: $key');
        expect(pack.strings[key]!.trim(),isNotEmpty);
        expect(app.tr(key),pack.strings[key]);
        if(pack.locale.languageCode!='en')expect(app.tr(key),isNot(key),reason:pack.code);
      }
    }
  });

  test('Windows file filters update with language and preserve extensions',()async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final actions=WindowsFileActions((method,args,{paths})async=>throw StateError('Unexpected request'),translate:app.tr);
    final requests=<Map>[];
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      requests.add(call.arguments as Map);
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    for(final code in ['nb','ja','ar','en']){
      app.selectAppLanguage(code);
      await actions.invoke('export',null);
      expect(requests.last['description'],app.tr('PNG file'));
      expect(requests.last['title'],app.tr('Save to file'));
      expect(requests.last['allFiles'],app.tr('All files'));
      expect(requests.last['extensions'],['png']);
      expect(requests.last['name'],endsWith('.png'));
    }
  });

  test('Detached preview supplies translated captions without changing the proof',()async{
    app.selectAppLanguage('ja');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final channel=WindowsPreviewWindow.channel;
    final bytes=Uint8List.fromList([1,2,3]);
    late Map args;
    messenger.setMockMethodCallHandler(channel,(call)async{
      args=call.arguments as Map;
      return {'opened':true,'onOtherDisplay':false,'displayCount':1};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    await WindowsPreviewWindow.open(rendered:bytes,original:bytes,translate:app.tr);
    expect(args['rendered'],bytes);
    expect(args['title'],contains(app.tr('Detached comparison (snapshot)')));
    expect(args['viewLabel'],'表示');
    expect(args['moveLabel'],endsWith('(M)'));
  });
}
