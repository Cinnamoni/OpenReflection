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
  const summary='Use Android for NFC; choose Windows or phone Bluetooth to send the photo to Skipper.';
  const warning='Keep the QR code and pairing key private; use Forget pairing on both devices if exposed. Physical hardware testing is still needed.';
  const bodies=[
    'Use matching builds, trusted private Wi-Fi, phone NFC and Bluetooth on the sending device. Finish editing in Windows, then choose File › Send to Skipper via phone NFC › Pair and wait for tap.',
    'On Android Home, tap the NFC icon (Windows NFC remote), then Scan QR code. Allow camera access, check the PC address, choose Start NFC and tap the NFC corner of Skipper. For manual pairing choose Enter manually.',
    'If enabled, vibration confirms the NFC tap, not delivery. With Windows Bluetooth, you can close the phone remote after the tap and follow Sending photo on Windows. Keep the Android remote open if using phone Bluetooth. Speed and written bytes show transfer activity, not panel refresh. If PC sending stalls, switch off Fast Bluetooth transfer and choose Try again.',
    'Wait for Photo accepted, then check the physical panel. Choose Done or Send again with a new tap. Windows saves accepted photos in Exported when Keep exported photos is enabled. Library sync handles copies between devices.',
    'For later sends, Wait for tap opens the paired remote when Android is active. For screen-off alerts, enable Listen while locked and allow notifications. Tap the alert, unlock and tap Skipper. Deep sleep may delay alerts; open the app and retry on Windows. Stop the listener from its ongoing notification.',
    'Before Wait for tap, open Transfer options and turn on Use phone Bluetooth. Keep the Android remote open near Skipper and both devices connected to Wi-Fi until Photo accepted. Android uses its own Bluetooth settings; allow Nearby devices if asked. The phone keeps no extra Library copy. Windows Bluetooth remains the default.',
  ];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi','en-US'].indexed)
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
    for(final phrase in [title,summary,warning,'Pair Windows','Pair and tap with Android','Follow Windows transfer progress','Check Windows and the frame','Receive paired requests','Use phone Bluetooth','Send the photo over Wi-Fi. Keep the Android remote open near Skipper.','Keep the Android remote open near Skipper and stay connected to Wi-Fi.','Android will send the photo using its Bluetooth settings. Keep the phone near Skipper.','Choose Wait for tap on your PC, then start NFC here. Keep the remote open until the app confirms the handoff or transfer.','Phone',...bodies]){
      expect(app.currentLanguage.strings.containsKey(phrase),isTrue);
      if(code!='en'&&code!='en-US')expect(app.tr(phrase),isNot(phrase));
    }
    await tester.enterText(search,app.tr(title));await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-phone-tap')));
    expect(find.byKey(const ValueKey('help-title-phone-tap')),findsOneWidget);
    expect(find.text(app.tr(summary)),findsOneWidget);
    expect(find.text(app.tr(warning)),findsOneWidget);
    for(int i=0;i<6;i++){
      await f.visibleTap(tester,find.byKey(const ValueKey('help-next-slide')));
      final example=find.byKey(ValueKey('help-example-phone-tap-$i'));
      expect(example,findsOneWidget);
      final labels=[['PC address','Pair and wait for tap','Scan with Android'],['Scan QR code','Start NFC','Tap sent to Windows'],['Sending photo','54%',app.tr('Send to frame'),app.trFormat('{bytes} bytes written · {rate} KiB/s · ~{seconds} s left',{'bytes':2048,'rate':'1.0','seconds':2})],['Photo accepted','Done',app.tr('Send again')],['Ready to tap','Listen while locked','Tap Skipper','Listening for paired PC requests','Start NFC','Stop'],['Transfer options','Use phone Bluetooth','Send the photo over Wi-Fi. Keep the Android remote open near Skipper.','Keep the Android remote open near Skipper and stay connected to Wi-Fi.','Wait for tap']][i];
      for(final label in labels){
        final control=find.descendant(of:example,matching:find.text(app.tr(label)));
        expect(control,findsOneWidget);
        await tester.ensureVisible(control);await tester.pumpAndSettle();
        final scroll=find.byKey(PageStorageKey('help-slide-scroll-phone-tap-${i+1}'));
        expect(tester.getRect(scroll).contains(tester.getCenter(control)),isTrue,
          reason:'The actual dialog label remains readable at large text sizes');
      }
      if(i==0){
        final address=find.descendant(of:example,matching:find.byKey(const ValueKey('help-phone-address')));
        expect(address,findsOneWidget);
        expect(address.hitTestable(),findsNothing);
      }
      if(i==2||i==3){
        for(final stage in ['Tap','Connect','Send to frame','Accepted']){
          final badge=find.descendant(of:example,matching:find.byKey(ValueKey('help-phone-stage-$stage')));
          expect(badge,findsOneWidget);
          expect(tester.widget<Semantics>(badge).properties.selected,i==2?stage=='Send to frame':stage=='Accepted');
        }
      }
      if(i==4||i==5){
        final toggles=find.descendant(of:example,matching:find.byType(SwitchListTile));
        expect(toggles,findsOneWidget);
        expect(tester.widget<SwitchListTile>(toggles).value,isTrue);
        expect(toggles.hitTestable(),findsNothing);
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
