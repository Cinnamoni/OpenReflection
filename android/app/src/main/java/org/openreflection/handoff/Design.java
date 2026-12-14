package org.openreflection.handoff;
import android.graphics.*;
import android.content.ContentResolver;
import android.net.Uri;
import android.text.*;
import java.util.*;
import java.time.*;
import java.time.format.*;
final class Design {
 static final String[] names={"Collage","Calendar","Weekly planner","Family schedule","Poster"};
 static final String[] week={"Mon","Tue","Wed","Thu","Fri","Sat","Sun"};
 static final int[] accents={0xff1e2126,0xffac3028,0xff254b91,0xff216743};
 int type,variant,gap=16,border=36,radius=18,accent,font,size=90;
 boolean black;
 String title="",body="",members="Alex, Sam",entries="";
 YearMonth month=YearMonth.now();
 ArrayList<Uri> pics=new ArrayList<>();
 Design copy(){
  Design d=new Design();d.type=type;d.variant=variant;d.gap=gap;d.border=border;d.radius=radius;d.accent=accent;d.font=font;d.size=size;
  d.black=black;d.title=title;d.body=body;d.members=members;d.entries=entries;d.month=month;d.pics.addAll(pics);return d;
 }
 String[] people(){return type==2?new String[]{"Notes"}:members.trim().split("\\s*,\\s*");}
 private Paint brush(float sz,int color,boolean bold){
  Paint p=new Paint(Paint.ANTI_ALIAS_FLAG|Paint.FILTER_BITMAP_FLAG);p.setColor(color);
  p.setTypeface(Typeface.create(Book.FONTS[font],bold?Typeface.BOLD:Typeface.NORMAL));p.setTextSize(sz);return p;
 }
 private void label(Canvas c,String value,float x,float baseline,float sz,float width,int colour,boolean bold){
  Paint p=brush(sz,colour,bold);float len=p.measureText(value);if(len>width)p.setTextSize(sz*width/len);
  p.setTextAlign(Paint.Align.CENTER);c.drawText(value,x,baseline,p);
 }
 private void para(Canvas c,String value,int x,int y,int width,int height,int sz,int colour,boolean center,boolean bold){
  TextPaint p=new TextPaint(brush(sz,colour,bold));
  StaticLayout lines;
  do{
   p.setTextSize(sz--);
   lines=StaticLayout.Builder.obtain(value,0,value.length(),p,width).setIncludePad(false)
    .setAlignment(center?Layout.Alignment.ALIGN_CENTER:Layout.Alignment.ALIGN_NORMAL).build();
  }while(lines.getHeight()>height&&sz>14);
  if(lines.getHeight()>height)throw new IllegalArgumentException("Shorten the text to fit the layout");
  c.save();c.translate(x,y+(height-lines.getHeight())/2f);lines.draw(c);c.restore();
 }
 private void photo(ContentResolver resolver,Canvas canvas,int index,int l,int t,int r,int b,float zoom)throws Exception{
  if(index>=pics.size())throw new IllegalArgumentException("Choose a photo first");
  Bitmap image=ImageDecoder.decodeBitmap(ImageDecoder.createSource(resolver,pics.get(index)),(d,info,s)->{
   d.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);
   int w=info.getSize().getWidth(),h=info.getSize().getHeight();
   double factor=Math.min(1,Math.min(3200./Math.max(w,h),Math.max((r-l)*zoom/w,(b-t)*zoom/h)*1.2));
   d.setTargetSize(Math.max(1,(int)(w*factor)),Math.max(1,(int)(h*factor)));
  });
  float scale=Math.max((r-l)/(float)image.getWidth(),(b-t)/(float)image.getHeight());
  float w=image.getWidth()*scale,h=image.getHeight()*scale,x=(l+r-w)/2,y=(b+t-h)/2;
  Path path=new Path();path.addRoundRect(new RectF(l,t,r,b),radius,radius,Path.Direction.CW);
  canvas.save();canvas.clipPath(path);canvas.drawBitmap(image,null,new RectF(x,y,x+w,y+h),new Paint(Paint.FILTER_BITMAP_FLAG));canvas.restore();image.recycle();
 }
 Bitmap draw(ContentResolver resolver,boolean draft)throws Exception{
  int scale=draft?3:1;
  Bitmap output=Bitmap.createBitmap(1200/scale,1600/scale,Bitmap.Config.ARGB_8888);Canvas c=new Canvas(output);c.scale(1f/scale,1f/scale);
  int fg=black?Color.WHITE:Color.BLACK,bg=black?Color.BLACK:Color.WHITE;
  int color=black&&accent==0?Color.WHITE:accents[accent];c.drawColor(bg);
  int m=border;
  if(type==0){
   if(pics.size()<2)throw new IllegalArgumentException("Choose 2 to 12 photos");
   int[][] cells=PlanGrid.tiles(pics.size(),variant,m,gap);
   for(int i=0;i<cells.length;i++){
    int[] cell=cells[i];photo(resolver,c,i,cell[0],cell[1],cell[2],cell[3],1f/scale);
   }
  }else if(type==1){
   photo(resolver,c,0,m,m,1200-m,700,1f/scale);
   String caption=month.format(DateTimeFormatter.ofPattern("MMMM yyyy",Locale.getDefault()));
   label(c,caption,600,811,78,1100,color,true);
   int cell=(1200-2*m)/7;
   for(int i=0;i<7;i++)label(c,week[i],m+(i+.5f)*cell,900,34,cell-8,fg,true);
   for(int i=0;i<month.lengthOfMonth();i++){
    int slot=PlanGrid.offset(month)+i;
    label(c,""+(i+1),m+(slot%7+.5f)*cell,987+slot/7*98,50,cell-10,slot%7>=5?color:fg,false);
   }
  }else if(type==2||type==3){
   String[] names=people();if(names.length>5||members.trim().isEmpty()&&type==3)throw new IllegalArgumentException("Use 1 to 5 names");
   label(c,title.trim().isEmpty()?Design.names[type]:title,600,135,82,1090,color,true);
   int col=970/names.length;
   for(int j=0;j<names.length;j++)label(c,names[j],180+(j+.5f)*col,232,38,col-16,fg,true);
   Paint rule=brush(1,black?0xff888888:0xffbcbcbc,false);rule.setStrokeWidth(3);
   String[] rows=entries.split("\n",-1);
   for(int i=0;i<7;i++){
    int y=267+182*i;c.drawLine(45,y,1155,y,rule);
    label(c,week[i],103,y+103,37,112,color,true);
    String[] fields=i<rows.length?rows[i].split("\\|",-1):new String[0];
    if(fields.length>names.length)throw new IllegalArgumentException("Too many entries for "+week[i]);
    for(int j=0;j<names.length;j++){
     int x=180+j*col;c.drawLine(x,y,x,y+182,rule);
     if(j<fields.length)para(c,fields[j].trim(),x+12,y+8,col-24,166,36,fg,false,false);
    }
   }
   c.drawLine(45,1541,1155,1541,rule);
  }else{
   if(title.trim().isEmpty()&&body.trim().isEmpty())throw new IllegalArgumentException("Enter a title or message");
   boolean centered=variant!=1;
   if(variant==2){
    para(c,title,70,85,1060,440,size,color,true,true);
    c.drawRect(490,560,710,572,brush(1,color,false));
    para(c,body,86,630,1028,820,55,fg,true,false);
   }else{
    photo(resolver,c,0,m,m,1200-m,980,1f/scale);
    para(c,title,64,1012,1072,245,size,color,centered,true);
    para(c,body,64,1280,1072,248,43,fg,centered,false);
   }
  }
  return output;
 }
}
