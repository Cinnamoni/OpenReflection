// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../lib/desktop_preview_frames.dart';

class Session {
  final Process process;
  final StreamIterator<Map<String,dynamic>> replies;
  final List<int> legacyWire;
  final DesktopPreviewFrames? codec;
  final bool binary;
  final StreamSubscription<String> diagnostics;
  Session._(this.process,this.replies,this.codec,this.binary,this.diagnostics,this.legacyWire);
  static Future<Session> open(String java,String cp,bool binary)async{
    final p=await Process.start(java,['-Djava.awt.headless=true','-cp',cp,
      'org.openreflection.handoff.DesktopHost','--preview-transport-benchmark']);
    final codec=binary?DesktopPreviewFrames():null;
    final legacyWire=[0];
    Stream<Map<String,dynamic>> frames() async*{
      if(codec==null){
        yield* p.stdout.transform(utf8.decoder).transform(const LineSplitter())
          .map((line){
            // Synthetic metadata uses one non-ASCII character (雪); Base64 is ASCII.
            legacyWire[0]=line.length+2+(Platform.isWindows?2:1);
            return jsonDecode(line) as Map<String,dynamic>;
          });
      }else{
        await for(final chunk in p.stdout){yield* Stream.fromIterable(codec.add(chunk));}
        codec.finish();
      }
    }
    final allocations=<int,int>{};
    final diagnostic=p.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen((line){
      final parts=line.split(' ');
      if(parts.length==3&&parts[0]=='previewAllocation')allocations[int.parse(parts[1])]=int.parse(parts[2]);
      else stderr.writeln(line);
    });
    final session=Session._(p,StreamIterator(frames()),codec,binary,diagnostic,legacyWire);
    // Keep the same map alive, including entries produced after reply delivery.
    session.allocationsProxy=allocations;return session;
  }
  late Map<int,int> allocationsProxy;
  Future<(Uint8List,int,int)> one(int id,int fixture)async{
    final watch=Stopwatch()..start();
    process.stdin.writeln(jsonEncode({'id':id,'fixture':fixture,'binary':binary}));
    await process.stdin.flush();
    if(!await replies.moveNext().timeout(const Duration(seconds:15)))throw StateError('Renderer output closed');
    final reply=replies.current;
    if(reply['id']!=id)throw StateError('Wrong reply ID');
    final result=reply['result'] as Map;
    final payload=result['bytes'];
    final bytes=payload is Uint8List?payload:base64Decode((payload as Map)['__or_bytes'] as String);
    if(result['width']!=(fixture==0?300:1200)||result['label']!='雪')throw StateError('Metadata changed');
    final elapsed=watch.elapsedMicroseconds;
    final wire=codec?.lastWireBytes??legacyWire.single;
    // Time ends before re-serializing a legacy wire-length estimate.
    return (bytes,elapsed,wire);
  }
  Future<void> close()async{
    try{process.stdin.writeln('{"quit":true}');await process.stdin.close();
      if(await process.exitCode.timeout(const Duration(seconds:15))!=0)throw StateError('Benchmark renderer failed');
    }finally{await replies.cancel();await diagnostics.cancel();process.kill();}
  }
}
double percentile(List<int> values,double p){
  final sorted=List<int>.from(values)..sort();
  return sorted[(sorted.length*p).ceil()-1]/1000;
}
Future<void> main(List<String> args)async{
  if(args.length!=2)throw ArgumentError('Expected Java executable and classpath');
  final legacy=await Session.open(args[0],args[1],false);
  final binary=await Session.open(args[0],args[1],true);
  var id=0;
  try{
    for(int fixture=0;fixture<3;fixture++){
      final samples=<String,List<int>>{'legacy':[],'binary':[]};
      final ids=<String,List<int>>{'legacy':[],'binary':[]};
      final wire=<String,int>{};
      int pngSize=0,peakRss=ProcessInfo.currentRss;
      for(int trial=-5;trial<40;trial++){
        Uint8List? expected;
        for(final session in trial.isEven?[legacy,binary]:[binary,legacy]){
          final n=++id;
          final (bytes,us,count)=await session.one(n,fixture);
          final mode=session.binary?'binary':'legacy';
          if(expected!=null){
            if(expected.length!=bytes.length)throw StateError('PNG length mismatch');
            for(int i=0;i<bytes.length;i++)if(expected[i]!=bytes[i])throw StateError('PNG byte mismatch');
          }else{expected=bytes;}
          pngSize=bytes.length;
          if(trial>=0){samples[mode]!.add(us);ids[mode]!.add(n);wire[mode]=count;}
          if(ProcessInfo.currentRss>peakRss)peakRss=ProcessInfo.currentRss;
        }
      }
      await Future<void>.delayed(const Duration(milliseconds:100));
      for(final session in [legacy,binary]){
        final mode=session.binary?'binary':'legacy',time=samples[mode]!;
        final allocated=ids[mode]!.map((n)=>session.allocationsProxy[n]??-1).where((n)=>n>=0).toList();
        stdout.writeln(jsonEncode({'fixture':fixture,'mode':mode,'samples':time.length,'pngBytes':pngSize,
          'p50Ms':percentile(time,.5),'p95Ms':percentile(time,.95),'wireBytes':wire[mode],
          'javaMeanAllocatedBytes':allocated.isEmpty?null:allocated.reduce((a,b)=>a+b)~/allocated.length,
          'dartProcessPeakRssBothModes':peakRss}));
      }
    }
  }finally{await Future.wait([legacy.close(),binary.close()]);}
}
