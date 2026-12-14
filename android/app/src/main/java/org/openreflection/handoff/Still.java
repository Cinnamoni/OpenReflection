package org.openreflection.handoff;
import android.graphics.*;
import android.graphics.drawable.Drawable;
import java.util.Random;

// Empty-state artwork only. It never enters the photo pipeline.
final class Still extends Drawable {
 final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);
 public void setAlpha(int alpha){}
 public void setColorFilter(ColorFilter f){}
 public int getOpacity(){return PixelFormat.TRANSLUCENT;}
 public int getIntrinsicWidth(){return 420;}
 public int getIntrinsicHeight(){return 480;}
 void tint(int rgb){p.setShader(null);p.setColor(rgb);}
 void wash(Canvas c,int top,int bottom,int a,int b){
  p.setShader(new LinearGradient(0,top,0,bottom,a,b,Shader.TileMode.CLAMP));
  c.drawRect(0,top,420,bottom,p);p.setShader(null);
 }
 public void draw(Canvas c){
  Rect bounds=getBounds();float s=Math.min(bounds.width()/420f,bounds.height()/480f);
  c.save();c.translate(bounds.exactCenterX(),bounds.exactCenterY());c.scale(s,s);c.translate(-210,-240);
  p.setShader(new RadialGradient(210,230,208,0x32b795ea,0x00b795ea,Shader.TileMode.CLAMP));
  c.drawRect(0,0,420,480,p);
  for(int i=18;i>0;i--){tint(0x08000000);c.drawRoundRect(76-i,63-i/2,344+i,427+i,8,8,p);}
  tint(0xff685e79);c.drawRoundRect(73,50,347,420,6,6,p);
  tint(0xff292530);c.drawRoundRect(75,52,345,418,5,5,p);
  tint(0xffeee8f7);c.drawRect(82,59,338,411,p);
  c.save();c.clipRect(103,81,317,389);
  wash(c,81,273,0xff8274ad,0xffceacff);
  tint(0xfff4eaff);c.drawCircle(242,181,29,p);
  Random rng=new Random(404);
  int[] tones={0xffaa8cc9,0xff84749e,0xff59586b,0xff353e51};
  for(int k=0;k<4;k++){
   Path path=new Path();path.moveTo(100,284);
   float drift=0;
   for(int x=100;x<=320;x++){
    drift=drift*.91f+(rng.nextFloat()-.5f)*2;
    double t=(x-100)/220.;
    float y=(float)(208+k*16+18*Math.sin(t*5+k*2)+6*Math.cos(t*14+k)+drift);
    path.lineTo(x,y);
   }
   path.lineTo(320,284);path.close();tint(tones[k]);c.drawPath(path,p);
  }
  wash(c,274,390,0xffceacff,0xff515775);
  for(int i=0;i<500;i++){
   float y=275+rng.nextFloat()*114,x=100+rng.nextFloat()*220;
   tint(Math.abs(x-242)<(y-260)/4?0x9befdeff:0x33494a62);
   c.drawRect(x,y,x+rng.nextFloat()*16,y+1,p);
  }
  tint(0xff192535);
  for(int x=100;x<320;x+=2){
   float shore=(float)(385-55*Math.pow(Math.abs(x-230)/130.,2));
   c.drawRect(x,shore,x+3,390,p);
   if(x>176&&x<280)continue;
   float height=(float)(rng.nextFloat()*(shore<358?53:16)+5);
   for(int z=0;z<5;z++){
    float a=height*(z+1)*.02f,b=shore-height+height*z*.165f;
    Path tree=new Path();tree.moveTo(x,b);tree.lineTo(x-a,b+height*.38f);tree.lineTo(x+a,b+height*.38f);tree.close();c.drawPath(tree,p);
   }
  }
  c.restore();c.restore();
 }
}
