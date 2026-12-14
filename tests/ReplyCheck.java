package org.openreflection.handoff;
class ReplyCheck {
 public static void main(String[] args){
  byte[] all=new byte[66];all[0]=3;all[1]=2;all[4]=4;all[5]=60;
  Reply r=new Reply();String result=null;
  for(int j=0;j<4;j++){
   int n=j==3?9:19;byte[] p=new byte[n+1];p[0]=(byte)(j==3?3:32+j);
   System.arraycopy(all,j*19,p,1,n);result=r.add(p);if(j<3)assert result==null;
  }
  assert result.contains("SUCCESS")&&result.contains("4/60");
  assert new Reply().add(new byte[]{0,5,4,3,2,0,9}).contains("ERROR_BUSY");
  for(byte[] bad:new byte[][]{{0,3,2,0},{0,3,2,0,0,3,2,0,0},{0,4,(byte)128},{0,3,2,0,0,4,1}})
   assert !new Reply().add(bad).contains("SUCCESS");
  assert new Reply().add(new byte[]{0,4,1,5}).contains("No status");
  System.out.println("Reply tests passed");
 }
}
