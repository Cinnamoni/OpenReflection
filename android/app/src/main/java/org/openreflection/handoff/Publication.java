package org.openreflection.handoff;
import java.io.*;
import java.util.*;
import java.util.zip.*;
import javax.xml.parsers.*;
import org.xml.sax.*;
import org.xml.sax.helpers.DefaultHandler;

final class Publication {
 static final class Part {
  final String content;final boolean image;
  Part(String s,boolean photo){content=s;image=photo;}
 }
 static int natural(String a,String b){
  int i=0,j=0;
  while(i<a.length()&&j<b.length()){
   char c=Character.toLowerCase(a.charAt(i)),d=Character.toLowerCase(b.charAt(j));
   if(c>='0'&&c<='9'&&d>='0'&&d<='9'){
    int l=i,r=j;
    while(i<a.length()&&Character.isDigit(a.charAt(i)))i++;
    while(j<b.length()&&Character.isDigit(b.charAt(j)))j++;
    while(l<i-1&&a.charAt(l)=='0')l++;
    while(r<j-1&&b.charAt(r)=='0')r++;
    if(i-l!=j-r)return (i-l)-(j-r);
    int cmp=a.substring(l,i).compareTo(b.substring(r,j));if(cmp!=0)return cmp;
   }else{if(c!=d)return c-d;i++;j++;}
  }
  return (a.length()-i)-(b.length()-j);
 }
 static byte[] bytes(ZipFile z,String path,int limit)throws IOException{
  ZipEntry e=z.getEntry(path);
  if(e==null||e.getSize()>limit)throw new IOException("Missing or oversized book entry");
  try(InputStream in=z.getInputStream(e);ByteArrayOutputStream out=new ByteArrayOutputStream()){
   byte[] buf=new byte[16384];int n;
   while((n=in.read(buf))!=-1){if(out.size()+n>limit)throw new IOException("Entry too large");out.write(buf,0,n);}
   return out.toByteArray();
  }
 }
 static String resolve(String path,String href){
  if(href==null||href.contains(":"))return "";
  String value=href.split("#",-1)[0];
  try{value=java.net.URLDecoder.decode(value.replace("+","%2B"),"UTF-8");}catch(Exception ignored){}
  String full=path.substring(0,path.lastIndexOf('/')+1)+value;
  ArrayDeque<String> parts=new ArrayDeque<>();
  for(String s:full.split("/")){
   if("..".equals(s)){if(parts.isEmpty())return "";parts.removeLast();}
   else if(!s.isEmpty()&&!".".equals(s))parts.add(s);
  }
  return String.join("/",parts);
 }
 static void parse(byte[] data,DefaultHandler handler)throws Exception{
  String xml=new String(data,"UTF-8");
  if(xml.contains("<!ENTITY"))throw new IOException("Unsupported XML entities");
  xml=xml.replaceFirst("(?is)<!DOCTYPE[^>]*>","").replace("&nbsp;","&#160;");
  SAXParserFactory fac=SAXParserFactory.newInstance();fac.setNamespaceAware(true);
  XMLReader reader=fac.newSAXParser().getXMLReader();
  reader.setEntityResolver((pub,sys)->{throw new SAXException("External reference");});
  reader.setContentHandler(handler);reader.setErrorHandler(handler);
  reader.parse(new InputSource(new StringReader(xml)));
 }
 static ArrayList<Part> read(ZipFile z)throws Exception{
  ArrayList<Part> out=new ArrayList<>();
  if(z.size()>30000)throw new IOException("Too many archive entries");
  if(z.getEntry("META-INF/container.xml")==null){
   ArrayList<String> names=new ArrayList<>();Enumeration<? extends ZipEntry> entries=z.entries();
   while(entries.hasMoreElements()){
    String name=entries.nextElement().getName();
    if(!name.startsWith("__MACOSX/")&&!name.contains("/.")&&!name.startsWith(".")&&name.matches("(?i).*\\.(png|jpe?g|webp|gif|bmp|avif)"))names.add(name);
   }
   names.sort(Publication::natural);for(String name:names)out.add(new Part(name,true));
  }else{
   String[] opf={null};
   parse(bytes(z,"META-INF/container.xml",524288),new DefaultHandler(){
    public void startElement(String u,String n,String q,Attributes a){if(n.equals("rootfile")&&opf[0]==null)opf[0]=a.getValue("full-path");}
   });
   if(opf[0]==null)throw new IOException("Missing EPUB package");
   Map<String,String> items=new HashMap<>();List<String> spine=new ArrayList<>();
   parse(bytes(z,opf[0],2097152),new DefaultHandler(){
    public void startElement(String u,String n,String q,Attributes a){
     if(n.equals("item"))items.put(a.getValue("id"),resolve(opf[0],a.getValue("href")));
     if(n.equals("itemref"))spine.add(a.getValue("idref"));
    }
   });
   long total=0;
   for(String ref:spine){
    String path=items.get(ref);if(path==null)throw new IOException("Incomplete EPUB");
    if(path.matches("(?i).*\\.(jpe?g|png|webp)")){out.add(new Part(path,true));continue;}
    byte[] content=bytes(z,path,4194304);total+=content.length;
    if(total>24000000||out.size()>10000)throw new IOException("Book too large");
    class Chapter extends DefaultHandler{
     boolean body;int hidden;StringBuilder buf=new StringBuilder();
     void flush(){String text=buf.toString().replaceAll("[ \\t]*\\n[ \\t]*","\n").replaceAll("\\n{3,}","\n\n").trim();
      if(!text.isEmpty())out.add(new Part(text,false));buf.setLength(0);}
     public void startElement(String u,String n,String q,Attributes a){
      if(n.equals("body"))body=true;
      if(n.equals("script")||n.equals("style"))hidden++;
      if(!body||hidden>0)return;
      if(n.equals("br"))buf.append('\n');
      if(n.equals("img")||n.equals("image")){
       String href=a.getValue("src");if(href==null)href=a.getValue("href");if(href==null)href=a.getValue("http://www.w3.org/1999/xlink","href");
       String key=resolve(path,href);
       if(z.getEntry(key)!=null&&key.matches("(?i).*\\.(jpeg|jpg|png|webp|gif|bmp|avif)")){flush();out.add(new Part(key,true));}
       else if(a.getValue("alt")!=null)buf.append(a.getValue("alt"));
      }
     }
     public void characters(char[] c,int start,int len){
      if(body&&hidden==0)for(int i=start;i<start+len;i++){
       if(Character.isWhitespace(c[i])){if(buf.length()>0&&!Character.isWhitespace(buf.charAt(buf.length()-1)))buf.append(' ');}
       else buf.append(c[i]);
      }
     }
     public void endElement(String u,String n,String q){
      if(n.equals("body"))body=false;
      if(n.equals("script")||n.equals("style"))hidden--;
      if(body&&(n.equals("p")||n.equals("div")||n.equals("li")||n.matches("h[1-6]")))buf.append('\n');
     }
    }
    Chapter chapter=new Chapter();parse(content,chapter);chapter.flush();
   }
  }
  if(out.isEmpty())throw new IOException("No readable pages");
  return out;
 }
}
