// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final f=HelpFixture();
  const title='Send from Windows with a phone tap';
  const summary='Use Android for NFC; Windows sends the photo to Skipper.';
  const warning='Keep the QR code and pairing key private; use Forget pairing on both devices if exposed. Physical hardware testing is still needed.';
  const bodies=[
    'Use matching builds, trusted private Wi-Fi, phone NFC and PC Bluetooth. Finish editing in Windows, then choose File › Send to Skipper via phone NFC › Pair and wait for tap.',
    'On Android Home, tap the NFC icon (Windows NFC remote), then Scan QR code. Allow camera access, check the PC address, choose Start NFC and tap the NFC corner of Skipper. For manual pairing choose Enter manually.',
    'If enabled, vibration confirms the NFC tap, not delivery. Move the phone away when the app confirms the tap and follow Sending photo on Windows. Written bytes and speed show transfer activity, not panel refresh. If sending stalls, turn off Fast Bluetooth transfer in Transfer options and choose Try again.',
    'Wait for Photo accepted, then check the physical panel. Choose Done to finish or Send again to repeat the same photo with a new phone tap. To send a different photo, open it in the editor first.',
  ];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Windows phone tap guide is localized and read-only ($code)',(tester)async{
    final desktop=i.isEven;
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.viewport(tester,desktop?const Size(960,640):const Size(340,660),scale:desktop?1:2);
    app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
    final light=i.isOdd;
    app.appearance.value=light?'Light':'Dark';f.mockSettings(appearance:light?'Light':'Dark');
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(light?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length;
    final search=find.byKey(const ValueKey('help-search'));
    for(final phrase in [title,summary,warning,'Pair Windows','Pair and tap with Android','Follow Windows transfer progress','Check Windows and the frame',...bodies]){
      expect(app.currentLanguage.strings.containsKey(phrase),isTrue);
      if(code!='en')expect(app.tr(phrase),isNot(phrase));
    }
    await tester.enterText(search,app.tr(title));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-phone-tap')));
    expect(find.byKey(const ValueKey('help-title-phone-tap')),findsOneWidget);
    expect(find.text(app.tr(summary)),findsOneWidget);
    expect(find.text(app.tr(warning)),findsOneWidget);
    for(int i=0;i<4;i++){
      await f.visibleTap(tester,find.byKey(const ValueKey('help-next-slide')));
      final example=find.byKey(ValueKey('help-example-phone-tap-$i'));
      expect(example,findsOneWidget);
      final labels=[['Pair and wait for tap','Scan with Android'],['Scan QR code','Start NFC','Tap sent to Windows'],['Sending photo','54%',app.tr('Send to frame'),app.trFormat('{bytes} bytes written · {rate} KiB/s · ~{seconds} s left',{'bytes':2048,'rate':'1.0','seconds':2})],['Photo accepted','Done',app.tr('Send again')]][i];
      for(final label in labels){
        final control=find.descendant(of:example,matching:find.text(app.tr(label)));
        expect(control,findsOneWidget);
        await tester.ensureVisible(control);await tester.pumpAndSettle();
        final scroll=find.byKey(PageStorageKey('help-slide-scroll-phone-tap-${i+1}'));
        expect(tester.getRect(scroll).contains(tester.getCenter(control)),isTrue,
          reason:'The actual dialog label remains readable at large text sizes');
      }
      expect(find.descendant(of:example,matching:find.byType(FilledButton)).hitTestable(),findsNothing);
      expect(tester.takeException(),isNull);
      final dir=Platform.environment['OPENREFLECTION_PHONE_TAP_HELP_CAPTURE'];
      if(dir!=null&&['en','nb'].contains(code)){
        await tester.ensureVisible(example);await tester.pumpAndSettle();
        await tester.runAsync(()async{
          final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
          final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
          try{await File('$dir/$code-$i.png').writeAsBytes(
            (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
          finally{image.dispose();}
        });
      }
    }
    for(final body in bodies)await f.readDetails(tester,app.tr(body),title:app.tr(title));
    expect(f.calls.length,calls);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
