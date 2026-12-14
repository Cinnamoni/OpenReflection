package org.openreflection.handoff;
final class Init {
 private boolean sent;
 private int expected, fragments, bytes;
 private boolean complete;
 private static byte[] field(int tag,byte[] body){
  if(body.length>=128)throw new IllegalArgumentException();
  byte[] result=new byte[body.length+2];
  result[0]=(byte)tag;result[1]=(byte)body.length;
  System.arraycopy(body,0,result,2,body.length);return result;
 }
 private static byte[] join(byte[] a,byte[] b){
  byte[] c=java.util.Arrays.copyOf(a,a.length+b.length);
  System.arraycopy(b,0,c,a.length,b.length);return c;
 }
 byte[] begin(byte[] id,java.time.LocalDateTime time){
  if(sent||id==null||id.length!=6)throw new IllegalStateException();
  sent=true;
  byte[] data=id;
  if(time!=null){
   int year=time.getYear();
   if(year<128||year>=16384)throw new IllegalArgumentException();
   byte[] date={8,(byte)time.getHour(),16,(byte)time.getMinute(),24,(byte)time.getSecond(),
    32,(byte)time.getDayOfMonth(),40,(byte)(time.getDayOfWeek().getValue()%7),
    48,(byte)time.getMonthValue(),56,(byte)(128|(year&127)),(byte)(year>>>7)};
   data=join(id,join(field(10,field(10,date)),new byte[]{16,1}));
  }
  byte[] command=join(field(1,new byte[]{0,1}),field(2,data));
  return join(new byte[]{0},field(5,command));
 }
 byte[] openRequest(){
  if(sent)throw new IllegalStateException();
  sent=true;
  return join(new byte[]{0},field(5,join(field(1,new byte[]{0,2}),field(2,new byte[]{2}))));
 }
 void expectReply(){sent=true;}
 String accept(byte header,int length){
  if(!sent||complete||length<2)return "Unexpected or empty fragment.";
  int h=header&255;
  if((h&7)!=expected)return "Unexpected fragment sequence at fragment "+(fragments+1)+".";
  expected=(expected+1)&7;
  fragments++;bytes+=length-1;
  if((h&32)!=0)return null;
  complete=true;
  return "Final fragment received. "+fragments+" fragment(s), "+bytes+" payload bytes. Header class "+(h>>>6)+".";
 }
}
