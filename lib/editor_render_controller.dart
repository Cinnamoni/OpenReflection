// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';

/// Coalesce preview work without keeping a reference to a widget or image.
class EditorRenderController {
  Timer? _timer;
  int? _width;
  bool _running=false;
  void cancel(){
    _timer?.cancel();
    _width=null;
  }
  void schedule({required bool cached,required double draftCost,required Future<void> Function() render}){
    _timer?.cancel();
    _timer=Timer(Duration(milliseconds:cached?0:draftCost>95?120:65),render);
  }
  Future<void> draft(int width,bool Function() active,Future<void> Function(int) draw)async{
    _width=width;
    if(_running)return;
    _running=true;
    try{
      while(active()&&_width!=null){
        final next=_width!;
        _width=null;
        try{await draw(next);}catch(_){/* Final rendering remains independent. */}
      }
    }finally{_running=false;}
  }
}
