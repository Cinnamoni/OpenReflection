// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final channel=WindowsPreviewWindow.channel;
  final rendered=Uint8List.fromList([1,2,3]),original=Uint8List.fromList([4,5,6]);
  tearDown(()=>messenger.setMockMethodCallHandler(channel,null));

  test('Detached comparison sends both immutable approved PNGs and monitor preference',()async{
    final calls=<MethodCall>[];
    messenger.setMockMethodCallHandler(channel,(call)async{
      calls.add(call);
      return {'opened':true,'onOtherDisplay':true,'displayCount':2};
    });
    final placement=await WindowsPreviewWindow.open(rendered:rendered,original:original,anotherDisplay:true);
    expect(placement.onOtherDisplay,isTrue);
    expect(placement.displayCount,2);
    expect(calls.single.method,'open');
    expect(calls.single.arguments,{'rendered':rendered,'original':original,'anotherDisplay':true});
  });

  test('Single proof has no original, and one-display fallback remains a successful open',()async{
    final calls=<MethodCall>[];
    messenger.setMockMethodCallHandler(channel,(call)async{
      calls.add(call);
      if(call.method=='close')return true;
      return {'opened':true,'onOtherDisplay':false,'displayCount':1};
    });
    final placement=await WindowsPreviewWindow.open(rendered:rendered,anotherDisplay:true);
    expect(placement.onOtherDisplay,isFalse);
    expect(placement.displayCount,1);
    expect(calls.single.arguments,{'rendered':rendered,'anotherDisplay':true});
    await WindowsPreviewWindow.close();
    expect(calls.last.method,'close');
  });

  test('Live updates are session-scoped and do not reopen the window',()async{
    final calls=<MethodCall>[];
    const session='project-1/session-1';
    messenger.setMockMethodCallHandler(channel,(call)async{
      calls.add(call);
      if(call.method=='open')return {'opened':true,'onOtherDisplay':false,'displayCount':1};
      return call.method=='closeLive';
    });
    await WindowsPreviewWindow.open(rendered:rendered,liveToken:session);
    expect(calls.single.arguments,{'rendered':rendered,'anotherDisplay':false,'liveToken':session});
    expect(await WindowsPreviewWindow.update(session,original),isFalse);
    expect(calls.last.method,'update');
    expect(calls.last.arguments,{'liveToken':session,'rendered':original});
    await WindowsPreviewWindow.closeLive(session);
    expect(calls.last.method,'closeLive');
    expect(calls.last.arguments,session);
    expect(calls.where((call)=>call.method=='open'),hasLength(1));
  });

  test('Invalid snapshots and malformed native responses cannot report success',()async{
    int calls=0;
    messenger.setMockMethodCallHandler(channel,(_)async{
      calls++;
      return {'opened':true,'onOtherDisplay':true,'displayCount':-1};
    });
    await expectLater(WindowsPreviewWindow.open(rendered:Uint8List(0)),throwsArgumentError);
    await expectLater(WindowsPreviewWindow.open(rendered:rendered,original:Uint8List(0)),throwsArgumentError);
    expect(calls,0);
    await expectLater(WindowsPreviewWindow.open(rendered:rendered),throwsStateError);
    expect(calls,1);
    messenger.setMockMethodCallHandler(channel,(_)async=>throw PlatformException(code:'preview_window'));
    await expectLater(WindowsPreviewWindow.open(rendered:rendered),throwsA(isA<PlatformException>()));
  });
}
