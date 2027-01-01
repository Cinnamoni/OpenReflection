// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart' show mapEquals;

typedef Recipe = Map<String,num>;
typedef GestureSnapshot = ({Recipe before,List<Recipe> redo,Recipe? oldest});

/// Owns the history stacks. Gesture rollback is valid only for the same entry.
class EditorHistory {
  static const limit=30;
  final past=<Recipe>[],future=<Recipe>[];
  GestureSnapshot? gesture;

  void remember(Recipe current){
    future.clear();
    if(past.length>=limit)past.removeAt(0);
    past.add({...current});
  }
  Recipe? step(Recipe current,{required bool forward}){
    final from=forward?future:past,to=forward?past:future;
    if(from.isEmpty)return null;
    to.add({...current});
    return from.removeLast();
  }
  GestureSnapshot begin(Recipe current){
    final redo=List<Recipe>.of(future);
    final oldest=past.length>=limit?past.first:null;
    remember(current);
    return (before:past.last,redo:redo,oldest:oldest);
  }
  void settle(GestureSnapshot? entry,Recipe current){
    if(entry==null||past.isEmpty||!identical(past.last,entry.before)||
        !mapEquals(current,entry.before))return;
    past.removeLast();
    if(entry.oldest!=null)past.insert(0,entry.oldest!);
    future..clear()..addAll(entry.redo);
  }
}
