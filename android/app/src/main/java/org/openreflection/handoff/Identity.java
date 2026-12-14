package org.openreflection.handoff;
import java.nio.charset.StandardCharsets;
final class Identity {
 static byte[] read(byte[] p){
  if(p==null||p.length==0||p.length>256)return null;
  int lang=p[0]&63;
  boolean text=lang>=1&&lang<=8&&(p[0]&64)==0&&lang+1<p.length;
  for(int i=1;text&&i<=lang;i++)text=(p[i]>='a'&&p[i]<='z')||(p[i]>='A'&&p[i]<='Z')||p[i]=='-';
  int start=text?lang+1:0;
  String s=new String(p,start,p.length-start,text&&(p[0]&128)!=0?StandardCharsets.UTF_16:StandardCharsets.UTF_8).replace("\0","").trim();
  if(!s.matches("[0-9A-Fa-f]{12}"))return null;
  byte[] id=new byte[6];
  for(int i=0;i<6;i++)id[i]=(byte)Integer.parseInt(s.substring(i*2,i*2+2),16);
  return id;
 }
 static boolean matches(byte[] id,byte[] ad){
  if(id==null||id.length!=6||ad==null||ad.length<6)return false;
  for(int i=0;i<6;i++)if(id[i]!=ad[i])return false;
  return true;
 }
}
