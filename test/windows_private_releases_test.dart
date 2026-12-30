// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_updates.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  // Build a synthetic input without storing a credential literal.
  final token=String.fromCharCodes([... 'github_pat_'.codeUnits,...List.filled(40,120)]);
  final api=Uri.parse(WindowsUpdateService.endpoint);

  test('only the canonical repository metadata and asset requests accept a token',(){
    expect(WindowsReleaseAccess.headers(api,null).containsKey(HttpHeaders.authorizationHeader),isFalse);
    expect(WindowsReleaseAccess.headers(api,token)[HttpHeaders.authorizationHeader],'Bearer $token');
    final asset=WindowsReleaseAccess.asset(123);
    expect(asset.toString(),'https://api.github.com/repos/Cinnamoni/OpenReflection/releases/assets/123');
    expect(WindowsReleaseAccess.headers(asset,token,assetId:123)[HttpHeaders.acceptHeader],'application/octet-stream');
    for(final target in [
      Uri.parse('https://release-assets.githubusercontent.com/download'),
      Uri.parse('https://objects.githubusercontent.com/download'),
      api.replace(host:'github.com'),api.replace(scheme:'http'),
      api.replace(path:'/repos/other/example/releases'),asset.replace(query:'extra=1'),
    ]){
      expect(()=>WindowsReleaseAccess.headers(target,token),throwsFormatException);
      expect(()=>WindowsReleaseAccess.headers(target,token,assetId:123),throwsFormatException);
    }
    expect(()=>WindowsReleaseAccess.asset(null),throwsFormatException);
    expect(()=>WindowsReleaseAccess.asset(-1),throwsFormatException);
  });

  test('uses only the numeric installer ID, ignoring arbitrary API links',(){
    const name='OpenReflection-3.77-Windows-x64-Setup.exe';
    const release='https://github.com/Cinnamoni/OpenReflection/releases';
    final parsed=WindowsStableRelease.parse({
      'draft':false,'prerelease':false,'tag_name':'v3.77','html_url':'$release/tag/v3.77',
      'assets':[{'name':name,'state':'uploaded','id':42,'size':512,
        'digest':'sha256:${'a'*64}','url':'https://example.invalid/',
        'browser_download_url':'$release/download/v3.77/$name'}],
    })!;
    expect(parsed.installerId,42);
    expect(parsed.bytes,512);
    expect(parsed.digest,'a'*64);
  });

  test('invalid input stays out of the native channel and saved state never reads the secret',()async{
    const channel=MethodChannel('org.openreflection/file_dialog');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(channel,(call)async{
      calls.add(call.method);
      if(call.method=='saveWindowsReleaseAccess')expect(call.arguments,token);
      return true;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    for(final bad in ['', 'github_pat_short','ghp_${'a'*40}','$token\r\nx',token*10]){
      expect(await WindowsReleaseAccess.save(bad),isFalse);
    }
    expect(calls,isEmpty);
    expect(await WindowsReleaseAccess.save(token),isTrue);
    expect(await WindowsReleaseAccess.saved(),isTrue);
    expect(await WindowsReleaseAccess.remove(),isTrue);
    expect(calls,['saveWindowsReleaseAccess','hasWindowsReleaseAccess','removeWindowsReleaseAccess']);
  });
}
