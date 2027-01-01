import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';

class _Host implements Process {
  final output=StreamController<List<int>>();
  final input=StreamController<List<int>>();
  final methods=<String>[];
  final exit=Completer<int>();
  @override late final stdin=IOSink(input.sink);
  @override Stream<List<int>> get stdout=>output.stream;
  @override Stream<List<int>> get stderr=>const Stream.empty();
  @override Future<int> get exitCode=>exit.future;
  @override int get pid=>1;
  @override bool kill([ProcessSignal signal=ProcessSignal.sigterm]){
    if(exit.isCompleted)return false;
    exit.complete(1);
    output.close();
    stdin.close();
    return true;
  }
  _Host(){
    input.stream.transform(utf8.decoder).transform(const LineSplitter()).listen((line){
      final cmd=jsonDecode(line);
      methods.add(cmd['method']);
      if(cmd['method']=='render'){kill();return;}
      final result=cmd['method']=='source'?[0,1200,1600,9,{'__or_bytes':'AQ=='}]:true;
      output.add(utf8.encode('${jsonEncode({'id':cmd['id'],'result':result})}\n'));
    });
  }
}
void main(){
  test('explicit recovery reloads only source and does not replay output operations',()async{
    final hosts=<_Host>[];
    final worker=DesktopWorker.forTesting(()async{final host=_Host();hosts.add(host);return host;});
    await expectLater(worker.call('render',null),throwsStateError);
    expect(worker.stopped.value,isTrue);
    await expectLater(worker.call('export',null),throwsStateError);
    expect(hosts.length,1);
    final source=await worker.recover('123');
    expect(source![3],9);
    expect(hosts.last.methods,['catalog','settings','openProject','source']);
    expect(worker.stopped.value,isFalse);
    hosts.last.kill();
  });
  test('bulk work receives a longer deadline',(){
    expect(desktopRequestLimit('batchZip'),greaterThan(desktopRequestLimit('render')));
  });
}
