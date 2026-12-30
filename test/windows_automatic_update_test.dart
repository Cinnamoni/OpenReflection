// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_updates.dart';

const digest='ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
Map<String,dynamic> release({String? hash='sha256:$digest',int size=3}){
  const name='OpenReflection-4.01-Windows-x64-Setup.exe';
  const root='https://github.com/Cinnamoni/OpenReflection/releases';
  return {'draft':false,'prerelease':false,'tag_name':'v4.01','html_url':'$root/tag/v4.01',
    'assets':[{'name':name,'state':'uploaded','size':size,'digest':hash,
      'browser_download_url':'$root/download/v4.01/$name'}]};
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Only bounded installer metadata with GitHub SHA-256 is automatic',(){
    expect(WindowsStableRelease.parse(release())!.digest,digest);
    for(final invalid in [release(hash:null),release(hash:'sha256:bad'),release(size:268435457)]){
      final parsed=WindowsStableRelease.parse(invalid)!;
      expect(parsed.installer,isTrue);
      expect(parsed.digest,isNull);
    }
    expect(WindowsStableRelease.parse(release()..['prerelease']=true),isNull);
    expect(WindowsAutomaticUpdates.allowedRedirect(Uri.parse('https://release-assets.githubusercontent.com/path')),isTrue);
    for(final url in ['http://objects.githubusercontent.com/a','https://release-assets.githubusercontent.com.evil.test/a',
        'https://user@objects.githubusercontent.com/a','https://objects.githubusercontent.com:8443/a']){
      expect(WindowsAutomaticUpdates.allowedRedirect(Uri.parse(url)),isFalse);
    }
  });

  test('Verified cache schedules on exit, cancellation persists, portable skips network',()async{
    final dir=await Directory.systemTemp.createTemp();
    addTearDown(()=>dir.delete(recursive:true));
    final file=File('${dir.path}/$digest.exe');
    await file.writeAsString('bad');
    expect(await WindowsAutomaticUpdates.matches(file,WindowsStableRelease.parse(release())!),isFalse);
    await file.writeAsString('abc');
    final scheduled=<String>[];
    var installed=false,checks=0;
    const channel=MethodChannel('org.openreflection/file_dialog');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call)async{
      if(call.method=='windowsUpdateInstall')return installed?['4.00',dir.path]:null;
      if(call.method=='scheduleWindowsUpdate'){
        final value=call.arguments as String;
        if(value.isEmpty)expect(await File('${dir.path}/disabled').exists(),isTrue,
          reason:'The shared opt-out must be durable before cancel is acknowledged');
        scheduled.add(value);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    WindowsAutomaticUpdates create(){
      final updates=WindowsAutomaticUpdates(service:WindowsUpdateService(installed:'4.00.0',request:()async{
        checks++;
        return WindowsUpdateResponse(200,jsonEncode([release()]));
      }));
      addTearDown(updates.dispose);
      return updates;
    }
    await create().start();
    expect(checks,0);
    installed=true;
    final updates=create();
    await updates.start();
    for(var i=0;i<200&&updates.busy;i++){await Future<void>.delayed(const Duration(milliseconds:10));}
    expect(updates.pending,'4.01');
    expect(scheduled,[digest]);
    await updates.setEnabled(false);
    expect(scheduled,[digest,'']);
    final next=create();
    await next.start();
    expect(next.enabled,isFalse);
    expect(checks,1);
  });

  for(final disableAgain in [false,true]){
    test('Re-enable during a cancelled check respects final preference (disable again: $disableAgain)',()async{
      final dir=await Directory.systemTemp.createTemp();
      addTearDown(()=>dir.delete(recursive:true));
      await File('${dir.path}/$digest.exe').writeAsString('abc');
      final scheduled=<String>[];
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel=MethodChannel('org.openreflection/file_dialog');
      messenger.setMockMethodCallHandler(channel,(call)async{
        if(call.method=='windowsUpdateInstall')return ['4.00',dir.path];
        if(call.method=='scheduleWindowsUpdate'){
          scheduled.add(call.arguments as String);return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
      final old=Completer<WindowsUpdateResponse>();
      final fresh=Completer<WindowsUpdateResponse>();
      var checks=0;
      final updates=WindowsAutomaticUpdates(service:WindowsUpdateService(installed:'4.00.0',
        request:()=>++checks==1?old.future:fresh.future));
      addTearDown(updates.dispose);
      Future<void> waitFor(bool Function() condition)async{
        for(var i=0;i<100&&!condition();i++){
          await Future<void>.delayed(const Duration(milliseconds:10));
        }
        expect(condition(),isTrue);
      }
      await updates.start();
      await waitFor(()=>checks==1);
      await updates.setEnabled(false);
      expect(updates.enabled,isFalse);
      await updates.setEnabled(true);
      expect(updates.enabled,isTrue);
      if(disableAgain)await updates.setEnabled(false);
      old.complete(const WindowsUpdateResponse(404,''));
      if(disableAgain){
        await waitFor(()=>!updates.busy);
        expect(checks,1);
        expect(updates.enabled,isFalse);
        expect(updates.pending,isNull);
        expect(scheduled,['','']);
        return;
      }
      await waitFor(()=>checks==2);
      expect(updates.result,isNull,reason:'The cancelled check must not update status');
      fresh.complete(WindowsUpdateResponse(200,jsonEncode([release()])));
      await waitFor(()=>!updates.busy);
      expect(updates.pending,'4.01');
      expect(scheduled,['',digest]);
    });
  }

}
