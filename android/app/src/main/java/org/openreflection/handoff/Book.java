package org.openreflection.handoff;
import android.graphics.*;
import android.graphics.pdf.PdfRenderer;
import android.os.ParcelFileDescriptor;
import android.text.StaticLayout;
import android.text.TextPaint;
import java.io.*;
import java.util.ArrayList;
import java.util.zip.*;

final class Book implements Closeable {
 static final String[] FONTS={"serif","sans-serif","monospace"};
 static final class Style {
  int size=46,margin=50,font=0,leading=115;
  boolean mono=true,manga;
  Style copy(){Style s=new Style();s.size=size;s.margin=margin;s.font=font;s.leading=leading;s.mono=mono;s.manga=manga;return s;}
 }
 private static class Page {
  int section,line,end,offset;
  Page(int section,int line,int end,int offset){this.section=section;this.line=line;this.end=end;this.offset=offset;}
 }
 private File tmp;
 private PdfRenderer pdf;
 private ZipFile zip;
 private ArrayList<Publication.Part> parts;
 private ArrayList<Page> pages=new ArrayList<>();
 private boolean reflow;
 final String key;
 Book(File dir,InputStream in,String key)throws Exception{
  this.key=key;
  try{
   tmp=File.createTempFile("reading-",".tmp",dir);
   try(FileOutputStream out=new FileOutputStream(tmp)){
    int total=0,n;byte[] buf=new byte[65536];
    while((n=in.read(buf))!=-1){
     if((total+=n)>256*1024*1024)throw new IOException("File exceeds 256 MiB");
     out.write(buf,0,n);
    }
   }
   byte[] head=new byte[1024];try(FileInputStream f=new FileInputStream(tmp)){f.read(head);}
   if(new String(head,"ISO-8859-1").contains("%PDF-")){
    ParcelFileDescriptor fd=ParcelFileDescriptor.open(tmp,ParcelFileDescriptor.MODE_READ_ONLY);
    try{pdf=new PdfRenderer(fd);}catch(Exception e){fd.close();throw e;}
    if(pdf.getPageCount()==0)throw new IOException("Empty PDF");
   }else{
    zip=new ZipFile(tmp);parts=Publication.read(zip);
    for(Publication.Part p:parts)if(!p.image)reflow=true;
   }
   tmp.delete();
  }catch(Exception|OutOfMemoryError e){close();throw e;}
 }
 public void close(){
  if(pdf!=null){pdf.close();pdf=null;}
  if(zip!=null)try{zip.close();}catch(IOException ignored){}
  if(tmp!=null)tmp.delete();
 }
 boolean text(){return reflow;}
 int count(){return pdf!=null?pdf.getPageCount():pages.size();}
 String type(){return pdf!=null?"PDF":reflow?"EPUB":"Comic";}
 private StaticLayout layout(String t,Style s){
  TextPaint p=new TextPaint(Paint.ANTI_ALIAS_FLAG|Paint.SUBPIXEL_TEXT_FLAG);
  p.setColor(Color.BLACK);p.setTextSize(s.size);p.setTypeface(Typeface.create(FONTS[s.font],0));
  return StaticLayout.Builder.obtain(t,0,t.length(),p,1200-2*s.margin)
    .setLineSpacing(0,s.leading/100f).setIncludePad(true).setUseLineSpacingFromFallbacks(true).build();
 }
 int paginate(Style style,int old){
  if(pdf!=null)return Math.min(old,count()-1);
  Page anchor=old>=0&&old<pages.size()?pages.get(old):null;
  int next=old;
  ArrayList<Page> fresh=new ArrayList<>();
  for(int i=0;i<parts.size();i++){
   Publication.Part part=parts.get(i);
   if(part.image)fresh.add(new Page(i,0,0,0));
   else{
    StaticLayout l=layout(part.content,style);
    for(int line=0;line<l.getLineCount();){
     int end=line+1;
     while(end<l.getLineCount()&&l.getLineBottom(end)-l.getLineTop(line)<=1600-style.margin*2)end++;
     fresh.add(new Page(i,line,end,l.getLineStart(line)));line=end;
    }
   }
  }
  if(anchor!=null)for(int i=0;i<fresh.size();i++){
   Page p=fresh.get(i);if(p.section==anchor.section&&p.offset<=anchor.offset)next=i;
  }
  pages=fresh;return Math.max(0,Math.min(next,count()-1));
 }
 private RectF fit(float w,float h,int m){
  float k=Math.min((1200-2*m)/w,(1600-2*m)/h);
  return new RectF(600-w*k/2,800-h*k/2,600+w*k/2,800+h*k/2);
 }
 byte[] render(int index,Style s,Panel panel)throws Exception{
  Bitmap surface=Bitmap.createBitmap(1200,1600,Bitmap.Config.ARGB_8888);
  Canvas canvas=new Canvas(surface);canvas.drawColor(Color.WHITE);
  if(pdf!=null){
   try(PdfRenderer.Page page=pdf.openPage(index)){
    RectF bounds=fit(page.getWidth(),page.getHeight(),s.margin);
    Matrix matrix=new Matrix();matrix.setRectToRect(new RectF(0,0,page.getWidth(),page.getHeight()),bounds,Matrix.ScaleToFit.CENTER);
    page.render(surface,null,matrix,PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);
   }
  }else{
   Page page=pages.get(index);Publication.Part item=parts.get(page.section);
   if(item.image){
    byte[] data=Publication.bytes(zip,item.content,32*1024*1024);
    Bitmap b=ImageDecoder.decodeBitmap(ImageDecoder.createSource(java.nio.ByteBuffer.wrap(data)),(decoder,info,src)->{
     decoder.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);
     decoder.setTargetSampleSize(Math.max(1,(Math.max(info.getSize().getWidth(),info.getSize().getHeight())+2999)/3000));
    });
    canvas.drawBitmap(b,null,fit(b.getWidth(),b.getHeight(),s.margin),new Paint(Paint.FILTER_BITMAP_FLAG));b.recycle();
   }else{
    StaticLayout l=layout(item.content,s);
    canvas.translate(s.margin,s.margin-l.getLineTop(page.line));
    canvas.clipRect(0,l.getLineTop(page.line),l.getWidth(),l.getLineBottom(page.end-1));
    l.draw(canvas);
   }
  }
  int[] p=new int[1920000];surface.getPixels(p,0,1200,0,0,1200,1600);surface.recycle();
  if(s.manga){Profile.MANGA.prepare(p,0,0,1200,1600,55,10);return Colour.raster(p,0,100,0,true);}
  return s.mono?FrameTools.mono(p):Scene.raster(p,panel,100,70);
 }
}
