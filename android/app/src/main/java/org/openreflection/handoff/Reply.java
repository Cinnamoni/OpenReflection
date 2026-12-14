package org.openreflection.handoff;
import java.util.Arrays;
final class Reply {
 private static final String[] STATUS={"SUCCESS","ERROR","NOT_SUPPORT","DATA_ERROR","SESSION_ERROR","PERMISSION_ERROR","NOT_FOUND","BUFFER_OVER_RUN","SESSION_ID_NOT_VALID","ERROR_BUSY"};
 private final byte[] data=new byte[8192];
 private int used;
 private boolean done;
 private final boolean auth;
 boolean eligible,success;
 Reply(){this(false);}
 Reply(boolean auth){this.auth=auth;}
 private int family=-1;
 void clear(){Arrays.fill(data,(byte)0);done=true;}
 String add(byte[] p){
  if(done||p.length<2||p.length-1>data.length-used)return "Invalid reply length.";
  if(family<0)family=(p[0]&255)>>>6;
  if(family!=((p[0]&255)>>>6))return "Inconsistent reply headers.";
  System.arraycopy(p,1,data,used,p.length-1);used+=p.length-1;
  if((p[0]&32)!=0)return null;
  try{return decode(data,0,used,0);}
  catch(IllegalArgumentException e){return "Unrecognized reply structure. Status unknown.";}
  finally{clear();}
 }
 private String decode(byte[] b,int i,int end,int depth){
  int status=-1,size=-1,start=-1;
  StringBuilder fields=new StringBuilder();
  while(i<end){
   if(end-i<2)throw new IllegalArgumentException();
   int tag=b[i++]&255,len=b[i++]&255;
   if(len>=128){
    int n=len&127;if(n<1||n>2||end-i<n)throw new IllegalArgumentException();
    len=0;while(n-->0)len=(len<<8)|(b[i++]&255);
    if(len<128)throw new IllegalArgumentException();
   }
   if(len>end-i)throw new IllegalArgumentException();
   if(tag==5&&depth==0&&i+len==end&&fields.length()==0)return decode(b,i,end,1);
   if(fields.length()<70)fields.append(" ").append(tag).append("/").append(len);
   if(tag==3){
    if(len!=2||status!=-1)throw new IllegalArgumentException();
    status=((b[i]&255)<<8)|(b[i+1]&255);
   }
   if(tag==4){if(size!=-1)throw new IllegalArgumentException();size=len;start=i;}
   i+=len;
  }
  String shape="\nFields (type/length)"+fields;
  if(status<0)return "No status field."+shape;
  String name=status<STATUS.length?STATUS[status]:"UNKNOWN";
  success=status==0&&family==0;
  if(auth)return "Open authentication: "+name+" ("+status+")."+shape;
  if(status==0&&size>0&&family==0)eligible=Info.eligible(b,start,size);
  return "Session start: "+name+" ("+status+")."+shape+
   (status==0&&size>0?"\n"+Info.describe(b,start,size):"");
 }
}
