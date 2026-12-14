package org.openreflection.handoff;
import android.graphics.*;
import android.graphics.drawable.Drawable;

// Original geometric symbols drawn in a shared 24-point coordinate system.
final class Glyph extends Drawable {
 final String name;
 final Paint pen=new Paint(Paint.ANTI_ALIAS_FLAG);
 Glyph(String key,int color,int size){
  name=key;setBounds(0,0,size,size);pen.setColor(color);pen.setStrokeWidth(1.75f);
  pen.setStrokeCap(Paint.Cap.ROUND);pen.setStrokeJoin(Paint.Join.ROUND);
 }
 public void setAlpha(int alpha){pen.setAlpha(alpha);invalidateSelf();}
 public void setColorFilter(ColorFilter f){pen.setColorFilter(f);invalidateSelf();}
 public int getOpacity(){return PixelFormat.TRANSLUCENT;}
 void path(Canvas c,float... coords){
  Path p=new Path();p.moveTo(coords[0],coords[1]);
  for(int i=2;i<coords.length;i+=2)p.lineTo(coords[i],coords[i+1]);
  c.drawPath(p,pen);
 }
 void box(Canvas c,float x,float y,float r,float b){c.drawRoundRect(x,y,r,b,3,3,pen);}
 public void draw(Canvas c){
  Rect r=getBounds();c.save();c.translate(r.left,r.top);c.scale(r.width()/24f,r.height()/24f);
  pen.setStyle(Paint.Style.STROKE);
  switch(name){
   case "crop":path(c,6,2,6,18,22,18);path(c,2,6,18,6,18,22);break;
   case "sliders":for(int i=0;i<3;i++){float y=5+7*i,x=i==1?8:16;path(c,3,y,x-2,y);path(c,x+2,y,21,y);c.drawCircle(x,y,2,pen);}break;
   case "pigments":c.drawCircle(12,8,5.7f,pen);c.drawCircle(8,15,5.7f,pen);c.drawCircle(16,15,5.7f,pen);break;
   case "dots":pen.setStyle(Paint.Style.FILL);for(int i=0;i<3;i++)for(int j=0;j<3;j++)c.drawCircle(5+i*7,5+j*7,1.1f+.43f*(i+j),pen);break;
   case "indicator":pen.setStyle(Paint.Style.FILL);c.drawCircle(12,12,7,pen);break;
   case "menu":for(int y=6;y<=18;y+=6)path(c,3,y,21,y);break;
   case "more":pen.setStyle(Paint.Style.FILL);for(int x=5;x<=19;x+=7)c.drawCircle(x,12,1.75f,pen);break;
   case "close":path(c,6,6,18,18);path(c,18,6,6,18);break;
   case "arrow":path(c,9,6,15,12,9,18);break;
   case "back":case "redo":case "undo":
    if(name.equals("redo"))c.scale(-1,1,12,12);
    path(c,9,4,3,10,9,16);Path u=new Path();u.moveTo(3,10);u.lineTo(13,10);u.quadTo(21,10,21,19);c.drawPath(u,pen);break;
   case "photo":box(c,2,3,22,21);c.drawCircle(8,8,1.7f,pen);path(c,3,17,8,12,12,16,17,10,22,15);break;
   case "grid":for(int x=3;x<=14;x+=11)for(int y=3;y<=14;y+=11)c.drawRoundRect(x,y,x+7,y+7,1.5f,1.5f,pen);break;
   case "book":path(c,12,6,8,4,2,4,2,19,8,19,12,21,16,19,22,19,22,4,16,4,12,6,12,21);break;
   case "compare":box(c,2,4,22,20);path(c,12,2,12,22);pen.setStyle(Paint.Style.FILL);c.drawRect(5,7,10,17,pen);break;
   case "auto":path(c,3,18,14,7,17,10,6,21,3,18);path(c,11,10,14,13);path(c,6,3,6,9);path(c,3,6,9,6);path(c,19,2,19,6);path(c,17,4,21,4);path(c,19,15,19,21);path(c,16,18,22,18);break;
   case "layers":path(c,2,8,12,3,22,8,12,13,2,8);path(c,2,12,12,17,22,12);path(c,2,16,12,21,22,16);break;
   case "history":c.drawCircle(12,12,9.3f,pen);path(c,12,6,12,12,16,14);break;
   case "camera":path(c,2,7,7,7,9,4,15,4,17,7,22,7,22,20,2,20,2,7);c.drawCircle(12,13,4,pen);break;
   case "share":path(c,4,10,4,21,20,21,20,10);path(c,12,15,12,2);path(c,7,7,12,2,17,7);break;
   case "heart":Path h=new Path();h.moveTo(12,21);h.cubicTo(-9,7,7,-2,12,7);h.cubicTo(17,-2,33,7,12,21);c.drawPath(h,pen);break;
   case "zoom":c.drawCircle(10,10,7,pen);path(c,15,15,22,22);path(c,7,10,13,10);path(c,10,7,10,13);break;
   case "check":path(c,4,12,10,18,21,6);break;
   case "send":c.drawCircle(12,12,10,pen);path(c,12,18,12,6);path(c,7,11,12,6,17,11);break;
   case "reset":c.drawArc(new RectF(3,3,21,21),-130,295,false,pen);path(c,5,2,5,7,10,7);break;
   case "code":path(c,7,6,2,12,7,18);path(c,17,6,22,12,17,18);path(c,14,4,10,20);break;
   case "eye":Path e=new Path();e.moveTo(1,12);e.quadTo(12,-4,23,12);e.quadTo(12,28,1,12);c.drawPath(e,pen);c.drawCircle(12,12,3.5f,pen);break;
   default:for(int y=5;y<=19;y+=7){int x=y==12?16:8;path(c,3,y,x-2,y);path(c,x+2,y,21,y);c.drawCircle(x,y,2,pen);}
  }
  c.restore();
 }
}
