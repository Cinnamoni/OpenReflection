// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:typed_data';

/// The legacy JSON payload format remains valid alongside binary image frames.
abstract final class DesktopWireCodec {
  static Object? encode(Object? value){
    if(value is Uint8List)return {'__or_bytes':base64Encode(value)};
    if(value is Int32List)return {'__or_ints':value.toList()};
    if(value is Map)return value.map((key,v)=>MapEntry(key.toString(),encode(v)));
    if(value is Iterable)return value.map(encode).toList();
    return value;
  }
  static Object? decode(Object? value){
    if(value is Uint8List)return value;
    if(value is Map){
      if(value.containsKey('__or_bytes'))return base64Decode(value['__or_bytes'] as String);
      if(value.containsKey('__or_ints'))return Int32List.fromList((value['__or_ints'] as List).cast<int>());
      return value.map((key,v)=>MapEntry(key,decode(v)));
    }
    if(value is List)return value.map(decode).toList();
    return value;
  }
}

