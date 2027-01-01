import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart';
import 'package:openreflection_flutter/collage_store.dart';

void main(){
  test('only completed work is cleared and only compatible failures requeue',(){
    final rows=[for(final state in ['Completed','Failed','Interrupted','Cancelled','Paused','Queued'])
      DesktopBatchJob('a','b','current',{'n':1},state:state),
      DesktopBatchJob('c','d','old',{'n':1},state:'Failed')];
    final kept=batchWithoutCompleted(rows);
    expect(kept.map((j)=>j.state),['Failed','Interrupted','Cancelled','Paused','Queued','Failed']);
    expect(batchRetryFailed(kept,'current').map((j)=>j.state),
        ['Queued','Interrupted','Cancelled','Paused','Queued','Failed']);
    expect(rows[1].state,'Failed');
  });
  test('saved style and paper survive picker reordering',(){
    expect(collageChoice({'version':1,'style':1},'style',['Columns','Grid']),0);
    expect(collageChoice({'version':2,'paperId':'Ink'},'paper',['Sand','Sage','Ink']),2);
    expect(collageChoice({'version':2,'styleId':'Unknown'},'style',['Grid']),0);
    expect(()=>collageChoice({'version':1,'style':-1},'style',['Grid']),throwsFormatException);
  });
  test('decode respects requested size and pixel cap',(){
    expect(collageDecodeWidth(4000,3000,600,1200000),600);
    expect(collageDecodeWidth(4000,3000,4000,750000),1000);
    expect(collageDecodeWidth(40,30,600,1200000),40);
  });
  test('working snapshot is independent and disposable',()async{
    final data=Uint8List.fromList([1,2,3]);
    final source=await CollageSource.snapshot(data);
    data[0]=0;
    expect(await source.read(),[1,2,3]);
    await source.dispose();
    await expectLater(source.read(),throwsA(anything));
  });
}
