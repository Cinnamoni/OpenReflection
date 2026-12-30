// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';

class _Transport extends Fake implements Process {
  final input=StreamController<List<int>>();
  final output=StreamController<List<int>>();
  final diagnostic=StreamController<List<int>>();
  final exited=Completer<int>();
  final _requests=Queue<Map>();
  Completer<void>? _available;
  final Future<int>? observedExit;
  _Transport({this.observedExit}){
    // Drain input even if the worker dies before writing its first request.
    // An unlistened single-subscription controller never completes close().
    input.stream.transform(utf8.decoder).transform(const LineSplitter()).listen((line){
      _requests.add(jsonDecode(line) as Map);
      final available=_available;
      _available=null;
      available?.complete();
    });
  }
  @override late final IOSink stdin=IOSink(input.sink);
  @override Stream<List<int>> get stdout=>output.stream;
  @override Stream<List<int>> get stderr=>diagnostic.stream;
  @override Future<int> get exitCode=>observedExit??exited.future;
  int kills=0;
  @override bool kill([ProcessSignal signal=ProcessSignal.sigterm]){
    kills++;
    if(!exited.isCompleted)exited.complete(-1);
    return true;
  }
  Future<Map> next()async{
    while(_requests.isEmpty){
      await (_available??=Completer<void>()).future.timeout(const Duration(seconds:2));
    }
    return _requests.removeFirst();
  }
  void reply(Map request,Object? result){
    output.add(utf8.encode('${jsonEncode({'id':request['id'],'result':result})}\n'));
  }
  Future<void> dispose()async{
    await stdin.close();
    if(!output.isClosed)await output.close();
    if(!diagnostic.isClosed)await diagnostic.close();
    if(!exited.isCompleted)exited.complete(0);
  }
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Windows startup Retry can relaunch after a transient pre-process spawn failure',()async{
    final pipe=_Transport();
    addTearDown(pipe.dispose);
    int launches=0;
    final worker=DesktopWorker.forTesting(()async{
      if(++launches==1)throw const ProcessException('bundled-java',[],'Temporarily unavailable');
      return pipe;
    });
    // These calls share the same unsuccessful startup; neither started a
    // renderer or acquired state that must be preserved across a retry.
    await Future.wait([
      expectLater(worker.call('catalog',null),throwsA(isA<ProcessException>())),
      expectLater(worker.call('settings',null),throwsA(isA<ProcessException>())),
    ]);
    expect(launches,1);
    final catalog=worker.call('catalog',null);
    final settings=worker.call('settings',null);
    final first=await pipe.next(),second=await pipe.next();
    expect([first['method'],second['method']],['catalog','settings']);
    expect(first['id'],isNot(second['id']));
    // Out-of-order replies remain associated with the right caller.
    pipe.reply(second,{'hardware':'skipper'});
    pipe.reply(first,{'Profile':['Default']});
    expect(await catalog,{'Profile':['Default']});
    expect(await settings,{'hardware':'skipper'});
    expect(launches,2);
  });

  test('Windows renderer stdout EOF settles every in-flight request before exit',()async{
    final pipe=_Transport();
    addTearDown(pipe.dispose);
    int launches=0;
    final worker=DesktopWorker.forTesting(()async{launches++;return pipe;});
    final render=worker.call('render',{'Color':42});
    final save=worker.call('saveProject',{'id':'photo'});
    final checked=Future.wait([
      expectLater(render.timeout(const Duration(seconds:2)),throwsStateError),
      expectLater(save.timeout(const Duration(seconds:2)),throwsStateError),
    ]);
    expect((await pipe.next())['method'],'render');
    expect((await pipe.next())['method'],'saveProject');
    expect(pipe.exited.isCompleted,false,reason:'Simulate pipe closure before host exit notification');
    await pipe.output.close();
    await checked;
    expect(pipe.kills,1,reason:'Terminate only the broken worker');
    await expectLater(worker.call('catalog',null),throwsStateError);
    expect(launches,1,reason:'Never restart a worker that held the active edit');
  });

  test('Windows renderer input closure settles pending work without silently restarting',()async{
    final pipe=_Transport();
    addTearDown(pipe.dispose);
    final worker=DesktopWorker.forTesting(()async=>pipe);
    final render=worker.call('render',{'Color':42});
    final checked=expectLater(render.timeout(const Duration(seconds:2)),throwsStateError);
    expect((await pipe.next())['method'],'render');
    await pipe.stdin.close();
    await checked;
    expect(pipe.kills,1);
    await expectLater(worker.call('catalog',null),throwsStateError);
  });

  test('A renderer already exited at launch does not strand the first request',()async{
    final pipe=_Transport();
    addTearDown(pipe.dispose);
    pipe.exited.complete(17);
    final worker=DesktopWorker.forTesting(()async=>pipe);
    await expectLater(worker.call('catalog',null).timeout(const Duration(seconds:2)),throwsStateError);
    // Process.exitCode is asynchronous: a write can race the exit
    // notification. The first write must still settle, and subsequent
    // requests cannot be queued once the failure has been observed.
    await Future<void>.delayed(Duration.zero);
    final submitted=pipe._requests.length;
    await expectLater(worker.call('settings',null),throwsStateError);
    await Future<void>.delayed(Duration.zero);
    expect(pipe.kills,1);
    expect(pipe._requests.length,submitted);
  });

  test('A known exit during setup prevents enqueueing any request',()async{
    final pipe=_Transport(observedExit:SynchronousFuture<int>(17));
    addTearDown(pipe.dispose);
    final worker=DesktopWorker.forTesting(()async=>pipe);
    await expectLater(worker.call('catalog',null).timeout(const Duration(seconds:2)),throwsStateError);
    await expectLater(worker.call('settings',null),throwsStateError);
    await Future<void>.delayed(Duration.zero);
    expect(pipe.kills,1);
    expect(pipe._requests,isEmpty,reason:'Never enqueue after the exit callback has run');
  });
  test('Actual DesktopWorker negotiates preview frames and preserves legacy fallback and ownership',()async{
    final pipe=_Transport();addTearDown(pipe.dispose);
    final worker=DesktopWorker.forTesting(()async=>pipe);
    final render=worker.call('render',{'Color':42});
    final draft=worker.call('draft',{'Color':41});
    final settings=worker.call('settings',null);
    final first=await pipe.next(),second=await pipe.next(),third=await pipe.next();
    expect(first['binaryPreview'],true);expect(second['binaryPreview'],true);
    expect(third.containsKey('binaryPreview'),false);
    final payload=Uint8List.fromList(List.generate(84003,(i)=>i%256));
    // Emulate the legacy host ignoring negotiation for this draft.
    pipe.reply(second,{'bytes':{'__or_bytes':base64Encode([3,2,1])}});
    pipe.reply(third,{'hardware':'skipper'});
    final header=utf8.encode(jsonEncode({'id':first['id'],'binaryPreview':payload.length,
      'result':{'width':1200,'thumb':{'__or_bytes':base64Encode([1,2,3])}}})+'\n');
    final combined=[...header,...payload];
    for(int offset=0;offset<combined.length;offset+=701)
      pipe.output.add(combined.sublist(offset,(offset+701).clamp(0,combined.length).toInt()));
    final result=await render as Map;
    expect(result['bytes'],isA<Uint8List>());
    expect(result['bytes'],payload);expect(result['thumb'],[1,2,3]);
    expect((await draft as Map)['bytes'],[3,2,1]);
    expect(await settings,{'hardware':'skipper'});
    final next=worker.call('render',null),request=await pipe.next();
    pipe.output.add([...utf8.encode(jsonEncode({'id':request['id'],'binaryPreview':3,'result':{}})+'\n'),255,10,0]);
    expect((await next as Map)['bytes'],[255,10,0]);
    expect(result['bytes'],payload,reason:'Previously decoded proof owns independent bytes');
  });

  test('Truncated binary response fails all pending requests and never restarts',()async{
    final pipe=_Transport();addTearDown(pipe.dispose);
    final worker=DesktopWorker.forTesting(()async=>pipe);
    final render=worker.call('render',null),settings=worker.call('settings',null);
    final check=Future.wait([expectLater(render,throwsFormatException),expectLater(settings,throwsFormatException)]);
    final request=await pipe.next();await pipe.next();
    pipe.output.add([...utf8.encode(jsonEncode({'id':request['id'],'binaryPreview':100,'result':{}})+'\n'),1,2]);
    await pipe.output.close();await check;expect(pipe.kills,1);
    await expectLater(worker.call('settings',null),throwsStateError);
  });
}
