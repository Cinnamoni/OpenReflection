package org.openreflection.handoff;
class ProgressCheck {
 public static void main(String[] args){
  for(int total:new int[]{1,127,128,255,256,59999,60000,60001,120016,512789,1080002}){
   byte[] data=new byte[total];
   for(int mtu:new int[]{20,244,509,512}){
    int old=0;
    for(int i=0;i<Photo.count(data);i++){
     int len=Photo.message(data,i).length;
     for(int j=1;j<=(len+mtu-2)/(mtu-1);j++){
      int v=TransferProgress.percent(total,i,len,j,mtu);
      assert v>=old&&v<=99;
      old=v;
     }
     assert old==Math.min(99,100*Math.min(total,(i+1)*Photo.PART)/total);
    }
    assert old==99;
   }
  }
  assert TransferProgress.percent(1000,0,1010,1,509)==49;
  assert !TransferProgress.outcome("Disconnected during LISTEN. GATT status 133").contains("GATT");
  System.out.println("Transfer progress checks passed");
 }
}
