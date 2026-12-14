package org.openreflection.handoff;
import android.content.Context;
import android.graphics.*;
import android.view.*;
final class Inspector extends View {
 final Bitmap bitmap;
 Bitmap other;
 float split=.5f;
 boolean dividing;
 void fit(){x=600;y=800;setZoom(Math.min(getWidth()/1200f,getHeight()/1600f));}
 float zoom=1,x=600,y=800,lastX,lastY,span;
 final Paint paint=new Paint();
 Inspector(Context ctx,Bitmap b){
  super(ctx);bitmap=b;setBackgroundColor(0xff0b0b0e);
  setContentDescription("Frame pixels. Drag to pan or pinch to zoom.");
 }
 void setZoom(float z){zoom=z;invalidate();}
 float clamp(float pos,float size,float screen){
  float margin=Math.min(size/2,screen/(2*zoom));
  return Math.max(margin,Math.min(size-margin,pos));
 }
 protected void onDraw(Canvas c){
  x=clamp(x,1200,getWidth());y=clamp(y,1600,getHeight());
  paint.setFilterBitmap(zoom<1);
  float l=Math.round(getWidth()/2f-x*zoom),t=Math.round(getHeight()/2f-y*zoom);
  RectF bounds=new RectF(l,t,l+1200*zoom,t+1600*zoom);
  c.drawBitmap(bitmap,null,bounds,paint);
  if(other!=null){
   float pivot=getWidth()*split,d=getResources().getDisplayMetrics().density;
   c.save();c.clipRect(pivot,0,getWidth(),getHeight());c.drawBitmap(other,null,bounds,paint);c.restore();
   Paint mark=new Paint(1);mark.setColor(Color.WHITE);mark.setStrokeWidth(2*d);
   c.drawLine(pivot,0,pivot,getHeight(),mark);mark.setColor(0xffceacff);c.drawCircle(pivot,getHeight()/2f,16*d,mark);
   mark.setColor(Color.BLACK);mark.setTextAlign(Paint.Align.CENTER);mark.setTextSize(18*d);c.drawText("↔",pivot,getHeight()/2f+6*d,mark);
  }
 }
 public boolean onTouchEvent(MotionEvent e){
  int action=e.getActionMasked();
  if(action==MotionEvent.ACTION_DOWN)dividing=other!=null&&Math.abs(e.getX()-split*getWidth())<28*getResources().getDisplayMetrics().density;
  if(e.getPointerCount()>1)dividing=false;
  if(dividing&&action==MotionEvent.ACTION_MOVE){split=Math.max(.05f,Math.min(.95f,e.getX()/getWidth()));invalidate();return true;}
  if(action==MotionEvent.ACTION_UP||action==MotionEvent.ACTION_CANCEL)return true;
  int n=e.getPointerCount(),skip=action==MotionEvent.ACTION_POINTER_UP?e.getActionIndex():-1;
  float u=0,v=0,d=0;int count=0;
  for(int i=0;i<n&&count<2;i++)if(i!=skip){
   if(count==0){u=e.getX(i);v=e.getY(i);}
   else{d=(float)Math.hypot(u-e.getX(i),v-e.getY(i));u=(u+e.getX(i))/2;v=(v+e.getY(i))/2;}
   count++;
  }
  if(action==MotionEvent.ACTION_MOVE){
   float next=span>0&&d>0?Math.max(.25f,Math.min(8,zoom*d/span)):zoom;
   x+=(lastX-getWidth()/2f)/zoom-(u-getWidth()/2f)/next;
   y+=(lastY-getHeight()/2f)/zoom-(v-getHeight()/2f)/next;
   zoom=next;invalidate();
  }
  lastX=u;lastY=v;span=d;return true;
 }
}
