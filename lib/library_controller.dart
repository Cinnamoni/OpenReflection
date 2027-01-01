// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';

class LibraryController {
  final MethodChannel channel;
  const LibraryController(this.channel);

  Future<({Map index,List projects})> load(String? initial)async{
    final index=jsonDecode(initial??(await channel.invokeMethod<String>('libraryIndex'))!) as Map;
    final projects=(await channel.invokeMethod<List>('projects',true))!;
    return (index:index,projects:projects);
  }

  Future<bool> export(List<Map<String,dynamic>> rows,{required bool track,
      required void Function(int) progress})async{
    bool polling=false,finished=false;
    Timer? timer;
    if(track){
      timer=Timer.periodic(const Duration(milliseconds:350),(_)async{
        if(polling||finished)return;
        polling=true;
        try{
          final count=await channel.invokeMethod<int>('libraryExportProgress');
          if(!finished&&count!=null&&count!=-1)progress(count);
        }on PlatformException{/* Progress is optional. */}
        on MissingPluginException{/* Old hosts can still export. */}
        finally{polling=false;}
      });
    }
    try{
      final result=await channel.invokeMethod('libraryExport',rows);
      return track&&result==0;
    }finally{finished=true;timer?.cancel();}
  }
  Future<bool?> cancelExport()=>channel.invokeMethod<bool>('libraryExportCancel');
}
