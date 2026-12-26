// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Linked sends preserve independent history and the project name',(){
    final index={'tags':{'p':{'name':'Study','album':'Winter'}},'photos':[
      {'kind':'favorite','project':'p','hash':'h','id':'f','date':1},
      for(final i in [2,3]){'kind':'sent','project':'p','hash':'h','id':'s$i','date':i}
    ]};
    final records=app.libraryRecords([['p',0,null,16]],index);
    expect(records.length,4);
    expect(records.first['sent'],3);
    for(final r in records){
      expect(r['name'],'Study');
      expect(r['album'],'Winter');
      expect(r['star'],isTrue);
      expect(r['count'],2);
    }
    expect(records.last['pin'],'f');
    expect((index['photos'] as List).last.containsKey('pin'),isFalse);
  });
  test('Legacy photos remain independent even at identical timestamps',(){
    final rows=app.libraryRecords([['p',1,null,4]],{'tags':{'p':{'name':'Old','star':true}},'photos':[
      {'kind':'favorite','date':1,'id':'a'},
      {'kind':'sent','date':1,'id':'b'}
    ]});
    expect(rows.first['star'],true);
    expect(rows.first['count'],0);
    expect(rows.last['linked'],false);
    expect(rows.last['star'],isNull);
    expect(rows.last['name'],isNot('Old'));
  });
}
