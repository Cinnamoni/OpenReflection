package org.openreflection.handoff;
import android.app.Activity;
import android.view.*;
import android.bluetooth.*;
import android.bluetooth.le.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.graphics.*;
import android.nfc.*;
import android.nfc.tech.Ndef;
import android.os.*;
import android.widget.*;
import java.util.*;
import static android.Manifest.permission.*;

public class Main extends Activity {
 private final Handler ui=new Handler(Looper.getMainLooper());
 private NfcAdapter nfc;
 private TapGate readerGate;
 private final Runnable releaseReader=()->{
  TapGate old=readerGate;
  if(old==null)return;
  old.close();readerGate=null;
  try{nfc.disableReaderMode(this);}catch(RuntimeException ignored){}
 };
 private BluetoothAdapter bt;
 private BluetoothLeScanner scanner;
 private ScanCallback scan;
 private BluetoothGatt link;
 private TextView log;
 private Button start,copy;
 private int run;
 private boolean active;
 private int dp(int n){return Math.round(n*getResources().getDisplayMetrics().density);}
 private TextView line(LinearLayout box,String s,int size){
  TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setTextColor(INK);
  t.setIncludeFontPadding(false);t.setLineSpacing(dp(2),1);
  if(size>=18){t.setTypeface(Typeface.DEFAULT_BOLD);t.setLetterSpacing(-.022f);}
  if(size<16)t.setTextColor(MUTED);
  t.setPadding(0,dp(8),0,dp(8));box.addView(t);return t;
 }
 public void onCreate(Bundle state){
  super.onCreate(state);
  getWindow().setStatusBarColor(BG);
  getWindow().setNavigationBarColor(BG);nfc=NfcAdapter.getDefaultAdapter(this);
  bt=getSystemService(BluetoothManager.class).getAdapter();
  LinearLayout root=new LinearLayout(this);root.setOrientation(LinearLayout.VERTICAL);
  root.setBackgroundColor(BG);root.setPadding(dp(10),dp(4),dp(10),dp(8));
  this.state.tablesOff=prefs().getBoolean("officialOff",false);
  readPaper();editor(root);editorStatus=progress;sendScreen();showSend();if(state==null)screen.post(()->route(getIntent()));
 }
 private static final int BG=0xff0b0b0e,SURFACE=0xff1c1c21,INK=0xfff7f7fa,ACC=0xffceacff,MUTED=0xffc4c4cd;
 private final Handler edit=new Handler(Looper.getMainLooper());
 private final java.util.concurrent.ExecutorService work=java.util.concurrent.Executors.newSingleThreadExecutor();
 private volatile int revision;
 private Bitmap source,proof,before,detail;
 private LinearLayout dock,options,root,tabs;
 private Button pick,undo,redo;
 private TextView progress;
 private Stage stage;
 private int lastTab=-1;
 private int tab,ink=0xff000000;
 private boolean loading,dirty,original,pixelView;
 private byte[] image,message;
 private int part=-1,fragment;
 private final Runnable stalled=()->finishTest("Upload timed out at part "+(part+1)+", fragment "+fragment+".");
 private final String[] names=EditorTabs.NAMES;
 private final ArrayDeque<State> back=new ArrayDeque<>(),forward=new ArrayDeque<>();
 private State state=new State();
 private volatile Panel panel;
 private static final int PANEL=6;
 private volatile Panel[] profiles=new Panel[Main.labels.length];
 static final String[] labels=SpectraLooks.labels();
 private void loadProfile(){
  Panel[] next=OpenInk.tables(calibrated?paper:null);
  profiles=next;
  panel=next[0];
 }
 private State defaults(){
  State s=new State();
  s.tablesOff=state.tablesOff;
  Look.frameDefault(s,panel!=null);
  return s;
 }
 static String modeName(int mode){return mode==Tetrahedral.MODE?"Tetrahedral":Geometry.valid(mode)?Geometry.names[mode-35]:PrintDither.valid(mode)?PrintDither.names[mode-25]:ExtraDither.valid(mode)?ExtraDither.names[mode-20]:mode==Pure.MODE?"Pure 6":mode==17?"Dot Tone":mode==18?"Bayer 16 × 16":mode==Look.BASE?"Standard":mode>=11?Paper.names[mode-11]:mode==Colour.LAB?"OKLab":mode>=PANEL?labels[mode-PANEL]:Render.modes[mode];}
 private static class Mark{
  String text;int color;float x,y,size=1;
  Mark copy(){Mark m=new Mark();m.text=text;m.color=color;m.x=x;m.y=y;m.size=size;return m;}
  void draw(Canvas c){
   Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);p.setColor(color);
   c.save();c.translate(x,y);c.scale(size,size);p.setTypeface(Typeface.DEFAULT_BOLD);p.setTextAlign(Paint.Align.CENTER);p.setTextSize(92);
   float base=-(p.ascent()+p.descent())/2;
   p.setStrokeJoin(Paint.Join.ROUND);p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(10);p.setColor(color==Color.BLACK?Color.WHITE:Color.BLACK);c.drawText(text,0,base,p);p.setColor(color);p.setStyle(Paint.Style.FILL);
   c.drawText(text,0,base,p);c.restore();
  }
 }
 static class State extends Look{
  float x=600,y=800,scale=1;
  int rot,mat,backdrop;boolean flip,grid=true,snap=true;Bitmap wall;
  ArrayList<Mark> marks=new ArrayList<>();
  State copy(){
   State t=new State();t.mixer=mixer==null?null:mixer.clone();t.patternSize=patternSize;t.texture=texture;t.textureAmount=textureAmount;t.tablesOff=tablesOff;t.ev=ev;t.curve=curve;t.range=range;t.protect=protect;t.calibration=calibration;t.bands=bands.clone();t.mat=mat;t.backdrop=backdrop;t.wall=wall;t.grid=grid;t.snap=snap;t.lightCurve=lightCurve;t.wr=wr;t.wg=wg;t.wb=wb;t.profile=profile;t.auto=auto;t.portraitEdge=portraitEdge;t.landscapeEdge=landscapeEdge;t.cartoonEdge=cartoonEdge;t.sharp=sharp;t.clarity=clarity;t.edge=edge;t.lanczos=lanczos;t.x=x;t.y=y;t.scale=scale;t.rot=rot;t.filter=filter;t.mode=mode;t.sat=sat;t.contrast=contrast;t.bright=bright;t.strength=strength;t.block=block;t.flip=flip;t.pc=pc;
   for(Mark m:marks)t.marks.add(m.copy());return t;
  }
  float width(Bitmap b){return rot%180==0?b.getWidth():b.getHeight();}
  float height(Bitmap b){return rot%180==0?b.getHeight():b.getWidth();}
  float fit(Bitmap b,boolean fill){float a=(1200-2*mat)/width(b),d=(1600-2*mat)/height(b);return fill?Math.max(a,d):Math.min(a,d);}
  void align(Bitmap b,boolean fill){scale=fit(b,fill);x=600;y=800;}
  void paint(Canvas c,Bitmap b){
   c.drawColor(Color.WHITE);c.save();c.clipRect(mat,mat,1200-mat,1600-mat);if(wall!=null)c.drawBitmap(wall,null,new RectF(0,0,1200,1600),new Paint(Paint.FILTER_BITMAP_FLAG));c.translate(x,y);c.scale(flip?-scale:scale,scale);c.rotate(rot);c.drawBitmap(b,null,new RectF(-b.getWidth()/2f,-b.getHeight()/2f,b.getWidth()/2f,b.getHeight()/2f),new Paint(Paint.FILTER_BITMAP_FLAG));c.restore();
  }
 }
 private void remember(){if(back.size()>=32)back.removeFirst();back.addLast(state.copy());forward.clear();history();}
 private void history(){undo.setEnabled(!back.isEmpty()&&!active&&!loading);redo.setEnabled(!forward.isEmpty()&&!active&&!loading);undo.setAlpha(undo.isEnabled()?1:.38f);redo.setAlpha(redo.isEnabled()?1:.38f);}
 private void restore(boolean reverse){
  ArrayDeque<State> from=reverse?back:forward,to=reverse?forward:back;
  if(from.isEmpty())return;to.addLast(state.copy());state=from.removeLast();history();controls();refresh();
 }
 private class Stage extends View{
  long tapTime;float tapX,tapY;
  float unit,left,top,lastX,lastY,dist;boolean moving;Mark selected;
  Stage(){super(Main.this);setContentDescription("Photo preview. Tap to hide controls. Drag and pinch in Frame.");}
  protected void onDraw(Canvas c){
   float w=getWidth(),h=getHeight();unit=Math.min((w-dp(16))/1200f,(h-dp(12))/1600f);
   if(unit<=0)return;left=(w-1200*unit)/2;top=(h-1600*unit)/2;
   if(source==null){
    Paint p=new Paint(1);p.setColor(SURFACE);c.drawRoundRect(left,top,w-left,h-top,dp(20),dp(20),p);
    p.setColor(ACC);p.setTextSize(dp(40));p.setTextAlign(Paint.Align.CENTER);c.drawText("＋",w/2,h/2-dp(4),p);
    p.setColor(INK);p.setTextSize(dp(15));c.drawText(loading?"Opening…":"Choose a photo",w/2,h/2+dp(27),p);return;
   }
   c.save();c.translate(left,top);c.scale(unit,unit);c.clipRect(0,0,1200,1600);
   if(!moving&&dirty&&instant!=null){c.drawBitmap(instant,null,new RectF(0,0,1200,1600),new Paint(Paint.FILTER_BITMAP_FLAG));}
   else if(moving||dirty||proof==null){
    state.paint(c,source);for(Mark m:state.marks)m.draw(c);
    if(moving&&tab==0&&state.snap){
     Paint guide=new Paint();guide.setColor(ACC);guide.setStrokeWidth(1.5f/unit);
     if(Math.abs(state.x-600)<14)c.drawLine(600,0,600,1600,guide);
     if(Math.abs(state.y-800)<14)c.drawLine(0,800,1200,800,guide);
    }
    if(moving&&tab==0&&state.grid){Paint g=new Paint();g.setStrokeWidth(1/unit);g.setColor(0x80ffffff);for(int j=1;j<3;j++){c.drawLine(j*400,0,j*400,1600,g);c.drawLine(0,j*1600/3f,1200,j*1600/3f,g);}}
   }else{
    RectF whole=new RectF(0,0,1200,1600);
    Paint paint=new Paint(Paint.FILTER_BITMAP_FLAG);
    c.drawBitmap(proof,null,whole,paint);
    if(original){
     float split=divider*1200;
     c.save();c.clipRect(0,0,split,1600);c.drawBitmap(before,null,whole,paint);c.restore();
     paint.setColor(Color.WHITE);paint.setStrokeWidth(dp(2)/unit);c.drawLine(split,0,split,1600,paint);
     paint.setColor(BG);c.drawCircle(split,800,dp(17)/unit,paint);
     paint.setColor(ACC);paint.setTextAlign(Paint.Align.CENTER);paint.setTextSize(dp(19)/unit);c.drawText("↔",split,800+dp(6)/unit,paint);
    }
   }
   c.restore();
  }
  MotionEvent pending;
  boolean navigating;
  final Runnable hide=()->{if(saved!=null&&isAttachedToWindow()&&!original)previewOnly(true);};
  void cancelTap(){removeCallbacks(hide);tapTime=0;}
  void drop(){if(pending!=null){pending.recycle();pending=null;}}
  protected void onDetachedFromWindow(){cancelTap();drop();moving=false;super.onDetachedFromWindow();}
  public boolean performClick(){super.performClick();previewOnly(!immersive);return true;}
  public boolean onTouchEvent(MotionEvent e){
   int a=e.getActionMasked();
   if(immersive){
    if(a==MotionEvent.ACTION_UP)performClick();
    return true;
   }
   if(active||loading||source==null||unit<=0)return false;
   if(original)return drag(e);
   if(a==MotionEvent.ACTION_DOWN){
    drop();removeCallbacks(hide);
    pending=MotionEvent.obtain(e);navigating=tab!=0&&tab!=EditorTabs.TEXT;
    return true;
   }
   if(a==MotionEvent.ACTION_CANCEL){drop();cancelTap();return moving&&drag(e);}
   if(pending!=null){
    float dx=e.getX()-pending.getX(),dy=e.getY()-pending.getY();
    boolean small=Math.hypot(dx,dy)<=ViewConfiguration.get(Main.this).getScaledTouchSlop();
    if(a==MotionEvent.ACTION_UP){
     drop();
     if(small){
      if(tab==0){
       if(tapTime>0&&e.getEventTime()-tapTime<=ViewConfiguration.getDoubleTapTimeout()&&Math.hypot(e.getX()-tapX,e.getY()-tapY)<dp(40)){
        cancelTap();change(()->state.align(source,Math.abs(state.scale-state.fit(source,false))<.0001));
       }else{tapTime=e.getEventTime();tapX=e.getX();tapY=e.getY();postDelayed(hide,ViewConfiguration.getDoubleTapTimeout());}
      }else performClick();
     }else if(navigating&&Math.abs(dx)>dp(36)&&Math.abs(dx)>Math.abs(dy))nextGroup(dx<0?1:-1);
     return true;
    }
    if(navigating){if(e.getPointerCount()>1)drop();return true;}
    if(small&&e.getPointerCount()==1)return true;
    cancelTap();drag(pending);drop();
   }
   return moving?drag(e):true;
  }
  private boolean drag(MotionEvent e){
   if(active||loading||unit<=0)return false;
   int action=e.getActionMasked();
   if(source==null){if(action==MotionEvent.ACTION_UP)pick.performClick();return true;}
   int count=e.getPointerCount();if(count>2)return true;
   float x=(e.getX()-left)/unit,y=(e.getY()-top)/unit,d=0;
   if(count==2){float a=(e.getX(1)-left)/unit,b=(e.getY(1)-top)/unit;d=(float)Math.hypot(x-a,y-b);x=(x+a)/2;y=(y+b)/2;}
   if(original){divider=Math.max(0,Math.min(1,x/1200));invalidate();return true;}
   if(action==MotionEvent.ACTION_DOWN){
    if(x<0||x>1200||y<0||y>1600)return false;

    tapX=x;tapY=y;
    remember();invalidateRender();progress.setText("Release to render");moving=true;selected=null;
    if(tab==EditorTabs.TEXT){
     for(int j=state.marks.size()-1;j>=0;j--){Mark m=state.marks.get(j);
      if(m.text!=null&&Math.abs(y-m.y)<130*m.size&&Math.abs(x-m.x)<Math.max(130,m.text.length()*34)*m.size){selected=m;break;}
     }
    }
   }
   if(!moving)return true;

   if(action==MotionEvent.ACTION_POINTER_UP){int i=1-e.getActionIndex();lastX=(e.getX(i)-left)/unit;lastY=(e.getY(i)-top)/unit;dist=0;return true;}
   if(action==MotionEvent.ACTION_MOVE){
    float ratio=dist>5&&d>5?d/dist:1;
    if(selected!=null){
     selected.x=Pixel.clamp(selected.x+x-lastX,0,1200);selected.y=Pixel.clamp(selected.y+y-lastY,0,1600);selected.size=Pixel.clamp(selected.size*ratio,.2f,4);
    }else{
     float old=state.scale,fit=state.fit(source,false);
     state.scale=Pixel.clamp(old*ratio,fit,Math.max(fit*8,state.fit(source,true)));
     state.x=state.mat+Pixel.center(x+(state.x-lastX)*state.scale/old-state.mat,state.width(source)*state.scale,1200-2*state.mat);
     state.y=state.mat+Pixel.center(y+(state.y-lastY)*state.scale/old-state.mat,state.height(source)*state.scale,1600-2*state.mat);
    }
   }
   lastX=x;lastY=y;dist=d;invalidate();
   if(action==MotionEvent.ACTION_UP||action==MotionEvent.ACTION_CANCEL){

    if(state.snap&&tab==0){
     state.x=FrameTools.snap(state.x,state.width(source)*state.scale,1200,state.mat);
     state.y=FrameTools.snap(state.y,state.height(source)*state.scale,1600,state.mat);
    }
    moving=false;selected=null;if(tab==1||tab==2||tab==4||tab==EditorTabs.TEXTURE)controls();refresh();
   }
   return true;
  }
 }
 private android.graphics.drawable.GradientDrawable shape(int color,int radius){
  android.graphics.drawable.GradientDrawable d=new android.graphics.drawable.GradientDrawable();d.setColor(color);d.setCornerRadius(dp(radius));return d;
 }
 private LinearLayout row(LinearLayout box){
  LinearLayout r=new LinearLayout(this);r.setGravity(Gravity.CENTER_VERTICAL);box.addView(r,-1,-2);return r;
 }
 private LinearLayout strip(LinearLayout box){
  HorizontalScrollView scroll=new HorizontalScrollView(this);scroll.setHorizontalScrollBarEnabled(false);box.addView(scroll,-1,dp(48));
  LinearLayout r=new LinearLayout(this);scroll.addView(r,-2,-1);return r;
 }
 private Button chip(LinearLayout r,String s,boolean on,Runnable fn){
  Button b=new Button(this);b.setText(s);b.setAllCaps(false);b.setTextSize(15);b.setStateListAnimator(null);b.setElevation(0);b.setMinWidth(0);b.setMinimumWidth(dp(42));b.setPadding(dp(14),0,dp(14),0);
  b.setTypeface(Typeface.create("sans-serif-medium",0));b.setLetterSpacing(0f);b.setMinHeight(0);b.setMinimumHeight(0);b.setIncludeFontPadding(false);
  b.setMaxLines(2);
  b.setBackground(controlFace(on?ACC:0xff303037,on?ACC:0xff565660,22));
  b.setTextColor(on?BG:INK);b.setOnClickListener(v->fn.run());
  LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-2,dp(44));lp.setMargins(dp(2),dp(2),dp(3),dp(2));r.addView(b,lp);b.setSelected(on);return b;
 }
 private void change(Runnable fn){remember();fn.run();controls();refresh();}
 private int adjustChoice,detailChoice,paperChoice;
 private volatile boolean advanced;
 private void paperControls(){
  LinearLayout bar=strip(options);
  String[] labels={"Exposure · 0.1 EV","S-curve","Lab range","Text protection"};
  for(int i=0;i<labels.length;i++){
   int index=i;
   Button button=chip(bar,labels[i],paperChoice==i,()->{paperChoice=index;controls();});
   if(i==paperChoice)focusOption(bar,button);
  }
  chip(bar,"Reset",false,()->change(()->state.basic()));
  if(paperChoice==0)slider(labels[0],state.ev,-20,20,v->state.ev=v);
  else if(paperChoice==1)slider(labels[1],state.curve,0,100,v->state.curve=v);
  else if(paperChoice==2)slider(labels[2],state.range,0,100,v->state.range=v);
  else {
   LinearLayout r=strip(options);
   chip(r,"Off",!state.protect,()->change(()->state.protect=false));
   chip(r,"On",state.protect,()->change(()->state.protect=true));
   line(r,state.sierra()?"Protect high-contrast edges":"Requires Sierra-3 in Dither",12);
  }
 }
 private LinearLayout subtools;
 private boolean immersive;
 private int[] recentTool=StudioNav.initial();
 private void glass(View view,int radius){
  android.graphics.drawable.GradientDrawable g=new android.graphics.drawable.GradientDrawable(
   android.graphics.drawable.GradientDrawable.Orientation.TL_BR,new int[]{0xe63b3647,0xe523222b,0xee1c1b23});
  g.setStroke(Math.max(1,dp(1)),0x38eee6ff);g.setCornerRadius(dp(radius));
  view.setBackground(g);view.setElevation(dp(5));view.setClipToOutline(true);
 }
 private void previewOnly(boolean hidden){
  stage.cancelTap();immersive=hidden;
  if(hidden&&root.isLaidOut()){
   android.transition.Fade fade=new android.transition.Fade(android.transition.Fade.OUT);
   fade.setDuration(140);fade.excludeTarget(stage,true);
   android.transition.TransitionManager.beginDelayedTransition(root,fade);
  }
  for(int i=0;i<root.getChildCount();i++){
   View v=root.getChildAt(i);if(v==stage)continue;
   v.animate().cancel();
   v.setVisibility(hidden?View.GONE:View.VISIBLE);
   if(!hidden){v.setAlpha(0);v.animate().alpha(1).setDuration(155).start();}
  }
  stage.setContentDescription(hidden?"Photo preview. Tap to show controls.":"Photo preview. Tap to hide controls. Drag and pinch in Frame.");
 }
 private void selectTab(int n){
  if(n==EditorTabs.ADVANCED&&!advanced)return;
  stage.cancelTap();
  if(tab!=n)tabs.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK);
  if(n!=EditorTabs.ADVANCED)recentTool[StudioNav.group(n)]=n;
  tab=n;original=pixelView=false;stage.invalidate();controls();
 }
 private void nextGroup(int direction){
  int g=StudioNav.group(tab)+direction;
  if(g>=0&&g<recentTool.length)selectTab(recentTool[g]);
 }
 private class Indicators extends LinearLayout {
  float x,y;
  Indicators(){super(Main.this);setGravity(Gravity.CENTER);setPadding(dp(4),dp(3),dp(4),dp(5));}
  public boolean dispatchTouchEvent(MotionEvent e){
   if(e.getActionMasked()==MotionEvent.ACTION_DOWN){x=e.getX();y=e.getY();}
   if(e.getActionMasked()==MotionEvent.ACTION_UP&&Math.abs(e.getX()-x)>dp(36)&&Math.abs(e.getY()-y)<dp(32)){
    MotionEvent cancel=MotionEvent.obtain(e);cancel.setAction(MotionEvent.ACTION_CANCEL);super.dispatchTouchEvent(cancel);cancel.recycle();
    nextGroup(e.getX()<x?1:-1);return true;
   }
   return super.dispatchTouchEvent(e);
  }
  protected void dispatchDraw(Canvas c){
   super.dispatchDraw(c);
   Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);p.setColor(ACC);
   for(int i=0;i<getChildCount();i++){
    boolean edited=false;
    for(int n:StudioNav.tools[i])edited|=StudioNav.changed(state,n);
    if(i==0)edited|=state.rot!=0||state.flip||state.mat!=0||state.backdrop!=0||source!=null&&(Math.abs(state.scale-state.fit(source,false))>.0001||state.x!=600||state.y!=800);
    if(i==StudioNav.group(EditorTabs.TEXT))edited|=!state.marks.isEmpty();
    if(i==1)edited|=StudioNav.changed(state,9);
    View b=getChildAt(i);
    if(edited)c.drawCircle((b.getLeft()+b.getRight())/2f,getHeight()-dp(4),dp(2),p);
   }
  }
 }
 private android.graphics.drawable.Drawable controlFace(int fill,int border,int radius){
  android.graphics.drawable.GradientDrawable face=shape(fill,radius);
  face.setStroke(Math.max(1,dp(1)),border);
  return new android.graphics.drawable.RippleDrawable(android.content.res.ColorStateList.valueOf(0x38ffffff),face,null);
 }
 private void modeRail(){
  tabs=new Indicators();
  tabs.setBaselineAligned(false);
  android.graphics.drawable.GradientDrawable track=shape(0xff101014,22);
  track.setStroke(Math.max(1,dp(1)),0xff49454f);tabs.setBackground(track);tabs.setElevation(dp(4));
  LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,scaled(65));lp.topMargin=dp(10);dock.addView(tabs,lp);
  for(int i=0;i<StudioNav.tools.length;i++){
   int g=i;
   Button b=chip(tabs,StudioNav.labels[g],false,()->selectTab(recentTool[g]));
   b.setPadding(0,dp(4),0,dp(3));b.setCompoundDrawablePadding(dp(3));fitLabel(b,1,13);
   boolean calibration=g==StudioNav.group(5);
   if(calibration)b.setContentDescription("Color Calibration");
   b.setLayoutParams(new LinearLayout.LayoutParams(0,-1,calibration?1.45f:1f));
   b.addOnLayoutChangeListener((view,l,t,r,bottom,ol,ot,or,ob)->{
    if(r<=l)return;
    Paint measure=new Paint(b.getPaint());
    measure.setTextSize(b.getAutoSizeMinTextSize());
    String title=StudioNav.labels[g];
    if(calibration&&measure.measureText(title)>r-l-dp(2))title="Color";
    if(!title.contentEquals(b.getText()))b.setText(title);
   });
  }
 }
 private void navState(){
  int selected=StudioNav.group(tab);
  for(int i=0;i<StudioNav.tools.length;i++){
   Button b=(Button)tabs.getChildAt(i);boolean on=i==selected;
   b.setSelected(on);b.setBackground(surface(on?ACC:Color.TRANSPARENT,18));b.setTextColor(on?BG:INK);
   b.setCompoundDrawables(null,icon(StudioNav.icons[i],on?BG:INK,22),null,null);
  }
  subtools.removeAllViews();
  int[] tools=StudioNav.tools[selected];
  if(tab==EditorTabs.ADVANCED)tools=new int[]{3,7,9};
  for(int n:tools){
   String title=n==5?"Calibration":names[n];
   Button b=chip(subtools,title,tab==n,()->{if(tab==n)expandOptions();else selectTab(n);});
   b.setContentDescription(tab==n?"Browse "+names[n]:names[n]);
   b.setBackground(controlFace(tab==n?ACC:0xff32323a,tab==n?ACC:0xff60606b,13));
   b.setTextColor(tab==n?BG:INK);
   b.setTypeface(Typeface.create("sans-serif-medium",0));
   b.setPadding(dp(2),0,dp(2),0);fitLabel(b,1,14);
   LinearLayout.LayoutParams slot=new LinearLayout.LayoutParams(0,dp(44),1);
   slot.setMargins(dp(2),0,dp(2),0);b.setLayoutParams(slot);
  }
  tabs.invalidate();
 }
 private void focusOption(LinearLayout r,View v){
  r.post(()->{
   if(r.getParent() instanceof HorizontalScrollView){
    HorizontalScrollView sc=(HorizontalScrollView)r.getParent();
    sc.scrollTo(Math.max(0,v.getLeft()+(v.getWidth()-sc.getWidth())/2),0);
   }
  });
 }
 private void choice(LinearLayout r,String name,int n){
  boolean selected=(tab==3?adjustChoice:detailChoice)==n;
  Button b=chip(r,name,selected,()->{if(tab==3)adjustChoice=n;else detailChoice=n;controls();});
  boolean modified=tab==3?(n==0?state.sat!=100:n==1?state.contrast!=100:n==2?state.bright!=0:state.bands[n-3]!=0):
    (n==0?state.sharp!=0:n==1?state.clarity!=0:n==2?state.edges()!=StudioNav.neutral(state,7,2,false):!state.lanczos);
  if(modified)b.setCompoundDrawables(null,null,null,new Glyph("indicator",selected?BG:ACC,dp(8)));
  b.setSelected(selected);b.setPadding(dp(11),0,dp(11),0);
  if(selected)focusOption(r,b);
 }
 private class ScaleBar extends SeekBar{
  int neutral;
  final Paint ticks=new Paint(Paint.ANTI_ALIAS_FLAG);
  ScaleBar(){super(Main.this);setPadding(dp(12),0,dp(12),0);setSplitTrack(false);}
  protected synchronized void onDraw(Canvas c){
   int mid=getHeight()/2;
   ticks.setStrokeWidth(Math.max(1,dp(1)));
   for(int i=0;i<=40;i++){
    float x=getPaddingLeft()+(getWidth()-getPaddingLeft()-getPaddingRight())*i/40f;
    int h=dp(i%5==0?10:5);
    ticks.setColor(i%5==0?0xffaaaab0:0xff505054);c.drawLine(x,mid-h,x,mid+h,ticks);
   }
   super.onDraw(c);
   if(getProgress()!=neutral){
    ticks.setColor(ACC);
    float x=getPaddingLeft()+(getWidth()-getPaddingLeft()-getPaddingRight())*(float)getProgress()/Math.max(1,getMax());
    c.drawCircle(x,getHeight()-dp(5),dp(3),ticks);
   }
  }
 }
 private void slider(String title,int val,int min,int max,java.util.function.IntConsumer fn){
  LinearLayout r=row(options);r.setPadding(dp(6),0,dp(6),0);
  boolean size=tab==4&&state.geometric()&&sizeRuler;
  int neutral=tab==3&&adjustChoice<2?100:StudioNav.neutral(state,tab,detailChoice,size);
  if(tab==4&&state.geometric()){
   Button toggle=chip(r,size?"Size ↕":"Strength ↕",false,()->{sizeRuler=!sizeRuler;controls();});
   toggle.setPadding(0,0,0,0);toggle.setLayoutParams(new LinearLayout.LayoutParams(dp(78),dp(44)));fitLabel(toggle,1,13);
   toggle.setContentDescription(size?"Size in pixels. Switch to strength":"Strength. Switch to pattern size");
  }else if((tab==4||tab==EditorTabs.TEXTURE)&&getResources().getConfiguration().screenWidthDp>=360)
   line(r,tab==EditorTabs.TEXTURE?"Texture":title,14).setTextColor(MUTED);
  TextView t=line(r,String.valueOf(val),17);t.setWidth(dp(50));t.setGravity(Gravity.CENTER);t.setTextColor(ACC);
  t.setTypeface(Typeface.create("sans-serif-medium",0));
  Runnable reset=()->{change(()->fn.accept(neutral));toast(title+" · "+neutral);};
  t.setContentDescription(title+", "+val+". Double tap to reset");
  t.setBackground(controlFace(0xff27222f,0xff766389,12));t.setLayoutParams(new LinearLayout.LayoutParams(dp(46),dp(44)));fitLabel(t,1,17);t.setClickable(true);
  t.setOnClickListener(new View.OnClickListener(){
   long last=-1000;
   public void onClick(View view){
    long now=SystemClock.uptimeMillis();
    if(now-last<ViewConfiguration.getDoubleTapTimeout()){last=-1000;reset.run();}else last=now;
   }
  });
  t.setOnLongClickListener(v->{reset.run();return true;});
  ScaleBar s=new ScaleBar();s.neutral=neutral-min;
  s.setMax(max-min);s.setProgress(val-min);s.setContentDescription(title);
  s.setThumbTintList(android.content.res.ColorStateList.valueOf(Color.WHITE));s.setProgressTintList(android.content.res.ColorStateList.valueOf(ACC));
  Button minus=chip(r,"−",false,()->step(s,min,-1,fn,t));minus.setPadding(0,0,0,0);minus.setContentDescription("Decrease "+title);
  r.addView(s,new LinearLayout.LayoutParams(0,dp(50),1));
  Button plus=chip(r,"+",false,()->step(s,min,1,fn,t));plus.setPadding(0,0,0,0);plus.setContentDescription("Increase "+title);
  s.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
   boolean tracking;
   public void onStartTrackingTouch(SeekBar b){tracking=true;remember();}
   public void onStopTrackingTouch(SeekBar b){tracking=false;controls();}
   public void onProgressChanged(SeekBar b,int v,boolean user){
    if(user){if(!tracking)remember();t.setText(String.valueOf(v+min));t.setContentDescription(title+", "+(v+min)+". Double tap to reset");fn.accept(v+min);refresh();}
   }
  });
 }
 private void step(SeekBar bar,int min,int delta,java.util.function.IntConsumer fn,TextView label){
  int value=bar.getProgress()+delta;
  if(value<0||value>bar.getMax())return;
  remember();bar.setProgress(value);fn.accept(value+min);label.setText(String.valueOf(value+min));controls();refresh();
 }
 private void colors(){
  LinearLayout r=strip(options);for(int c:Photo.palette){
   Button v=chip(r,c==ink?"✓":" ",false,()->{ink=c;controls();});v.setBackground(shape(c,22));v.setTextColor(c==Color.WHITE||c==Color.YELLOW||c==Color.GREEN?BG:Color.WHITE);v.setContentDescription("Ink "+Integer.toHexString(c));
  }
 }
 private void addCaption(String text){
  if(text.trim().isEmpty())return;
  change(()->{Mark m=new Mark();m.x=600;m.y=800;m.text=text.trim();m.color=ink;m.size=Math.min(1,16f/m.text.length());state.marks.add(m);});
 }
 private void caption(){
  EditText t=new EditText(this);t.setHint("Caption");t.setSingleLine(true);t.setFilters(new android.text.InputFilter[]{new android.text.InputFilter.LengthFilter(52)});
  new Prompt().setTitle("Add text").setView(t).setPositiveButton("Add",(d,i)->addCaption(t.getText().toString())).setNegativeButton("Cancel",null).show();
 }
 private boolean isDefault(State v){return v.baselineMode()&&encodeLook(v).equals(encodeLook(defaults()));}
 private String summary(State v){
  return baseSummary(v)+(v.texture==0?"":" · "+Texture.names[v.texture]+" "+v.textureAmount+"%");
 }
 private String baseSummary(State v){
  String color=v.calibration<0?" · Tables OFF":" · "+SpectraLooks.label(v.calibration,profiles);
  if(v.pc)return "PC-98   ·   "+(1200/v.block)+" × "+(1600/v.block)+color;
  if(v.pocket())return v.profile.title+" · Pocket 1-bit · Monochrome"+color;
  if(v.baselineMode())return (isDefault(v)?"Default":"Custom")+color+(v.filter==0?"":" · "+Pixel.filters[v.filter]);
  if(v.profile==Profile.MANGA)return "Manga · "+(!v.auto&&(v.mode==5||v.mode>=17)?modeName(v.mode):"Black and white")+color;
  String method=(v.auto?"Profile":modeName(v.mode))+color;
  return v.profile.title+"   ·   "+method+(v.filter==0?"":"   ·   "+Pixel.filters[v.filter]);
 }
 private Button linkStyle(Button b){
  b.setBackground(surface(Color.TRANSPARENT,20));b.setTextColor(ACC);b.setTextSize(16);
  b.setPadding(dp(10),0,dp(10),0);return b;
 }
 private void controls(){
  if(!state.geometric())sizeRuler=false;
  int previous=lastTab==tab&&options.getChildAt(0) instanceof HorizontalScrollView?options.getChildAt(0).getScrollX():0;
  lastTab=tab;
  options.removeAllViews();
  navState();
  if(progress==editorStatus&&!dirty)progress.setText((paperOn?"E Ink":"RGB"));
  generation++;
  if(tab==EditorTabs.ADVANCED&&advanced){paperControls();return;}
  if(tab==1||tab==2||tab==4||tab==EditorTabs.TEXTURE||tab==5){thumbnails();return;}
  LinearLayout r=strip(options);
  if(previous>0)r.post(()->{if(r.getParent() instanceof HorizontalScrollView)((View)r.getParent()).scrollTo(previous,0);});
  if(tab==0){
   chip(r,"Fit",false,()->change(()->state.align(source,false)));
   chip(r,"Fill",false,()->change(()->state.align(source,true)));

   chip(r,"Rotate ↻",false,()->change(()->{state.rot=(state.rot+90)%360;state.align(source,false);if(state.backdrop!=0)state.wall=wallpaper(state.backdrop);}));
   chip(r,"Mirror",state.flip,()->change(()->{state.flip=!state.flip;if(state.backdrop==2)state.wall=wallpaper(2);}));
   frameExtras(r);
   chip(r,"Reset all",false,()->change(()->{state=defaults();state.align(source,false);}));
   matControls();
  }else if(tab==3){
   choice(r,"Saturation",0);choice(r,"Contrast",1);choice(r,"Brightness",2);
   for(int i=0;i<8;i++)choice(r,Colour.bands[i],i+3);
   if(adjustChoice==0)slider("Saturation",state.sat,0,200,v->state.sat=v);
   else if(adjustChoice==1)slider("Contrast",state.contrast,0,180,v->state.contrast=v);
   else if(adjustChoice==2)slider("Brightness",state.bright,-50,50,v->state.bright=v);
   else {int i=adjustChoice-3;slider(Colour.bands[i],state.bands[i],-100,100,v->state.bands[i]=v);}
  }else{
   if(tab==EditorTabs.DETAIL){
    boolean edges=!state.pc&&state.profile!=Profile.MANGA&&(state.mode==ExtraDither.GRADIENT||state.mode<4||state.mode>=PANEL&&state.mode<17);
    if(!edges&&detailChoice==2)detailChoice=0;
    choice(r,"Sharpness",0);choice(r,"Clarity",1);
    if(edges)choice(r,"Edges",2);
    choice(r,"More",3);
    if(detailChoice==3){
     LinearLayout extra=strip(options);
     chip(extra,"Lanczos3",state.lanczos,()->change(()->state.lanczos=!state.lanczos));
    chip(extra,"Off",false,()->change(()->{state.lanczos=false;state.sharp=state.clarity=state.edge=state.portraitEdge=state.landscapeEdge=state.cartoonEdge=0;}));
    chip(extra,"Defaults",false,()->change(()->{state.lanczos=true;state.sharp=65;state.clarity=20;state.portraitEdge=42;state.landscapeEdge=72;state.cartoonEdge=90;state.edge=state.auto&&state.calibration>=0?0:70;}));
    }else if(detailChoice==0)slider("Sharpness",state.sharp,0,150,v->state.sharp=v);
    else if(detailChoice==1)slider("Clarity",state.clarity,0,100,v->state.clarity=v);
    else if(edges)slider("Edges",state.edges(),0,100,state::setEdges);
    else line(options,"Edge control requires error diffusion",12);
    return;
   }
   chip(r,"＋ Caption",false,this::caption);
   chip(r,"Remove caption",false,()->{if(!state.marks.isEmpty())change(()->state.marks.remove(state.marks.size()-1));});
   colors();
  }
 }
 private LinearLayout transfer;
 private ProgressBar bar;
 private TextView phase,percent;
 private int shown;
 private boolean accepted;
 private Button detailButton;
 private Map<String,?> usage=Collections.emptyMap();
 private void buildProgress(LinearLayout box){
  transfer=new LinearLayout(this);transfer.setOrientation(LinearLayout.VERTICAL);
  transfer.setBackground(shape(SURFACE,24));transfer.setPadding(dp(18),dp(8),dp(18),dp(20));
  LinearLayout.LayoutParams params=new LinearLayout.LayoutParams(-1,-2);params.setMargins(dp(4),dp(8),dp(4),dp(12));box.addView(transfer,params);
  LinearLayout labels=row(transfer);
  phase=line(labels,"Connecting…",16);phase.setTypeface(Typeface.create("sans-serif-medium",0));phase.setLayoutParams(new LinearLayout.LayoutParams(0,-2,1));
  phase.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);
  percent=line(labels,"",16);percent.setTextColor(ACC);
  bar=new ProgressBar(this,null,android.R.attr.progressBarStyleHorizontal);
  bar.setMax(100);bar.setProgressTintList(android.content.res.ColorStateList.valueOf(ACC));
  bar.setProgressBackgroundTintList(android.content.res.ColorStateList.valueOf(0xff3b3b42));
  bar.setIndeterminateTintList(android.content.res.ColorStateList.valueOf(ACC));
  bar.setContentDescription("Photo transfer progress");
  bar.setBackground(shape(0xff3b3b42,6));bar.setClipToOutline(true);transfer.addView(bar,-1,dp(7));
  transfer.setVisibility(View.GONE);
 }
 private void showPercent(int n){
  if(n==shown)return;
  shown=n;bar.setIndeterminate(false);percent.setText(n+"%");bar.setProgress(n,n>0);
  phase.setText(n==100?"Photo sent":"Sending photo");
 }
 private void menu(){
  if(loading||active)return;
  LinearLayout list=new LinearLayout(this);android.app.Dialog d=sheet("OpenReflection",list);
  if(raster!=null){
   section(list,"Current image");LinearLayout current=group(list);
   go(d,current,"Save to Favourites","heart",()->favourite(raster,null));
   go(d,current,"Export PNG","share",this::exportPng);
  }
  if(book==null){
   section(list,"Library");LinearLayout library=group(list);
   go(d,library,"Favourites","heart",()->gallery(true));
   go(d,library,"Sent photos","history",this::sentPhotos);
   go(d,library,"Create a layout","grid",this::layouts);
   go(d,library,"Books and documents","book",this::booksMenu);
  }
  section(list,"Frame settings");LinearLayout settings=group(list);
  Switch proofSwitch=new Switch(this);toggle(proofSwitch);proofSwitch.setChecked(paperOn);
  proofSwitch.setCompoundDrawables(icon("eye",ACC,22),null,null,null);proofSwitch.setCompoundDrawablePadding(dp(14));
  proofSwitch.setText("E Ink preview");proofSwitch.setTextSize(16);proofSwitch.setTextColor(INK);
  proofSwitch.setOnCheckedChangeListener((v,on)->{d.dismiss();prefs().edit().putBoolean("paper",on).putBoolean("paperChosen",true).apply();updatePaper();});
  settings.addView(proofSwitch,-1,dp(54));
  if(book==null)go(d,settings,"Camera calibration","camera",this::calibrate);
  go(d,settings,"Developer","code",this::developer);
  TextView foot=line(list,"OpenReflection 0.66  ·  E13",13);foot.setGravity(Gravity.CENTER);foot.setTextColor(MUTED);
  d.show();
 }
 private boolean fastRequested,fastLink,quickWrite,measuring;
 private int fastCount,checkedCount;
 private long transferStarted;
 private volatile boolean calibrated;

 private String appliedSummary;

 private boolean preferFast(){return getSharedPreferences("Main",MODE_PRIVATE).getBoolean("fast",true);}
 private void preferFast(boolean value){getSharedPreferences("Main",MODE_PRIVATE).edit().putBoolean("fast",value).apply();}
 private void developer(){
  LinearLayout page=new LinearLayout(this);android.app.Dialog dialog=sheet("Developer",page);
  line(page,"OpenReflection 0.66   ·   Android "+Build.VERSION.SDK_INT,14).setTextColor(MUTED);
  Switch extra=new Switch(this);toggle(extra);
  extra.setText("Advanced image settings");extra.setTextColor(INK);extra.setTextSize(16);extra.setChecked(advanced);
  extra.setOnCheckedChangeListener((v,on)->{
   advanced=on;prefs().edit().putBoolean("advanced",on).apply();thumbnails.evictAll();
   if(!on)state.basic();
   toast(on?"Advanced tab enabled":"Advanced controls disabled for future edits");
  });
  page.addView(extra,-1,dp(54));page.addView(new Space(this),1,dp(6));
  android.widget.Switch speed=new android.widget.Switch(this);toggle(speed);
  speed.setText("Fast transfers");speed.setTextSize(16);speed.setTextColor(INK);
  speed.setChecked(preferFast()); speed.setOnCheckedChangeListener((v,enabled)->preferFast(enabled));
  page.addView(speed,-1,dp(48));
  line(page,"Use fewer Bluetooth responses. Turn off to use the original transfer mode.",13).setTextColor(MUTED);
  line(page,"Latest transfer",18);
  LinearLayout scroll=group(page);
  TextView text=new TextView(this);text.setTextColor(INK);text.setTextSize(13);text.setTypeface(Typeface.MONOSPACE);
  text.setPadding(dp(16),dp(16),dp(16),dp(16));text.setTextIsSelectable(true);scroll.addView(text);
  boolean available=log.length()>0;text.setText(available?log.getText().toString():"No transfer report yet.");
  LinearLayout actions=row(page);
  Button save=chip(actions,"Copy report",true,()->{
   getSystemService(ClipboardManager.class).setPrimaryClip(ClipData.newPlainText("OpenReflection transfer",text.getText()));
   Toast.makeText(this,"Report copied",Toast.LENGTH_SHORT).show();
  });
  Button clear=chip(actions,"Clear",false,()->{log.setText("");dialog.dismiss();});
  save.setEnabled(available);clear.setEnabled(available);
  if(!available)actions.setVisibility(View.GONE);
  dialog.show();
 }
 private void choose(){if(!loading&&!active)startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*"),7);}
 private final State[] slot=new State[2];
 private final Bitmap[] version=new Bitmap[2];
 private boolean rendered(){return !active&&!loading&&!dirty&&image!=null&&saved!=null&&source!=null;}
 private void ab(){
  if(!rendered()){toast("Wait for the render to finish");return;}
  LinearLayout list=new LinearLayout(this);android.app.Dialog d=sheet("Compare A / B",list);
  line(list,"Save A, change your edits, then save B. Both versions stay until you leave this editor.",15);
  for(int i=0;i<2;i++){
   int index=i;String name=i==0?"A":"B";
   line(list,name+"   "+(slot[i]==null?"Empty":summary(slot[i])),16).setTextColor(ACC);
   LinearLayout buttons=row(list);
   chip(buttons,(slot[i]==null?"Save ":"Replace ")+name,true,()->{
    slot[index]=state.copy();version[index]=proof;d.dismiss();
    if(slot[0]!=null&&slot[1]!=null)splitView();else toast("Saved "+name+" · Change your edits");
   });
   if(slot[i]!=null)chip(buttons,"Use "+name,false,()->{d.dismiss();applySlot(index);});
  }
  if(slot[0]!=null&&slot[1]!=null)chip(row(list),"Compare A / B",true,()->{d.dismiss();splitView();});
  d.show();
 }
 private void applySlot(int i){change(()->{boolean off=state.tablesOff;state=slot[i].copy();if(off)state.selectTable(-1);});}
 private void splitView(){
  android.app.Dialog d=new android.app.Dialog(this,android.R.style.Theme_Material_NoActionBar_Fullscreen);
  LinearLayout page=new LinearLayout(this);page.setOrientation(LinearLayout.VERTICAL);page.setBackgroundColor(BG);
  page.setPadding(dp(12),dp(8),dp(12),dp(10));
  line(page,"A   "+summary(slot[0]),14).setTextColor(ACC);
  line(page,"B   "+summary(slot[1]),14);
  Inspector view=new Inspector(this,version[0]);view.other=version[1];
  view.setContentDescription("A left, B right. Drag divider, pinch to zoom, drag elsewhere to pan.");
  page.addView(view,new LinearLayout.LayoutParams(-1,0,1));
  line(page,"Drag the divider · Pinch to zoom · Drag to pan",13).setTextColor(MUTED);
  LinearLayout z=strip(page);chip(z,"Fit",false,view::fit);
  for(int n:new int[]{1,2,4,8})chip(z,n+"×",false,()->view.setZoom(n));
  LinearLayout actions=strip(page);
  chip(actions,"Use A",true,()->{d.dismiss();applySlot(0);});
  chip(actions,"Use B",true,()->{d.dismiss();applySlot(1);});
  chip(actions,"Close",false,d::dismiss);
  d.setContentView(page);d.show();view.post(view::fit);
 }
 private static final String TEST="Rendering test sheet";
 private boolean testReady(){return TEST.equals(frozen)&&source!=null;}
 private class SampleArea extends View {
  int x=304,y=560;
  final Bitmap reference;
  final Paint pen=new Paint(Paint.FILTER_BITMAP_FLAG);
  float scale,l,t;
  SampleArea(Bitmap b){super(Main.this);reference=b;setContentDescription("Drag to choose the shared test crop");}
  protected void onDraw(Canvas c){
   scale=Math.min(getWidth()/1200f,getHeight()/1600f);
   if(scale<=0)return;
   l=(getWidth()-scale*1200)/2;t=(getHeight()-scale*1600)/2;
   c.translate(l,t);c.scale(scale,scale);
   c.drawBitmap(reference,null,new RectF(0,0,1200,1600),pen);
   RectF r=new RectF(x,y,x+LabSheet.W,y+LabSheet.H);
   c.save();c.clipOutRect(r);c.drawColor(0x88000000);c.restore();
   Paint border=new Paint();border.setColor(ACC);border.setStyle(Paint.Style.STROKE);
   border.setStrokeWidth(dp(2)/scale);c.drawRect(r,border);
  }
  public boolean onTouchEvent(MotionEvent e){
   if(scale>0){
    x=Math.max(0,Math.min(1200-LabSheet.W,Math.round((e.getX()-l)/scale-LabSheet.W/2)))&~1;
    y=Math.max(0,Math.min(1600-LabSheet.H,Math.round((e.getY()-t)/scale-LabSheet.H/2)));
    invalidate();
   }
   return true;
  }
 }
 private void testSheet(){
  if(!rendered()){toast("Wait for the render to finish");return;}
  if(state.pc||state.profile==Profile.MANGA){toast("Choose a color profile first");return;}
  android.app.Dialog d=new android.app.Dialog(this,android.R.style.Theme_Material_NoActionBar);
  LinearLayout page=new LinearLayout(this);page.setOrientation(LinearLayout.VERTICAL);page.setBackgroundColor(BG);
  page.setPadding(dp(14),dp(8),dp(14),dp(12));
  line(page,"Rendering test sheet",22);
  line(page,"Drag to pick a 592 × 480 crop. All six tiles use "+state.profile.title+" at actual frame resolution.",14);
  SampleArea area=new SampleArea(proof);page.addView(area,new LinearLayout.LayoutParams(-1,0,1));
  int first=state.calibration<0||profiles[0]==null?-1:0,second=state.calibration>=3?state.calibration:first<0?-1:profiles[2]!=null?2:profiles[1]!=null?1:-1;
  int[] modes={-1,-1,9,9,12,13};
  if(first==second){modes[1]=1;modes[3]=2;}
  int[] tables={first,second,first,second,first,second};
  String[] labels=new String[6];
  for(int i=0;i<6;i++){
   String color=tables[i]<0?"Off":SpectraLooks.label(tables[i],profiles);
   labels[i]=color+" / "+(modes[i]==-1?"Profile":modes[i]==1?"Serpentine":modeName(modes[i]));
   if(i%2==1)line(page,labels[i-1]+"    |    "+labels[i],12).setGravity(Gravity.CENTER);
  }

  LinearLayout actions=strip(page);
  chip(actions,"Cancel",false,d::dismiss);
  Button build=chip(actions,"Build sheet",true,()->{});
  int ticket=revision;State current=state.copy();Bitmap base=before,input=source;
  java.util.concurrent.atomic.AtomicBoolean live=new java.util.concurrent.atomic.AtomicBoolean(true);
  d.setOnDismissListener(v->live.set(false));
  build.setOnClickListener(btn->{
   int x=area.x,y=area.y;area.setOnTouchListener((v,e)->true);
   build.setEnabled(false);build.setText("Starting…");
   work.execute(()->{
    try{
     byte[] raw=new byte[Studio.SIZE];Arrays.fill(raw,(byte)17);
     int[] pixels=new int[1920000];
     for(int i=0;i<6;i++){
      if(!live.get()||ticket!=revision)return;
      int step=i+1;screen.post(()->build.setText("Rendering "+step+" / 6"));
      State v=current.copy();v.calibration=tables[i];v.auto=modes[i]<0;v.mode=Math.max(0,modes[i]);
      base.getPixels(pixels,0,1200,0,0,1200,1600);
      Bitmap canvas=Bitmap.createBitmap(1200,1600,Bitmap.Config.ARGB_8888);
      byte[] sample=process(v,input,pixels,canvas,new Canvas(canvas),ticket);
      if(sample==null||!live.get())return;
      LabSheet.place(raw,sample,i,x,y);stamp(raw,i,labels[i]);
     }
     Bitmap b=display(raw);byte[] encoded=new Photo().encode(raw);
     screen.post(()->{
      if(!live.get()||!d.isShowing()||ticket!=revision||isDestroyed())return;
      d.dismiss();closeEditor(true);raster=raw;image=encoded;proof=detail=b;frozen=TEST;showSend();
     });
    }catch(Exception|OutOfMemoryError err){screen.post(()->{if(live.get()){d.dismiss();toast("Sheet failed. Your edit is still available.");}});}
   });
  });
  d.setContentView(page);d.show();
 }
 static void stamp(byte[] raw,int tile,String title){
  Bitmap b=Bitmap.createBitmap(592,44,Bitmap.Config.ARGB_8888);Canvas c=new Canvas(b);c.drawColor(Color.WHITE);
  Paint p=new Paint();p.setColor(Color.BLACK);p.setTextAlign(Paint.Align.CENTER);p.setTypeface(Typeface.DEFAULT_BOLD);p.setTextSize(27);
  while(p.measureText(title)>580)p.setTextSize(p.getTextSize()-1);
  c.drawText(title,296,32,p);
  int[] px=new int[592*44];b.getPixels(px,0,592,0,0,592,44);b.recycle();
  for(int i=0;i<px.length;i++)if(Quality.luma(px[i])<128){
   int offset=(LabSheet.top(tile)+480+i/592)*600+(LabSheet.start(tile)+i%592)/2;
   raw[offset]&=(byte)((i&1)==0?15:240);
  }
 }
 private void inspect(){
  if(dirty||detail==null||active||loading)return;
  android.app.Dialog dialog=new android.app.Dialog(this,android.R.style.Theme_Material_NoActionBar_Fullscreen);
  LinearLayout page=new LinearLayout(this);page.setOrientation(LinearLayout.VERTICAL);page.setBackgroundColor(BG);
  TextView label=line(page,(paperOn?"E Ink estimate":"RGB inks")+" · 1200 × 1600 · Pinch to zoom",15);label.setGravity(Gravity.CENTER);
  Inspector view=new Inspector(this,detail);
  page.addView(view,new LinearLayout.LayoutParams(-1,0,1));
  LinearLayout buttons=row(page);buttons.setGravity(Gravity.CENTER);
  for(int z:new int[]{1,2,4})chip(buttons,z+"×",false,()->view.setZoom(z));
  chip(buttons,"Close",true,dialog::dismiss);
  dialog.setContentView(page);dialog.show();
 }
 private void compareOriginal(){
  if(active||loading||dirty||source==null){toast("Wait for the preview to finish");return;}
  original=!original;divider=.5f;pixelView=false;stage.invalidate();
  progress.setText(original?"Original  ↔  Edited · Drag to compare":"Processed preview");
 }
 private void editorMenu(){
  stage.cancelTap();
  LinearLayout list=new LinearLayout(this);android.app.Dialog d=sheet("Editing tools",list);
  LinearLayout main=group(list);
  go(d,main,"Hide controls","eye",()->previewOnly(true));
  go(d,main,"Tools","settings",this::allTools);
  go(d,main,"Presets","layers",this::presets);
  go(d,main,original?"End comparison":"Compare with original","compare",this::compareOriginal);
  line(list,"Tap the photo to hide or show controls. Swipe the icon bar to change tools. Double-tap a ruler value to reset it.",14);
  section(list,"Review");LinearLayout review=group(list);
  go(d,review,"Compare A / B","compare",this::ab);
  go(d,review,"Inspect pixels","zoom",this::inspect);
  go(d,review,"Build test sheet","grid",this::testSheet);
  section(list,"Image");LinearLayout edits=group(list);
  go(d,edits,"Restore Default","reset",this::restoreDefault);
  if(advanced)go(d,edits,"Advanced adjustments","sliders",()->selectTab(EditorTabs.ADVANCED));
  if(advanced)go(d,edits,"Legacy 0.11 look","history",()->change(()->{
   Look s=new Look();s.auto=false;s.sat=100;s.lanczos=false;s.sharp=s.clarity=s.edge=s.portraitEdge=s.landscapeEdge=s.cartoonEdge=0;look(state,Look.encodeLook(s));
  }));
  d.show();
 }
 private void allTools(){
  LinearLayout list=new LinearLayout(this);android.app.Dialog d=sheet("All editing tools",list);
  String[] groups={"Composition and style","Colour and detail"};
  int[][] order=EditorTabs.GROUPS;
  for(int j=0;j<order.length;j++){
   section(list,groups[j]);LinearLayout g=group(list);
   for(int n:order[j]){
    if(n==EditorTabs.ADVANCED&&!advanced)continue;
    go(d,g,names[n],tab==n?"check":n==EditorTabs.TEXT?"layers":j==0?"photo":"settings",()->selectTab(n));
   }
  }
  d.show();
 }
 private void fitLabel(TextView t,int lines,int max){
  t.setMaxLines(lines);t.setIncludeFontPadding(false);
  t.setAutoSizeTextTypeUniformWithConfiguration(10,max,1,android.util.TypedValue.COMPLEX_UNIT_SP);
 }
 private void flexible(Button b,float weight){
  b.setSingleLine();b.setPadding(dp(3),0,dp(3),0);
  b.setAutoSizeTextTypeUniformWithConfiguration(10,16,1,android.util.TypedValue.COMPLEX_UNIT_SP);
  LinearLayout.LayoutParams params=new LinearLayout.LayoutParams(0,dp(48),weight);
  params.setMargins(dp(2),0,dp(2),0);b.setLayoutParams(params);
 }
 private int scaled(int n){return dp(Math.round(n*Math.max(1f,getResources().getConfiguration().fontScale)));}
 private boolean sizeRuler;
 private String strengthTitle(){return !state.pure()?"Strength":state.profile==Profile.MANGA?"Contrast":"Colour bias";}
 private void editor(LinearLayout box){
  root=box;
  box.setBackground(new android.graphics.drawable.GradientDrawable(android.graphics.drawable.GradientDrawable.Orientation.TL_BR,new int[]{0xff211b2a,0xff09090d,0xff292336}));
  LinearLayout header=row(box);
  Button cancel=linkStyle(chip(header,"Cancel",false,()->closeEditor(false)));cancel.setTextColor(INK);
  flexible(cancel,1);
  header.addView(new Space(this),new LinearLayout.LayoutParams(dp(2),1));
  undo=chip(header,"↶",false,()->restore(true));redo=chip(header,"↷",false,()->restore(false));undo.setContentDescription("Undo");redo.setContentDescription("Redo");history();
  symbol(undo,"undo","Undo");symbol(redo,"redo","Redo");history();
  detailButton=chip(header,"Menu",false,this::editorMenu);
  symbol(detailButton,"menu","Editing tools, presets and comparison");
  header.addView(new Space(this),new LinearLayout.LayoutParams(dp(2),1));
  done=linkStyle(chip(header,"Done",true,()->closeEditor(true)));done.setTypeface(Typeface.DEFAULT_BOLD);
  done.setBackground(surface(ACC,22));done.setTextColor(BG);flexible(done,1);
  stage=new Stage();stage.setClickable(true);box.addView(stage,new LinearLayout.LayoutParams(-1,0,1));

  // The tool row, option tray and navigation each have one fixed footprint.
  // Content changes never take space from the weighted preview.
  LinearLayout status=row(box);status.setBaselineAligned(false);
  LinearLayout.LayoutParams rowSize=new LinearLayout.LayoutParams(-1,dp(52));
  rowSize.setMargins(0,dp(3),0,dp(6));status.setLayoutParams(rowSize);
  status.setPadding(dp(2),0,dp(4),0);status.setBackground(shape(0xff131318,17));
  subtools=new LinearLayout(this);subtools.setGravity(Gravity.CENTER);subtools.setBaselineAligned(false);
  status.addView(subtools,new LinearLayout.LayoutParams(0,-1,1));
  progress=line(status,"",13);progress.setGravity(Gravity.CENTER);progress.setTextColor(MUTED);
  progress.setPadding(dp(2),0,dp(2),0);
  progress.setLayoutParams(new LinearLayout.LayoutParams(dp(68),dp(44)));fitLabel(progress,2,13);
  Button browse=chip(status,"Browse",false,this::expandOptions);
  browse.setContentDescription("Browse current settings");browse.setBackground(controlFace(0xff292332,ACC,13));
  browse.setTextColor(ACC);browse.setPadding(dp(6),0,dp(6),0);browse.setCompoundDrawablePadding(dp(4));
  browse.setCompoundDrawables(icon("grid",ACC,16),null,null,null);
  browse.setLayoutParams(new LinearLayout.LayoutParams(dp(88),dp(44)));fitLabel(browse,1,14);

  dock=new LinearLayout(this);dock.setOrientation(LinearLayout.VERTICAL);box.addView(dock,-1,-2);
  options=new Tray();options.setOrientation(LinearLayout.VERTICAL);options.setBaselineAligned(false);
  options.setGravity(Gravity.CENTER_VERTICAL);glass(options,22);
  dock.setClipChildren(false);dock.setClipToPadding(false);
  options.setPadding(dp(4),dp(4),dp(4),dp(4));dock.addView(options,-1,dp(114)+scaled(46));
  modeRail();
  dock.setVisibility(View.GONE);

 }
 private Button done,modify;
 private TextView editorStatus,sendStatus;
 private LinearLayout sendPage;
 private ImageView preview;
 private Snapshot saved;
 private final class Snapshot {
  final Bitmap src=source,processed=proof,base=before,patch=detail;
  final State settings=state.copy();
  final boolean paperMode=paperOn;final byte[] payload=image,raw=raster;final String label=frozen;
  void restore(){source=src;proof=processed;before=base;detail=patch;state=settings;image=payload;raster=raw;frozen=label;}
 }
 private void openEditor(Bitmap replacement){openEditor(replacement,false);}
 private void openEditor(Bitmap replacement,boolean layout){
  if(active||saved!=null)return;
  if(immersive)previewOnly(false);
  sizeRuler=false;
  usage=prefs().getAll();
  saved=new Snapshot();
  if(testReady())frozen=null;
  if(replacement!=null){
   source=replacement;proof=before=detail=null;image=null;
   frozen=null;raster=null;state=defaults();
   if(layout){state.sat=100;state.sharp=0;state.clarity=0;}
   if(!layout&&prefs().getBoolean("reuseLook37",false))look(state,prefs().getString("last",null));
   
   state.align(source,false);
  }
  back.clear();forward.clear();history();tab=0;lastTab=-1;
  adjustChoice=detailChoice=0;recentTool=StudioNav.initial();
  progress=editorStatus;dock.setVisibility(View.VISIBLE);
  setContentView(root);dock.setTranslationY(dp(14));dock.animate().translationY(0).setDuration(175).start();controls();refresh();
 }
 private void closeEditor(boolean apply){
  if(saved==null||(apply&&image==null))return;
  revision++;edit.removeCallbacksAndMessages(null);
  if(!apply)saved.restore();
  else {appliedSummary=summary(state);prefs().edit().putBoolean("officialOff",state.tablesOff).apply();}
  if(apply&&prefs().getBoolean("reuseLook37",false))prefs().edit().putString("last",encodeLook(state)).apply();
  Arrays.fill(slot,null);Arrays.fill(version,null);
  generation++;instant=null;thumbnails.evictAll();options.removeAllViews();saved=null;dirty=original=pixelView=false;back.clear();forward.clear();
  showSend();
 }
 @Override public void onBackPressed(){
  if(saved!=null&&immersive)previewOnly(false);else if(active)finishTest("Stopped.");else if(saved!=null)closeEditor(false);else if(book!=null)closeBook();else super.onBackPressed();
 }
 private void showSend(){
  boolean ready=image!=null;
  progress=sendStatus;busy(false);
  boolean home=!ready&&book==null;
  homeTitle.setVisibility(home?View.VISIBLE:View.GONE);sendActions.setVisibility(home?View.GONE:View.VISIBLE);
  homeMeta.setText(book!=null?"Reading":ready?(paperOn?"E Ink preview":"RGB preview"):"13.3″  ·  Spectra 6");
  if(pick.getParent()!=null)((ViewGroup)pick.getParent()).removeView(pick);
  if(home){
   homeActions.setVisibility(View.VISIBLE);homeActions.addView(pick,-1,dp(54));
  }else{
   homeActions.setVisibility(View.GONE);sendActions.addView(pick,0);flexible(pick,1.25f);
  }
  preview.setScaleType(ImageView.ScaleType.FIT_CENTER);
  preview.setBackground(home?new android.graphics.drawable.ColorDrawable(BG):shape(SURFACE,24));
  if(ready)preview.setImageBitmap(proof);else if(home)preview.setImageDrawable(new Still());else preview.setImageDrawable(null);
  preview.setContentDescription(ready?"Edited frame preview":"Choose a photo");
  progress.setText(ready?((frozen==null?(appliedSummary==null?summary(state):appliedSummary):frozen)):"Open the menu for layouts, books and saved photos.");
  pick.setText(ready?"Replace":"Choose Photo");
  pick.setBackground(surface(ready?CELL:ACC,26));pick.setTextColor(ready?INK:BG);
  pick.setPadding(home?dp(18):dp(3),0,home?dp(18):dp(3),0);
  pick.setCompoundDrawables(home?icon("photo",BG,23):null,null,home?icon("photo",Color.TRANSPARENT,23):null,null);
  pick.setTypeface(Typeface.DEFAULT_BOLD);
  start.setVisibility(ready?View.VISIBLE:View.GONE);
  modify.setVisibility(ready&&(frozen==null||testReady())?View.VISIBLE:View.GONE);
  start.setEnabled(ready);modify.setEnabled(ready);
  if(book!=null){
   pageNumber.setText((pageIndex+1)+" / "+book.count());
   previousPage.setEnabled(pageIndex>0);nextPage.setEnabled(pageIndex+1<book.count());
   start.setEnabled(pageReady);start.setText("Send page");
   if(!pageReady)preview.setImageDrawable(null);
  }else start.setText("Send");
  setContentView(sendPage);
  sendPage.setAlpha(.8f);sendPage.animate().alpha(1f).setDuration(160).start();
 }
 private LinearLayout homeActions,sendActions;
 private TextView homeTitle,homeMeta;
 private void sendScreen(){
  sendPage=new LinearLayout(this);sendPage.setOrientation(LinearLayout.VERTICAL);
  sendPage.setBackgroundColor(BG);sendPage.setPadding(dp(16),dp(10),dp(16),dp(16));
  LinearLayout header=row(sendPage);
  LinearLayout heading=new LinearLayout(this);heading.setOrientation(LinearLayout.VERTICAL);
  header.addView(heading,new LinearLayout.LayoutParams(0,-2,1));
  TextView title=line(heading,"OpenReflection",32);title.setSingleLine();title.setAutoSizeTextTypeUniformWithConfiguration(18,32,1,android.util.TypedValue.COMPLEX_UNIT_SP);
  title.setPadding(dp(2),dp(8),0,dp(3));title.setLetterSpacing(-.04f);
  title.setTypeface(Typeface.DEFAULT_BOLD);
  title.setLayoutParams(new LinearLayout.LayoutParams(-1,dp(50)));
  homeMeta=line(heading,"",14);homeMeta.setPadding(dp(3),0,0,dp(8));
  copy=chip(header,"•••",false,this::menu);symbol(copy,"menu","Library and settings");
  preview=new ImageView(this);preview.setOnClickListener(v->{if(loading||active)return;if(image==null&&book==null)choose();else inspect();});preview.setBackground(shape(SURFACE,20));
  preview.setPadding(dp(4),dp(4),dp(4),dp(4));
  sendPage.addView(preview,new LinearLayout.LayoutParams(-1,0,1));
  homeTitle=line(sendPage,"A photo for your frame",23);homeTitle.setGravity(Gravity.CENTER);homeTitle.setPadding(0,0,0,0);
  sendStatus=line(sendPage,"",15);sendStatus.setGravity(Gravity.CENTER);sendStatus.setTextColor(MUTED);
  bookNav();buildProgress(sendPage);
  homeActions=row(sendPage);homeActions.setPadding(0,dp(10),0,dp(10));
  LinearLayout footer=row(sendPage);sendActions=footer;footer.setGravity(Gravity.CENTER);
  pick=chip(footer,"Choose photo",true,this::choose);
  books=chip(footer,"Books",false,this::booksMenu);
  flexible(pick,1.45f);flexible(books,1);
  books.setBackground(surface(SURFACE,24));
  modify=chip(footer,"Edit",false,()->openEditor(null));
  start=chip(footer,"Send",true,()->{
   if(active){finishTest("Stopped.");return;}
   if(image==null)return;
   original=pixelView=false;stage.invalidate();
   new Prompt().setTitle(book==null?"Send to frame?":"Send page "+(pageIndex+1)+"?").setMessage("Tap the NFC corner once, then lift your phone when Connecting appears. This replaces the picture and may sync the frame clock."+(book!=null&&pageIndex+1<book.count()?" The next page will be prepared for a separate tap.":"")+(prefs().getBoolean("keep",true)?" A copy will be saved in Sent photos on this phone.":"")).setPositiveButton("Send",(d,i)->begin()).setNegativeButton("Cancel",null).show();
  });
  start.setTypeface(Typeface.DEFAULT_BOLD);start.setTextSize(16);
  LinearLayout.LayoutParams sendParams=new LinearLayout.LayoutParams(0,dp(48),1);
  sendParams.setMargins(dp(6),0,0,0);start.setLayoutParams(sendParams);
  flexible(modify,.86f);flexible(start,1.55f);modify.setBackground(surface(CELL,24));
  log=new TextView(this);
 }
 private void busy(boolean value){
  int visibility=value?View.GONE:View.VISIBLE;
  start.setBackground(surface(value?0xff492027:ACC,24));start.setTextColor(value?RED:BG);
  if(value)homeMeta.setText("Transfer in progress");else if(image!=null)homeMeta.setText(accepted?"Transfer complete":"Ready to send");
  if(!value&&image!=null&&book==null)pick.setContentDescription("Choose a different photo");else pick.setContentDescription(null);
  detailButton.setVisibility(visibility);copy.setVisibility(visibility);
  transfer.setVisibility(value?View.VISIBLE:View.GONE);
  if(value){
   shown=-1;accepted=false;percent.setText("");bar.setProgress(0);bar.setIndeterminate(true);phase.setText("Waiting for tap");
  }
  books.setVisibility(value||book==null?View.GONE:View.VISIBLE);
  books.setText(book==null?"Books":"Close book");
  navigation.setVisibility(!value&&book!=null?View.VISIBLE:View.GONE);
  pick.setVisibility(book==null?visibility:View.GONE);modify.setVisibility(frozen==null||testReady()?visibility:View.GONE);pick.setEnabled(!value);
  sendPage.setKeepScreenOn(value);
 }
 protected void onActivityResult(int code,int result,Intent data){
  super.onActivityResult(code,result,data);
  if(code==35){
   android.net.Uri uri=Capture.uri(this);
   revokeUriPermission(uri,Intent.FLAG_GRANT_WRITE_URI_PERMISSION|Intent.FLAG_GRANT_READ_URI_PERMISSION);
   if(result==RESULT_OK&&Capture.file(this).length()>0)sampleChart(uri);
   else {Capture.file(this).delete();if(result==RESULT_OK)toast("Camera did not save the photo. Choose a photo instead.");}
   return;
  }
  if(code==34){
   byte[] dataToWrite=exporting;exporting=null;
   if(result==RESULT_OK&&dataToWrite!=null&&data!=null&&content(data.getData()))writePng(data.getData(),dataToWrite);
   return;
  }
  if(code==33){
   if(designer!=null&&result==RESULT_OK&&data!=null){
    ArrayList<android.net.Uri> images=shared(data);
    if(designer.model.type==0?(images.size()<2||images.size()>12):images.size()!=1){toast(designer.model.type==0?"Choose 2 to 12 different photos":"Choose one photo");return;}
    designer.model.pics=images;designer.changed();
   }
   return;
  }
  if(code==9&&result==RESULT_OK&&data!=null&&data.getData()!=null){openBook(data.getData());return;}
  if(code==8&&result==RESULT_OK&&data!=null&&data.getData()!=null){sampleChart(data.getData());return;}
  if(code!=7||result!=RESULT_OK||data==null||data.getData()==null){quickPicker=false;return;}
  decodePhoto(data.getData());
 }
 private void decodePhoto(android.net.Uri uri){
  boolean quick=quickPicker;quickPicker=false;
  loading=true;transfer.setVisibility(View.GONE);modify.setEnabled(false);start.setEnabled(false);
  pick.setEnabled(false);dock.setVisibility(View.GONE);stage.invalidate();progress.setText("Opening photo…");
  work.execute(()->{
   try{
    if(panel==null)loadProfile();
    Bitmap b=ImageDecoder.decodeBitmap(ImageDecoder.createSource(getContentResolver(),uri),(d,info,s)->{
     d.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);int w=info.getSize().getWidth(),h=info.getSize().getHeight();
     double scale=Math.min(1,3000.0/Math.max(w,h));d.setTargetSize(Math.max(1,(int)Math.round(w*scale)),Math.max(1,(int)Math.round(h*scale)));
    });
    edit.post(()->{if(isDestroyed())return;loading=false;openEditor(b);if(quick)quickRender=revision;});
   }catch(Exception|OutOfMemoryError e){edit.post(()->{loading=false;showSend();progress.setText("Could not open photo. Try JPEG or PNG.");});}
  });
 }
 private void invalidateRender(){
  instant=null;transfer.setVisibility(View.GONE);revision++;dirty=true;original=pixelView=false;image=null;done.setEnabled(false);done.setAlpha(.42f);edit.removeCallbacksAndMessages(null);
 }
 private void refresh(){
  if(active||source==null)return;tabs.invalidate();invalidateRender();stage.invalidate();progress.setText("Rendering…");
  int ticket=revision;State v=state.copy();Bitmap input=source;
  edit.postDelayed(()->work.execute(()->{
   if(ticket!=revision)return;
   try{
    Bitmap canvas=Bitmap.createBitmap(1200,1600,Bitmap.Config.ARGB_8888);
    Canvas c=new Canvas(canvas);
    int[] p=resize(v,input,canvas,c);
    if(ticket!=revision)return;
    finishFrame(p,v,input);
    Bitmap base=Bitmap.createBitmap(p,1200,1600,Bitmap.Config.ARGB_8888);
    byte[] raw=process(v,input,p,canvas,c,ticket);
    if(raw==null||ticket!=revision)return;
    Bitmap result=display(raw);
    edit.post(()->{if(ticket!=revision)return;proof=result;before=base;detail=result;dirty=false;stage.invalidate();progress.setText("Preparing transfer…");});
    byte[] packed=new Photo().encode(raw);
    edit.post(()->{if(ticket!=revision)return;raster=raw;image=packed;if(ticket==quickRender&&saved!=null){quickRender=-1;closeEditor(true);return;}done.setEnabled(true);done.setAlpha(1f);if(!original&&!pixelView)progress.setText((paperOn?"E Ink":"RGB"));});
   }catch(Exception|OutOfMemoryError e){edit.post(()->{if(ticket==revision)progress.setText("Render failed. Undo or choose a smaller image.");});}
  }),110);
 }
 protected void onDestroy(){if(expanded!=null)expanded.dismiss();revision++;generation++;miniWorker.shutdownNow();edit.removeCallbacksAndMessages(null);if(book!=null)work.execute(book::close);work.shutdown();files.shutdown();super.onDestroy();}
 private void sendPart(BluetoothGatt g){
  int count=Photo.count(image);
  message=Photo.message(image,part);fragment=0;response=null;ack=false;
  init=new Init();init.expectReply();reply=new Reply(true);
  String label=part==count?"Confirming upload":"Sending part "+(part+1)+" of "+count;
  if(part==0){showPercent(0);progress.setText("Keep your phone nearby");}
  if(part==count){phase.setText("Finishing…");progress.setText("Waiting for the frame");}
  note(label);
  writeNext(g);
 }
 private void writeNext(BluetoothGatt g){
  try{
   quickWrite=Speed.quick(fastLink,fragment,message.length,probe.limit());
   byte[] p=Photo.fragment(message,fragment++,probe.limit());
   if(!write(g,p)){
    if(!quickWrite){finishTest("Android declined fragment "+fragment);return;}
    // Only retry a request that Android refused to enqueue.
    quickWrite=false;fastLink=false;note("Fast write unavailable. Using acknowledged writes.");
    if(!write(g,p)){finishTest("Android declined fragment "+fragment);return;}
   }
   ui.removeCallbacks(stalled);ui.postDelayed(stalled,30000);
  }catch(RuntimeException e){finishTest("Could not write photo fragment.");}
 }
 private boolean write(BluetoothGatt g,byte[] p){
  int type=part>=0&&quickWrite?BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE:BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT;
  if(Build.VERSION.SDK_INT>=33)return g.writeCharacteristic(channel,p,type)==0;
  channel.setWriteType(type);return channel.setValue(p)&&g.writeCharacteristic(channel);
 }
 private void note(String s){log.append(s+"\n\n");}
 private void begin(){
  if(active)return;
  transfer.setVisibility(View.GONE);log.setText("OpenReflection 0.66 · Android "+Build.VERSION.SDK_INT+"\n\n");copy.setEnabled(true);
  if(nfc==null||!nfc.isEnabled()){progress.setText("Enable NFC and try again.");note("Enable NFC and try again.");return;}
  if(checkSelfPermission(BLUETOOTH_SCAN)!=PackageManager.PERMISSION_GRANTED||checkSelfPermission(BLUETOOTH_CONNECT)!=PackageManager.PERMISSION_GRANTED){
   requestPermissions(new String[]{BLUETOOTH_SCAN,BLUETOOTH_CONNECT},3);return;
  }
  if(bt==null||!bt.isEnabled()){progress.setText("Enable Bluetooth and try again.");note("Enable Bluetooth and try again.");return;}
  fastRequested=preferFast();fastLink=measuring=quickWrite=false;fastCount=checkedCount=0;
  busy(true);part=-1;message=null;progress.setText("Tap the NFC corner of your frame");pick.setEnabled(false);auth=false;probe=new Probe();init=new Init();reply=new Reply();frameId=null;channel=null;active=true;int token=++run;start.setText("Stop");
  note("1 / Hold the back of your phone against the NFC corner of the frame.");
  try{
   ui.removeCallbacks(releaseReader);
   if(readerGate!=null)readerGate.close();
   final TapGate gate=new TapGate();readerGate=gate;
   nfc.enableReaderMode(this,tag->{
    if(!gate.enter())return;
    byte[] result=null;int length=-1;
    try{
     Ndef tech=Ndef.get(tag);
     if(tech!=null){
      NdefMessage msg=tech.getCachedNdefMessage();
      if(msg==null){try{tech.connect();msg=tech.getNdefMessage();}finally{tech.close();}}
      if(msg!=null&&msg.getRecords().length>0){
       byte[] payload=msg.getRecords()[0].getPayload();length=payload.length;result=Identity.read(payload);
      }
     }
    }catch(Exception ignored){}
    if(!gate.complete(result!=null))return;
    final byte[] id=result;final int len=length;
    ui.post(()->{if(run!=token||scan!=null||link!=null)return;
     if(id==null){
      progress.setText("Lift the phone, then tap the frame again");
      note(len<0?"No readable NFC record. Waiting for another tap.":"Unrecognized NFC record. Waiting for another tap.");
      return;
     }
     // Keep foreground NFC ownership while BLE runs. The closed gate drops
     // all rediscoveries without opening the tag or starting another scan.
     confirmTap();
     try{listen(id,token);}catch(RuntimeException e){finishTest("Bluetooth unavailable. Check permissions.");}
    });
   },NfcAdapter.FLAG_READER_NFC_A|NfcAdapter.FLAG_READER_NFC_B|NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS,null);
   ui.postDelayed(()->{if(run==token&&scan==null&&link==null)finishTest("No valid NFC tap within 45 seconds.");},45000);
  }catch(RuntimeException e){finishTest("NFC reader unavailable.");}
 }
 public void onRequestPermissionsResult(int req,String[] names,int[] grants){
  super.onRequestPermissionsResult(req,names,grants);
  if(req==3){if(grants.length==2&&grants[0]==0&&grants[1]==0)begin();else progress.setText("Nearby devices permission is required.");}
 }
 private void confirmTap(){
  try{
   Vibrator motor=getSystemService(VibratorManager.class).getDefaultVibrator();
   if(motor.hasVibrator()){
    motor.vibrate(VibrationEffect.createOneShot(65,VibrationEffect.DEFAULT_AMPLITUDE));
    return;
   }
  }catch(RuntimeException unavailable){}
  try{phase.performHapticFeedback(HapticFeedbackConstants.CONFIRM);}catch(RuntimeException ignored){}
 }
 private void listen(byte[] id,int token){
  phase.setText("Connecting…");progress.setText("Move your phone away from the NFC corner");
  note("NFC identifier read. You can move the phone away.\n2 / Waiting for matching Bluetooth data…");
  scanner=bt.getBluetoothLeScanner();
  scan=new ScanCallback(){
   public void onScanFailed(int error){ui.post(()->{if(run==token&&scan==this)finishTest("Scan error "+error);});}
   public void onScanResult(int type,ScanResult result){
    ScanRecord rec=result.getScanRecord();
    if(rec==null||!result.isConnectable())return;
    android.util.SparseArray<byte[]> data=rec.getManufacturerSpecificData();
    if(data==null||data.size()==0||!Identity.matches(id,data.valueAt(0)))return;
    ui.post(()->{if(run!=token||scan!=this)return;
     extended=data.valueAt(0).length>6;frameId=id.clone();note("Manufacturer data length "+data.valueAt(0).length+" bytes.");stopScan();progress.setText("Keep your phone nearby");note("Frame matched.\n3 / Connecting and reading service descriptions…");
     try{link=result.getDevice().connectGatt(Main.this,false,callback,BluetoothDevice.TRANSPORT_LE);
      if(link==null){finishTest("Connection unavailable.");return;}
      ui.postDelayed(()->{if(run==token&&probe.phase==Probe.Phase.DISCOVERY)finishTest("GATT discovery timed out.");},15000);
     }catch(RuntimeException e){finishTest("Bluetooth connection unavailable.");}
    });
   }
  };
  scanner.startScan(Collections.emptyList(),new ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(),scan);
  ui.postDelayed(()->{if(run==token&&scan!=null)finishTest("No connectable advertisement matched within 15 seconds.");},15000);
 }
 private final BluetoothGattCallback callback=new BluetoothGattCallback(){
  public void onConnectionStateChange(BluetoothGatt g,int status,int state){
   ui.post(()->{if(g!=link)return;
    if(status!=0||state==BluetoothProfile.STATE_DISCONNECTED){finishTest("Disconnected during "+probe.phase+". GATT status "+status+". "+probe.summary());return;}
    if(state==BluetoothProfile.STATE_CONNECTED&&fastRequested){
     try{note("High priority requested: "+g.requestConnectionPriority(BluetoothGatt.CONNECTION_PRIORITY_HIGH));}
     catch(RuntimeException ignored){note("Using normal connection priority.");}
    }
    try{if(state==BluetoothProfile.STATE_CONNECTED&&!g.discoverServices())finishTest("Discovery could not start.");}
    catch(RuntimeException e){finishTest("Discovery unavailable.");}
   });
  }
  public void onServicesDiscovered(BluetoothGatt g,int status){
   ui.post(()->{
    if(g!=link||!probe.advance(Probe.Phase.DISCOVERY,Probe.Phase.MTU))return;
    if(status!=0){finishTest("Service discovery error "+status);return;}
    try{
     BluetoothGattService service=g.getService(SERVICE);
     channel=service==null?null:service.getCharacteristic(CHANNEL);
     if(channel==null){finishTest("E13 channel missing.");return;}
     int flags=channel.getProperties();
     note("E13 channel found. Properties 0x"+Integer.toHexString(flags));
     if((flags&BluetoothGattCharacteristic.PROPERTY_NOTIFY)==0){finishTest("Notifications unavailable.");return;}
     if(!g.requestMtu(517)){note("MTU request declined. Using default.");subscribe(g);}
     else timeout(g,Probe.Phase.MTU,"MTU request");
    }catch(RuntimeException e){finishTest("Channel setup failed.");}
   });
  }
  public void onMtuChanged(BluetoothGatt g,int mtu,int status){
   ui.post(()->{
    if(g!=link||probe.phase!=Probe.Phase.MTU)return;
    if(status==0&&mtu>=23&&mtu<=517)probe.mtu=mtu;
    else note("MTU status "+status+". Using default.");
    subscribe(g);
   });
  }
  public void onDescriptorWrite(BluetoothGatt g,BluetoothGattDescriptor d,int status){
   ui.post(()->{
    if(g!=link||!CCCD.equals(d.getUuid())||!CHANNEL.equals(d.getCharacteristic().getUuid())||probe.phase!=Probe.Phase.SUBSCRIBE)return;
    if(status!=0){finishTest("Notification descriptor rejected. GATT status "+status);return;}
    probe.advance(Probe.Phase.SUBSCRIBE,Probe.Phase.LISTEN);
    note("Notifications enabled.");
    startSession(g);
   });
  }
  public void onCharacteristicWrite(BluetoothGatt g,BluetoothGattCharacteristic c,int status){
   ui.post(()->{
    if(g!=link||!CHANNEL.equals(c.getUuid())||probe.phase!=Probe.Phase.LISTEN)return;
    if(status!=0){finishTest("Write failed. GATT status "+status);return;}
    if(part>=0&&part<Photo.count(image)){if(quickWrite)fastCount++;else checkedCount++;}
    if(part>=0&&!quickWrite&&part<Photo.count(image))showPercent(TransferProgress.percent(image.length,part,message.length,fragment,probe.limit()));
    if(part>=0&&fragment*(probe.limit()-1)<message.length){
     if(response!=null){finishTest("Early reply. "+response);return;}
     writeNext(g);return;
    }
    if(part<0)note("GATT write acknowledged.");ack=true;advanceSession(g);
   });
  }
  public void onCharacteristicChanged(BluetoothGatt g,BluetoothGattCharacteristic c,byte[] value){
   received(g,c,value);
  }
  public void onCharacteristicChanged(BluetoothGatt g,BluetoothGattCharacteristic c){
   received(g,c,c.getValue());
  }
 };
 private boolean ack,auth;
 private String response;
 private void advanceSession(BluetoothGatt g){
  if(response==null||!ack)return;
  if(part>=0){
   ui.removeCallbacks(stalled);
   if(!reply.success){finishTest("Transfer stopped. "+response.replace("Open authentication","Upload"));return;}
   if(part==Photo.count(image)){accepted=true;finishTest("Upload completion accepted. Check the frame for the new picture.");return;}
   part++;sendPart(g);return;
  }
  note(response);
  if(auth){
   if(!reply.success){finishTest("No upload. Open authentication was not confirmed.");return;}
   fastLink=fastRequested&&(channel.getProperties()&BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE)!=0;
   note((fastLink?"Fast":"Standard")+" transfer · "+image.length+" bytes");
   transferStarted=SystemClock.elapsedRealtime();measuring=true;
   part=0;sendPart(g);return;
  }
  if(!reply.eligible){finishTest("Open authentication skipped. "+probe.summary());return;}
  auth=true;reply=new Reply(true);init=new Init();startSession(g);
 }
 private Reply reply;
 private Init init;
 private byte[] frameId;
 private boolean extended;
 private void startSession(BluetoothGatt g){
  if((channel.getProperties()&BluetoothGattCharacteristic.PROPERTY_WRITE)==0){
   finishTest("Acknowledged writes unavailable.");return;
  }
  try{
   ack=false;response=null;
   byte[] request=auth?init.openRequest():init.begin(frameId,extended?java.time.LocalDateTime.now():null);
   note((auth?"Open authentication":extended?"Extended":"Basic")+" request · "+request.length+" bytes");
   boolean queued=write(g,request);
   if(!queued){finishTest("Android declined the write.");return;}
   note(auth?"6 / Open authentication queued once.":"5 / Session start queued once.");
   final Reply pending=reply;
   ui.postDelayed(()->{if(g==link&&reply==pending)finishTest((ack?"Reply timeout. ":"Write acknowledgement timeout. ")+probe.summary());},10000);
  }catch(RuntimeException e){finishTest("Session write unavailable.");}
 }
 private static final UUID SERVICE=UUID.fromString("ee8e0001-8a02-4918-919d-e974aebff0a9"),
 CHANNEL=UUID.fromString("ee8e0003-8a02-4918-919d-e974aebff0a9"),
 CCCD=UUID.fromString("00002902-0000-1000-8000-00805f9b34fb");
 private Probe probe=new Probe();
 private BluetoothGattCharacteristic channel;
 private void timeout(BluetoothGatt g,Probe.Phase phase,String what){
  ui.postDelayed(()->{if(link==g&&probe.phase==phase)finishTest(what+" timed out.");},10000);
 }
 private void received(BluetoothGatt g,BluetoothGattCharacteristic c,byte[] value){
  if(!CHANNEL.equals(c.getUuid())||value==null||value.length==0)return;
  final int length=value.length;
  final byte[] packet=value.clone();
  ui.post(()->{
   if(g!=link||probe.phase!=Probe.Phase.LISTEN)return;
   if(response!=null){finishTest("Additional reply before write confirmation.");return;}
   probe.received(length);
   String result=init.accept(packet[0],length);
   if(result==null||result.startsWith("Final")){
    String decoded=reply.add(packet);
    if(decoded!=null)result=(result==null?"":result+"\n")+decoded+"\n";
   }
   Arrays.fill(packet,(byte)0);
   if(result!=null){
    if(!result.startsWith("Final")){finishTest(result+" "+probe.summary());return;}
    if(part>=0)result=result.replace("Open authentication","Upload");response=result;advanceSession(g);
   }
  });
 }
 private void subscribe(BluetoothGatt g){
  if(!probe.advance(Probe.Phase.MTU,Probe.Phase.SUBSCRIBE))return;
  note("4 / MTU "+probe.mtu+" · ATT value ceiling "+probe.limit()+" bytes.");
  try{
   BluetoothGattDescriptor d=channel.getDescriptor(CCCD);
   if(d==null){finishTest("No notification descriptor.");return;}
   if(!g.setCharacteristicNotification(channel,true)){finishTest("Local notification setup failed.");return;}
   byte[] enable=BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE;
   boolean started;
   if(Build.VERSION.SDK_INT>=33)started=g.writeDescriptor(d,enable)==0;
   else started=d.setValue(enable)&&g.writeDescriptor(d);
   if(!started){finishTest("Could not start notification subscription.");return;}
   timeout(g,Probe.Phase.SUBSCRIBE,"Notification subscription");
  }catch(RuntimeException e){finishTest("Subscription unavailable.");}
 }
 private void stopScan(){ScanCallback old=scan;scan=null;if(old!=null)try{scanner.stopScan(old);}catch(RuntimeException ignored){}}
 private void finishTest(String message){
  if(measuring){
   long elapsed=SystemClock.elapsedRealtime()-transferStarted;
   if(accepted)note(Speed.stats(image.length,elapsed,fastCount,checkedCount));
   else{
    note("Stopped after "+elapsed+" ms. Fast writes: "+fastCount+". Checked: "+checkedCount+".");
    if((quickWrite||fastCount>0)&&!message.equals("Stopped.")&&!message.startsWith("Paused.")){
     preferFast(false);note("Fast mode turned off for the next attempt.");
    }
   }
   measuring=false;
  }
  if(reply!=null)reply.clear();if(frameId!=null)Arrays.fill(frameId,(byte)0);frameId=null;probe.phase=Probe.Phase.DONE;run++;active=false;ui.removeCallbacksAndMessages(null);stopScan();
  if(readerGate!=null){
   readerGate.close();
   if(accepted)ui.postDelayed(releaseReader,4000);
   else releaseReader.run();
  }
  BluetoothGatt g=link;link=null;
  if(g!=null){try{g.disconnect();}catch(RuntimeException ignored){}try{g.close();}catch(RuntimeException ignored){}}
  busy(false);note(message);
  if(accepted){
   if(prefs().getBoolean("keep",true)&&raster!=null){
    byte[] sent=raster;long time=System.currentTimeMillis();
    files.execute(()->{try{Studio.save(archive(),sent,time);}catch(Exception e){screen.post(()->toast("Sent, but could not save history"));}});
   }
   if("Calibration chart".equals(frozen))new Prompt().setTitle("Photograph the chart")
    .setMessage("Wait until the frame finishes refreshing. Use even light, turn off flash and include all four circular targets.")
    .setPositiveButton("Open camera",(d,i)->camera()).setNegativeButton("Later",null).show();
   showPercent(100);transfer.setVisibility(View.VISIBLE);progress.setText("Your frame is refreshing.");
   int token=run;
   ui.postDelayed(()->{if(run==token&&!active)transfer.setVisibility(View.GONE);},2200);
  }else progress.setText(TransferProgress.outcome(message));
  this.message=null;pick.setEnabled(true);start.setText(book==null?"Send":"Send page");
  if(accepted&&book!=null&&pageIndex+1<book.count()){
   toast("Page accepted · Preparing next page");page(pageIndex+1,false);
  }
 }
 protected void onPause(){
  if(stage!=null)stage.cancelTap();
  if(active)finishTest("Paused. Start again when ready.");
  ui.removeCallbacks(releaseReader);releaseReader.run();
  super.onPause();
 }
 void review(byte[] raw){
    paperOn=getIntent().getBooleanExtra("paperProof",false);
    raster=raw; image=new Photo().encode(raw); proof=detail=display(raw);
    frozen="Flutter preview"; showSend();
 }
 static int[] resize(State v,Bitmap input,Bitmap canvas,Canvas c){
    int[] p;
    if(v.lanczos){
     int iw=input.getWidth(),ih=input.getHeight();
     p=Quality.resize((int)v.width(input),(int)v.height(input),(y,row)->{
      switch(v.rot){
       case 90:input.getPixels(row,0,1,y,0,1,ih);break;
       case 180:input.getPixels(row,0,iw,0,ih-1-y,iw,1);break;
       case 270:input.getPixels(row,0,1,iw-1-y,0,1,ih);break;
       default:input.getPixels(row,0,iw,0,y,iw,1);
      }
      if(v.rot==90||v.rot==180)for(int i=0,j=row.length-1;i<j;i++,j--){
       int temp=row[i];row[i]=row[j];row[j]=temp;
      }
     },v.x,v.y,v.scale,v.flip);
    }else{
     v.paint(c,input);p=new int[1920000];canvas.getPixels(p,0,1200,0,0,1200,1600);
    }
    return p;
 }
 private byte[] process(State v,Bitmap input,int[] p,Bitmap canvas,Canvas c,int ticket){
    return process(v,input,p,canvas,c,ticket,()->revision,calibrated,paper,profiles);
 }
 static byte[] process(State v,Bitmap input,int[] p,Bitmap canvas,Canvas c,int ticket,java.util.function.IntSupplier current,boolean calibrated,int[] paper,Panel[] profiles){
    return process(v,input,p,canvas,c,ticket,current,calibrated,paper,profiles,null);
 }
 static byte[] process(State v,Bitmap input,int[] p,Bitmap canvas,Canvas c,int ticket,java.util.function.IntSupplier current,boolean calibrated,int[] paper,Panel[] profiles,PreviewCache cache){
    int width=FrameTools.width(p),height=p.length/width,stride=width/2;
    float w=v.width(input)*v.scale/2,h=v.height(input)*v.scale/2;
    Profile selected=v.pc?Profile.STANDARD:v.profile;
    // Camera response is encoded once in the selected LUT. Off uses reference inks.
    String key=cache==null?null:cache.key(v,false,null);
    if(cache!=null&&key.equals(cache.preparedKey)){
      cache.hit=true;p=cache.prepared.clone();
    }else{
    if(cache!=null)p=p.clone();
    for(int y=Math.max(0,Math.round(v.y-h));y<Math.min(height,Math.round(v.y+h));y++)
     for(int x=Math.max(0,Math.round(v.x-w));x<Math.min(width,Math.round(v.x+w));x++){
      int i=y*width+x;p[i]=Colour.tune(Render.adjust(Pixel.filter(Studio.correct(p[i],v.wr,v.wg,v.wb,v.lightCurve),v.filter),v.sat,v.contrast,v.bright),v.bands);
      if(v.mixer!=null)p[i]=HueMixer.apply(p[i],v.mixer);
     }
    if(ticket>=0&&ticket!=current.getAsInt())return null;
    Paper.tone(p,v,Studio.PAPER);
    selected.prepare(p,Math.max(0,Math.round(v.x-w)),Math.max(0,Math.round(v.y-h)),Math.min(width,Math.round(v.x+w)),Math.min(height,Math.round(v.y+h)),v.sharp,v.clarity);
    if(ticket>=0&&ticket!=current.getAsInt())return null;
    Texture.apply(p,v,Math.max(0,Math.round(v.x-w)),Math.max(0,Math.round(v.y-h)),Math.min(width,Math.round(v.x+w)),Math.min(height,Math.round(v.y+h)));
    if(cache!=null){cache.prepared=p.clone();cache.preparedKey=key;}
    }
    if(v.pc)v.preparePC(p,profiles);
    if(!v.marks.isEmpty()){
     canvas.setPixels(p,0,width,0,0,width,height);
     for(Mark m:v.marks)m.draw(c);
     canvas.getPixels(p,0,width,0,0,width,height);
    }
    matWhite(p,v.mat,width);
    if(canvas!=null)canvas.recycle();
    if(ticket>=0&&ticket!=current.getAsInt())return null;
    byte[] packed=v.pc?Render.raster(p,5,v.strength,v.edge):v.renderColor(p,profiles,Studio.PAPER);
    if(v.mat>0)for(int y=0;y<height;y++){
     if(y<v.mat||y>=height-v.mat)Arrays.fill(packed,y*stride,(y+1)*stride,(byte)17);
     else{Arrays.fill(packed,y*stride,y*stride+v.mat/2,(byte)17);Arrays.fill(packed,(y+1)*stride-v.mat/2,(y+1)*stride,(byte)17);}
    }
    return packed;
 }
 private final Handler screen=new Handler(Looper.getMainLooper());
 private final java.util.concurrent.ExecutorService files=java.util.concurrent.Executors.newSingleThreadExecutor();
 private SharedPreferences prefs(){return getSharedPreferences("Main",MODE_PRIVATE);}
 private java.io.File archive(){return new java.io.File(getFilesDir(),"sent");}
 private byte[] raster;
 private String frozen;
 private float divider=.5f;
 private volatile int[] paper;
 private volatile boolean paperOn;

 private void toast(String text){if(!isDestroyed()&&!isFinishing())Toast.makeText(this,text,Toast.LENGTH_SHORT).show();}
 private void readPaper(){
  advanced=prefs().getBoolean("advanced",false);
  calibrated=prefs().getBoolean("measured",false);
  paperOn=prefs().getBoolean("paperChosen",false)&&prefs().getBoolean("paper",false);
  int[] a=Arrays.copyOf(Studio.PAPER,calibrated&&prefs().getBoolean("mix51",false)?51:6);
  for(int i=0;i<a.length;i++)a[i]=prefs().getInt("ink"+i,a[i]);
  paper=a;
 }
 private Bitmap display(byte[] raw){
  Bitmap b=Bitmap.createBitmap(Studio.preview(raw,paperOn?paper:Photo.palette),1200,1600,Bitmap.Config.ARGB_8888);
  b.setHasMipMap(true);return b;
 }
 private void updatePaper(){
  readPaper();
  panel=null;
  work.execute(this::loadProfile);
  if(raster==null)return;
  if(saved!=null){refresh();return;}
  bookLock("Updating preview…");
  byte[] raw=raster;
  work.execute(()->{
   try{
    Bitmap b=display(raw);
    screen.post(()->{if(isDestroyed())return;proof=detail=b;bookUnlock();});
   }catch(OutOfMemoryError e){screen.post(()->{bookUnlock();toast("Preview memory unavailable");});}
  });
 }
 private String encodeLook(State s){return Look.encodeLook(s);}
 private void look(State s,String data){Look.restore(s,data,profiles);if(!advanced)s.basic();}
 private static final int PANEL_BG=0xff19191e,CELL=0xff27272e,HAIR=0xff39393f,RED=0xffff736b;
 private Glyph icon(String name,int color,int size){return new Glyph(name,color,dp(size));}
 private android.graphics.drawable.Drawable surface(int color,int radius){
  return new android.graphics.drawable.RippleDrawable(android.content.res.ColorStateList.valueOf(0x26ceacff),shape(color,radius),null);
 }
 private void symbol(Button b,String key,String label){
  b.setContentDescription(label);b.setText("");b.setPadding(dp(11),0,dp(11),0);
  b.setBackground(surface(CELL,22));b.setCompoundDrawables(icon(key,INK,22),null,null,null);
  LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(dp(44),dp(44));lp.setMargins(dp(3),0,dp(3),0);b.setLayoutParams(lp);
 }
 private void toggle(Switch s){
  s.setBackground(surface(CELL,15));s.setPadding(dp(14),0,dp(12),0);s.setSwitchPadding(dp(10));
  s.setThumbTintList(android.content.res.ColorStateList.valueOf(Color.WHITE));
  s.setTrackTintList(new android.content.res.ColorStateList(new int[][]{{android.R.attr.state_checked},{}},new int[]{ACC,0xff606069}));
 }
 private void section(LinearLayout list,String title){
  TextView t=line(list,title,13);t.setTextColor(MUTED);t.setPadding(dp(14),dp(18),0,dp(7));
  t.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));
 }
 private LinearLayout group(LinearLayout list){
  LinearLayout group=new LinearLayout(this);group.setOrientation(LinearLayout.VERTICAL);
  group.setBackground(shape(CELL,18));group.setClipToOutline(true);list.addView(group,-1,-2);return group;
 }
 private void rule(LinearLayout group,int inset){
  View v=new View(this);v.setBackgroundColor(HAIR);LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,Math.max(1,dp(1)/2));lp.leftMargin=dp(inset);group.addView(v,lp);
 }
 private TextView entry(LinearLayout group,String title,String glyph,Runnable action){
  if(group.getChildCount()>0)rule(group,52);
  TextView t=new TextView(this);t.setText(title);t.setTextColor(INK);t.setTextSize(16);t.setMinHeight(dp(52));
  t.setGravity(Gravity.CENTER_VERTICAL);t.setPadding(dp(15),dp(11),dp(14),dp(11));t.setCompoundDrawablePadding(dp(14));
  t.setCompoundDrawables(icon(glyph,ACC,22),null,icon("arrow",MUTED,16),null);
  t.setBackground(surface(Color.TRANSPARENT,0));t.setFocusable(true);t.setOnClickListener(v->action.run());
  group.addView(t,-1,-2);return t;
 }
 private void go(android.app.Dialog d,LinearLayout group,String title,String glyph,Runnable action){
  entry(group,title,glyph,()->{d.dismiss();action.run();});
 }
 private android.app.Dialog sheet(String title,LinearLayout list){
  android.app.Dialog d=new android.app.Dialog(this,android.R.style.Theme_Material_Dialog_NoActionBar);
  d.setCanceledOnTouchOutside(true);
  Window window=d.getWindow();window.setBackgroundDrawable(new android.graphics.drawable.ColorDrawable(Color.TRANSPARENT));
  window.setGravity(Gravity.BOTTOM|Gravity.CENTER_HORIZONTAL);window.setDimAmount(.58f);
  window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
  LinearLayout page=new LinearLayout(this);page.setOrientation(LinearLayout.VERTICAL);
  android.graphics.drawable.GradientDrawable panel=shape(PANEL_BG,0);float r=dp(28);
  panel.setCornerRadii(new float[]{r,r,r,r,0,0,0,0});page.setBackground(panel);page.setClipToOutline(true);
  page.setPadding(dp(16),dp(12),dp(16),dp(12));
  LinearLayout head=row(page);head.setPadding(dp(4),0,0,dp(8));
  TextView t=line(head,title,22);t.setTypeface(Typeface.DEFAULT_BOLD);t.setLetterSpacing(-.025f);
  t.setLayoutParams(new LinearLayout.LayoutParams(0,-2,1));
  symbol(chip(head,"Close",false,d::dismiss),"close","Close");
  list.setOrientation(LinearLayout.VERTICAL);list.setPadding(0,0,0,dp(12));
  ScrollView sc=new ScrollView(this);sc.setVerticalScrollBarEnabled(false);sc.addView(list,-1,-2);
  page.addView(sc,new LinearLayout.LayoutParams(-1,-2,1));
  d.setContentView(page);
  d.setOnShowListener(ignored->{
   Rect frame=new Rect();getWindow().getDecorView().getWindowVisibleDisplayFrame(frame);
   int max=Math.max(dp(230),(int)(frame.height()*.90f));
   int width=Math.min(frame.width(),dp(620));
   page.measure(View.MeasureSpec.makeMeasureSpec(width,View.MeasureSpec.EXACTLY),View.MeasureSpec.makeMeasureSpec(max,View.MeasureSpec.AT_MOST));
   boolean expandable=d==expanded||title.equals("Favourites")||title.equals("Sent photos")||java.util.Arrays.asList(Design.names).contains(title);
   window.setLayout(width,expandable?max:Math.min(max,Math.max(page.getMeasuredHeight(),Math.min(max,dp(260)))));
   page.setTranslationY(dp(26));page.setAlpha(.65f);page.animate().translationY(0).alpha(1).setDuration(190).start();
  });
  return d;
 }
 // Prompts share the same typography, controls and destructive-action colour.
 private final class Prompt {
  String title="",body,yes,no;View input;String[] items;
  DialogInterface.OnClickListener positive,negative,choice;
  Prompt setTitle(String s){title=s;return this;}
  Prompt setMessage(String s){body=s;return this;}
  Prompt setView(View v){input=v;return this;}
  Prompt setPositiveButton(String s,DialogInterface.OnClickListener fn){yes=s;positive=fn;return this;}
  Prompt setNegativeButton(String s,DialogInterface.OnClickListener fn){no=s;negative=fn;return this;}
  Prompt setItems(String[] names,DialogInterface.OnClickListener fn){items=names;choice=fn;return this;}
  void show(){
   if(items!=null){
    LinearLayout list=new LinearLayout(Main.this);android.app.Dialog d=sheet(title,list);LinearLayout g=group(list);
    for(int j=0;j<items.length;j++){
     int i=j;String label=items[i];String glyph=title.startsWith("Books")?"book":title.startsWith("Move")?"photo":"grid";
     TextView t=entry(g,label,glyph,()->{d.dismiss();choice.onClick(d,i);});
     if(label.startsWith("Forget"))t.setTextColor(RED);
    }
    d.show();return;
   }
   android.app.Dialog d=new android.app.Dialog(Main.this,android.R.style.Theme_Material_Dialog_NoActionBar);
   Window w=d.getWindow();w.setBackgroundDrawable(new android.graphics.drawable.ColorDrawable(Color.TRANSPARENT));w.setDimAmount(.6f);
   LinearLayout card=new LinearLayout(Main.this);card.setOrientation(LinearLayout.VERTICAL);
   card.setBackground(shape(0xff25252b,25));card.setClipToOutline(true);card.setPadding(0,dp(14),0,0);
   TextView h=line(card,title,19);h.setTypeface(Typeface.DEFAULT_BOLD);h.setGravity(Gravity.CENTER);h.setPadding(dp(16),dp(8),dp(16),dp(6));
   if(body!=null){
    TextView info=line(card,body,14);info.setTextColor(0xffdddddf);info.setGravity(Gravity.CENTER);
    info.setPadding(dp(21),0,dp(21),dp(10));info.setLineSpacing(dp(2),1);
   }
   if(input!=null){
    input.setBackground(shape(BG,12));input.setPadding(dp(12),dp(10),dp(12),dp(10));
    LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,-2);lp.setMargins(dp(16),dp(6),dp(16),dp(6));card.addView(input,lp);
    if(input instanceof EditText){EditText edit=(EditText)input;edit.setTextColor(INK);edit.setHintTextColor(MUTED);edit.setTextSize(16);}
   }
   card.addView(new Space(Main.this),1,dp(12));rule(card,0);LinearLayout buttons=row(card);
   if(no!=null){
    Button cancel=chip(buttons,no,false,()->{d.dismiss();if(negative!=null)negative.onClick(d,-2);});
    flexible(cancel,1);cancel.setBackground(surface(0,0));cancel.setTextColor(INK);
    View divider=new View(Main.this);divider.setBackgroundColor(HAIR);buttons.addView(divider,1,dp(50));
   }
   Button accept=chip(buttons,yes,false,()->{d.dismiss();if(positive!=null)positive.onClick(d,-1);});
   flexible(accept,1);accept.setBackground(surface(0,0));accept.setTypeface(Typeface.DEFAULT_BOLD);
   accept.setTextColor("Delete".equals(yes)?RED:ACC);
   d.setContentView(card);d.setCanceledOnTouchOutside(true);
   if(input!=null){input.requestFocus();w.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE);}
   d.show();w.setLayout(Math.min(dp(344),getResources().getDisplayMetrics().widthPixels-dp(36)),-2);
  }
 }
 private ImageView tile(LinearLayout list,String name,Runnable apply,Runnable remove){
  LinearLayout item=row(list);item.setPadding(dp(9),dp(9),dp(4),dp(9));item.setBackground(surface(CELL,18));((LinearLayout.LayoutParams)item.getLayoutParams()).bottomMargin=dp(8);
  ImageView thumb=new ImageView(this);thumb.setBackground(shape(SURFACE,12));thumb.setClipToOutline(true);thumb.setContentDescription(name);
  item.addView(thumb,dp(78),dp(104));TextView title=line(item,name,16);
  title.setPadding(dp(14),0,dp(4),0);title.setLayoutParams(new LinearLayout.LayoutParams(0,-2,1));
  item.setOnClickListener(v->apply.run());
  linkStyle(chip(item,"Delete",false,()->new Prompt().setTitle("Delete this item?")
   .setNegativeButton("Cancel",null).setPositiveButton("Delete",(d,i)->remove.run()).show())).setTextColor(0xffff6961);
  return thumb;
 }
 private void savePreset(android.app.Dialog parent){
  EditText name=new EditText(this);name.setHint("Preset name");name.setSingleLine();
  name.setFilters(new android.text.InputFilter[]{new android.text.InputFilter.LengthFilter(32)});
  new Prompt().setTitle("Save current look").setView(name)
   .setPositiveButton("Save",(dialog,i)->{
    String n=name.getText().toString().trim();
    if(n.isEmpty()||prefs().contains("look."+n)){toast("Enter a new, unique name");return;}
    prefs().edit().putString("look."+n,encodeLook(state)).apply();parent.dismiss();presets();
   }).setNegativeButton("Cancel",null).show();
 }
 private Bitmap smallPreview(byte[] bytes){
  int[] px=Render.small(Studio.preview(bytes,paperOn?paper:Photo.palette));
  return Bitmap.createBitmap(px,300,400,Bitmap.Config.ARGB_8888);
 }
 private void restoreDefault(){
  change(()->look(state,encodeLook(defaults())));
  toast(state.tablesOff?"Default · Tables OFF":panel==null?"Default · Frame table unavailable":"Default · Spectra 6 restored");
 }
 private void presets(){
  if(dirty||before==null){toast("Wait for the preview");return;}
  LinearLayout list=new LinearLayout(this);android.app.Dialog d=sheet("Presets",list);
  chip(row(list),"Restore Default",true,()->{d.dismiss();restoreDefault();});
  line(list,state.tablesOff?"Calibration is off. Choose a colour table to enable it.":"OpenInk uses local colour tables and optional camera measurements.",14).setTextColor(MUTED);
  chip(row(list),"＋ Save current look",false,()->savePreset(d));
  Switch remember=new Switch(this);toggle(remember);remember.setText("Start with last look");remember.setTextColor(INK);
  remember.setChecked(prefs().getBoolean("reuseLook37",false));
  remember.setOnCheckedChangeListener((b,on)->{
   SharedPreferences.Editor e=prefs().edit().putBoolean("reuseLook37",on);if(!on)e.remove("last");e.apply();
  });
  list.addView(remember,-1,dp(50));
  line(list,"Tap a look to apply it. Crop, text and drawings stay in place.",14).setTextColor(MUTED);

  Bitmap base=before,photo=source;State current=state.copy();
  java.util.concurrent.atomic.AtomicBoolean live=new java.util.concurrent.atomic.AtomicBoolean(true);
  d.setOnDismissListener(v->live.set(false));
  ArrayList<String> keys=new ArrayList<>();
  for(String key:prefs().getAll().keySet())if(key.startsWith("look."))keys.add(key);
  keys.sort((a,b)->{
   int pin=Boolean.compare(prefs().getBoolean("pin."+b,false),prefs().getBoolean("pin."+a,false));
   if(pin!=0)return pin;
   int count=Integer.compare(prefs().getInt("used."+b,0),prefs().getInt("used."+a,0));return count!=0?count:a.compareToIgnoreCase(b);
  });
  for(String key:keys){
   if(!key.startsWith("look."))continue;
   boolean pinned=prefs().getBoolean("pin."+key,false);String data=prefs().getString(key,null);
   ImageView thumb=tile(list,key.substring(5),()->{prefs().edit().putInt("used."+key,prefs().getInt("used."+key,0)+1).apply();d.dismiss();change(()->look(state,data));},
    ()->{prefs().edit().remove(key).remove("pin."+key).remove("used."+key).apply();d.dismiss();presets();});
   pinRow(thumb,pinned,()->{prefs().edit().putBoolean("pin."+key,!pinned).apply();d.dismiss();presets();});
   State v=current.copy();look(v,data);v.marks.clear();
   work.execute(()->{
    if(!live.get()||Thread.currentThread().isInterrupted())return;
    try{
     int[] p=new int[1920000];base.getPixels(p,0,1200,0,0,1200,1600);
     Bitmap canvas=Bitmap.createBitmap(1200,1600,Bitmap.Config.ARGB_8888);
     byte[] raw=process(v,photo,p,canvas,new Canvas(canvas),-1);
     Bitmap b=smallPreview(raw);
     screen.post(()->{if(live.get())thumb.setImageBitmap(b);});
    }catch(Exception|OutOfMemoryError e){screen.post(()->{if(live.get())thumb.setContentDescription("Preview unavailable");});}
   });
  }
  d.show();
 }
 private void sentPhotos(){gallery(false);}
 private void gallery(boolean pinned){
  LinearLayout list=new LinearLayout(this);android.app.Dialog d=sheet(pinned?"Favourites":"Sent photos",list);
  if(!pinned){
  Switch keep=new Switch(this);toggle(keep);keep.setText("Save accepted uploads");keep.setTextColor(INK);
  keep.setChecked(prefs().getBoolean("keep",true));keep.setOnCheckedChangeListener((v,on)->prefs().edit().putBoolean("keep",on).apply());
  list.addView(keep,-1,dp(48));line(list,"Up to 12 finished images on this phone. Tap to load for resending. Original photos are not saved.",14).setTextColor(MUTED);
  }else line(list,"Saved separately from your 12 most recent uploads.",14).setTextColor(MUTED);
  d.show();
  files.execute(()->{
   java.io.File[] entries=Studio.list(pinned?stars():archive());
   screen.post(()->{
    if(!d.isShowing()||isDestroyed())return;
    if(entries.length==0)line(list,pinned?"Select Save to Favourites on the Send screen.":"No saved uploads yet",16);
    else if(!pinned)linkStyle(chip(row(list),"Clear history",false,()->new Prompt()
     .setTitle("Delete all saved uploads?").setNegativeButton("Cancel",null)
     .setPositiveButton("Delete",(a,i)->{d.dismiss();files.execute(()->{
      boolean ok=true;for(java.io.File f:entries)ok&=f.delete();boolean success=ok;screen.post(()->toast(success?"History cleared":"Some images could not be deleted"));
     });}).show()));
    for(java.io.File f:entries){
     String title=java.text.DateFormat.getDateTimeInstance(java.text.DateFormat.MEDIUM,java.text.DateFormat.SHORT).format(new Date(f.lastModified()));
     ImageView thumb=tile(list,title,()->{d.dismiss();loadFinished(f);},()->{
      d.dismiss();files.execute(()->{boolean ok=f.delete();screen.post(()->{if(!ok)toast("Delete failed");if(!isDestroyed()&&!isFinishing()&&!active&&saved==null)gallery(pinned);});});
     });
     if(!pinned)pinRow(thumb,false,()->favourite(null,f));
     files.execute(()->{
      try{Bitmap b=smallPreview(Studio.read(f));screen.post(()->{if(d.isShowing())thumb.setImageBitmap(b);});}
      catch(Exception|OutOfMemoryError e){screen.post(()->thumb.setContentDescription("Unreadable image"));}
     });
    }
   });
  });
 }
 private void loadFinished(java.io.File file){
  if(active||loading)return;
  loading=true;start.setEnabled(false);pick.setEnabled(false);modify.setEnabled(false);copy.setEnabled(false);
  progress.setText("Preparing image…");
  work.execute(()->{
   try{
    byte[] raw=file==null?LabSheet.chart():Studio.read(file);
    Bitmap b=display(raw);byte[] encoded=new Photo().encode(raw);
    screen.post(()->{
     if(isDestroyed())return;
     loading=false;copy.setEnabled(true);source=before=null;proof=detail=b;raster=raw;image=encoded;
     frozen=file==null?"Calibration chart":"Saved upload";showSend();
    });
   }catch(Exception|OutOfMemoryError e){screen.post(()->{loading=false;copy.setEnabled(true);showSend();toast("Could not load image");});}
  });
 }
 private void camera(){
  android.net.Uri u=Capture.uri(this);
  try{
   Capture.file(this).delete();
   Intent i=new Intent(android.provider.MediaStore.ACTION_IMAGE_CAPTURE);
   i.putExtra(android.provider.MediaStore.EXTRA_OUTPUT,u);
   i.setClipData(ClipData.newRawUri("Calibration",u));
   i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION|Intent.FLAG_GRANT_WRITE_URI_PERMISSION);
   startActivityForResult(i,35);
  }catch(RuntimeException e){toast("Camera unavailable. Use Choose photo.");calibrate();}
 }
 private void calibrate(){
  LinearLayout list=new LinearLayout(this);android.app.Dialog d=sheet("Camera calibration",list);
  line(list,calibrated?(paper.length==51?"51 measured colours active":"6 measured colours active"):"Using default colours",17).setTextColor(ACC);
  line(list,"1   Load the new 51-colour grid with four circular targets. Older charts will not work. This replaces your current edit. Press Send and tap the frame to replace its picture.",16);
  flexible(chip(row(list),"Load chart",true,()->{d.dismiss();loadFinished(null);}),1);
  line(list,"2   Wait for the refresh. Fill the photo with the chart. Keep all four targets visible and avoid glare or flash.",16);
  flexible(chip(row(list),"Open camera",true,()->{d.dismiss();camera();}),1);
  flexible(chip(row(list),"Choose photo",false,()->{d.dismiss();startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*"),8);}),1);
  line(list,"3   The app finds the targets automatically after capture. Check the dots land inside the patches, then tap Apply. If alignment fails, choose 6 inks and tap the solid colours in the first row. This skips the mixture checks.",15).setTextColor(MUTED);
  chip(row(list),"Reset calibration",false,()->{SharedPreferences.Editor e=prefs().edit().remove("measured").remove("mix51");for(int k=0;k<51;k++)e.remove("ink"+k);e.apply();d.dismiss();thumbnails.evictAll();updatePaper();toast("Default colours restored");});
  d.show();
 }
 private void sampleChart(android.net.Uri uri){
  progress.setText("Locating chart targets…");
  loading=true;pick.setEnabled(false);modify.setEnabled(false);copy.setEnabled(false);start.setEnabled(false);
  work.execute(()->{
   try{
    Bitmap b=ImageDecoder.decodeBitmap(ImageDecoder.createSource(getContentResolver(),uri),(decoder,info,s)->{
     decoder.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);int w=info.getSize().getWidth(),h=info.getSize().getHeight();
     double f=Math.min(1,1500.0/Math.max(w,h));decoder.setTargetSize(Math.max(1,(int)(w*f)),Math.max(1,(int)(h*f)));
    });
    int w=b.getWidth(),h=b.getHeight();int[] pixels=new int[w*h];b.getPixels(pixels,0,w,0,0,w,h);
    Finder.Result found=Finder.find(pixels,w,h);
    screen.post(()->{if(isDestroyed())return;loading=false;copy.setEnabled(true);showSend();sampleDialog(b,pixels,found);});
   }catch(Exception|OutOfMemoryError e){screen.post(()->{loading=false;copy.setEnabled(true);showSend();toast("Could not open chart photo");});}finally{if(uri.equals(Capture.uri(this)))Capture.file(this).delete();}
  });
 }
 private void sampleDialog(Bitmap b,int[] pixels,Finder.Result found){
  android.app.Dialog d=new android.app.Dialog(this,android.R.style.Theme_Material_NoActionBar);
  LinearLayout page=new LinearLayout(this);page.setOrientation(LinearLayout.VERTICAL);page.setBackgroundColor(BG);
  page.setPadding(dp(12),dp(12),dp(12),dp(12));
  String[] prompts={"Tap centre of top-left target (black patch)","Tap top-right target (green patch)","Tap bottom-right target (red patch)","Tap bottom-left target"};
  TextView label=line(page,found==null?"Targets not found. Tap the four rings clockwise from top left or choose 6 inks.":found.message,15);
  float[] corners=found==null?new float[8]:found.corners.clone();
  int[] n={found==null?0:4};Finder.Result[] sample={found};
  boolean[] direct={false};int[] picked=new int[6];float[] taps=new float[12];
  ImageView photo=new ImageView(this){
   protected void onDraw(Canvas c){
    super.onDraw(c);Paint p=new Paint(1);p.setColor(ACC);p.setStrokeWidth(dp(2));
    if(sample[0]!=null){
     float[] centres=sample[0].points.clone();getImageMatrix().mapPoints(centres);
     for(int j=0;j<centres.length;j+=2){
      p.setColor(Color.BLACK);c.drawCircle(centres[j],centres[j+1],dp(3),p);
      p.setColor(Color.WHITE);c.drawCircle(centres[j],centres[j+1],dp(2),p);
     }
     p.setColor(ACC);
    }
    float[] pts=direct[0]?taps.clone():corners.clone();getImageMatrix().mapPoints(pts);
    for(int i=0;i<n[0];i++){
     c.drawCircle(pts[i*2],pts[i*2+1],dp(5),p);
     if(!direct[0]&&(i>0||n[0]==4)){int j=(i+3)%4;c.drawLine(pts[2*j],pts[2*j+1],pts[2*i],pts[2*i+1],p);}
    }
   }
  };
  b.setDensity(getResources().getDisplayMetrics().densityDpi);
  photo.setScaleType(ImageView.ScaleType.FIT_CENTER);photo.setImageBitmap(b);
  page.addView(photo,new LinearLayout.LayoutParams(-1,0,1));
  LinearLayout swatches=row(page);View[] blocks=new View[6];
  swatches.setBackground(shape(CELL,12));swatches.setClipToOutline(true);
  for(int i=0;i<6;i++){blocks[i]=new View(this);swatches.addView(blocks[i],new LinearLayout.LayoutParams(0,dp(36),1));}
  LinearLayout modes=row(page);modes.setGravity(Gravity.CENTER);
  LinearLayout actions=row(page);actions.setGravity(Gravity.CENTER);
  linkStyle(chip(actions,"Cancel",false,d::dismiss));
  Button apply=chip(actions,"Apply",true,()->{
   if(sample[0]==null||sample[0].colors.length<6)return;
   int[] colors=sample[0].colors;
   SharedPreferences.Editor e=prefs().edit().putBoolean("measured",true).putBoolean("mix51",colors.length==51);
   for(int k=0;k<51;k++){
    if(k<colors.length)e.putInt("ink"+k,colors[k]);else e.remove("ink"+k);
   }
   e.apply();d.dismiss();thumbnails.evictAll();updatePaper();toast(colors.length+" colours saved for future renders");
  });
  Runnable review=()->{
   Finder.Result result=sample[0];
   int count=result==null?0:result.colors.length;
   apply.setEnabled(count>=6);apply.setAlpha(count>=6?1f:.45f);
   apply.setText(count==0?"Apply":"Apply "+count);
   if(result!=null)label.setText(result.message);
   for(int i=0;i<6;i++)blocks[i].setBackgroundColor(count>=6?result.colors[i]:direct[0]&&i<n[0]?picked[i]:BG);
   photo.invalidate();
  };
  review.run();
  chip(actions,"Retake",false,()->{d.dismiss();camera();});
  chip(modes,"6 inks",false,()->{direct[0]=true;n[0]=0;sample[0]=null;review.run();label.setText("Tap the black square in the first row (1/6). Ignore the rings.");});
  chip(modes,"4 rings",false,()->{direct[0]=false;n[0]=0;sample[0]=null;review.run();label.setText(prompts[0]);});
  chip(modes,"Undo",false,()->{
   if(n[0]>0)n[0]--;
   sample[0]=null;review.run();
   label.setText(direct[0]?"Tap the "+Recovery.names[n[0]]+" square ("+(n[0]+1)+"/6)":prompts[n[0]]);
  });
  for(LinearLayout bar:new LinearLayout[]{modes,actions})for(int i=0;i<bar.getChildCount();i++)flexible((Button)bar.getChildAt(i),1);
  photo.setOnTouchListener((v,event)->{
   if(event.getActionMasked()!=MotionEvent.ACTION_UP||n[0]>=(direct[0]?6:4))return true;
   Matrix inv=new Matrix();if(!photo.getImageMatrix().invert(inv))return true;
   float[] pt={event.getX(),event.getY()};inv.mapPoints(pt);
   if(pt[0]<0||pt[1]<0||pt[0]>=b.getWidth()||pt[1]>=b.getHeight())return true;
   if(direct[0]){
    int index=n[0]++;
    picked[index]=Recovery.spot(pixels,b.getWidth(),b.getHeight(),pt[0],pt[1]);
    System.arraycopy(pt,0,taps,index*2,2);
    if(n[0]<6)label.setText("Tap the "+Recovery.names[n[0]]+" square in the first row ("+(n[0]+1)+"/6)");
    else sample[0]=new Finder.Result(new float[8],taps,picked);
    review.run();return true;
   }
   System.arraycopy(pt,0,corners,n[0]++*2,2);photo.invalidate();
   if(n[0]<4){label.setText(prompts[n[0]]);return true;}
   sample[0]=Finder.align(pixels,b.getWidth(),b.getHeight(),corners);
   if(sample[0]==null)label.setText("The sample grid falls outside the photo. Try 6 inks or tap the rings again.");
   else System.arraycopy(sample[0].corners,0,corners,0,8);
   review.run();
   return true;
  });
  d.setContentView(page);d.show();
 }
 private Book book;
 private Book.Style style;
 private int pageIndex;
 private LinearLayout navigation;
 private Button books,previousPage,nextPage,pageNumber,pageStyle;
 private Snapshot prior;
 private boolean pageReady;
 private void chooseBook(){
  Intent pickBook=new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*");
  pickBook.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION|Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION);
  startActivityForResult(pickBook,9);
 }
 private void booksMenu(){
  if(loading||active)return;
  if(book!=null){closeBook();return;}
  String recent=prefs().getString("recentBook",null);
  if(recent==null){chooseBook();return;}
  new Prompt().setTitle("Books and documents")
   .setItems(new String[]{"Continue reading","Open EPUB, PDF or CBZ","Forget recent book"},(d,i)->{
    if(i==0)openBook(android.net.Uri.parse(recent));
    if(i==1)chooseBook();
    if(i==2){
     prefs().edit().remove("recentBook").apply();
     try{getContentResolver().releasePersistableUriPermission(android.net.Uri.parse(recent),Intent.FLAG_GRANT_READ_URI_PERMISSION);}catch(Exception ignored){}
    }
   }).show();
 }
 private void bookNav(){
  navigation=row(sendPage);navigation.setGravity(Gravity.CENTER);
  previousPage=chip(navigation,"‹",false,()->page(pageIndex-1,false));
  nextPage=chip(navigation,"›",false,()->page(pageIndex+1,false));
  previousPage.setContentDescription("Previous page");nextPage.setContentDescription("Next page");
  pageNumber=chip(navigation,"Page",false,this::jump);
  pageNumber.setPadding(0,0,0,0);pageNumber.setSingleLine();
  pageNumber.setLayoutParams(new LinearLayout.LayoutParams(0,dp(44),1));
  pageStyle=chip(navigation,"Aa",false,this::pageOptions);pageStyle.setContentDescription("Reading settings");
  navigation.setVisibility(View.GONE);
 }
 private void jump(){
  if(book==null||loading)return;
  EditText box=new EditText(this);box.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
  box.setHint("1 – "+book.count());
  new Prompt().setTitle("Go to page").setView(box)
   .setPositiveButton("Go",(d,i)->{try{
    int n=Integer.parseInt(box.getText().toString());if(n<1||n>book.count())throw new NumberFormatException();page(n-1,false);
   }catch(NumberFormatException e){toast("Enter a page within this book");}}).setNegativeButton("Cancel",null).show();
 }
 private void bookLock(String label){
  loading=true;progress.setText(label);transfer.setVisibility(View.GONE);
  for(Button b:new Button[]{books,pick,copy,modify,start,nextPage,previousPage,pageNumber,pageStyle})b.setEnabled(false);
 }
 private void bookUnlock(){
  loading=false;
  for(Button b:new Button[]{books,copy,pageNumber,pageStyle})b.setEnabled(true);
  showSend();
 }
 private void openBook(android.net.Uri uri){
  if(active||loading||book!=null)return;
  bookLock("Opening book…");
  work.execute(()->{
   Book opened=null;
   try(java.io.InputStream in=getContentResolver().openInputStream(uri)){
    if(in==null)throw new java.io.IOException();
    byte[] hash=java.security.MessageDigest.getInstance("SHA-256").digest(uri.toString().getBytes("UTF-8"));
    String k="reading."+android.util.Base64.encodeToString(hash,android.util.Base64.NO_WRAP);
    opened=new Book(getCacheDir(),in,k);
    if(panel==null)loadProfile();
    Book.Style s=new Book.Style();SharedPreferences pref=prefs();
    s.margin=pref.getInt(k+"m",opened.text()?56:0);s.size=pref.getInt(k+"s",46);
    s.leading=pref.getInt(k+"l",115);s.font=pref.getInt(k+"f",0);
    s.mono=pref.getBoolean(k+"b",!opened.type().equals("Comic"));s.manga=pref.getBoolean(k+"manga",false);
    int index=opened.paginate(s,pref.getInt(k,0));
    Book loaded=opened;
    screen.post(()->{
     if(isDestroyed()||isFinishing()){loaded.close();return;}
     try{
      getContentResolver().takePersistableUriPermission(uri,Intent.FLAG_GRANT_READ_URI_PERMISSION);
      String last=prefs().getString("recentBook",null);
      prefs().edit().putString("recentBook",uri.toString()).apply();
      if(last!=null&&!uri.toString().equals(last))getContentResolver().releasePersistableUriPermission(android.net.Uri.parse(last),Intent.FLAG_GRANT_READ_URI_PERMISSION);
     }catch(Exception ignored){}
     prior=new Snapshot();book=loaded;style=s;pageIndex=index;loading=false;page(index,false);
    });
   }catch(Exception|OutOfMemoryError e){
    if(opened!=null)opened.close();
    screen.post(()->{if(!isDestroyed()){bookUnlock();progress.setText("Couldn’t open book. Choose an accessible EPUB, PDF or CBZ up to 256 MiB.");}});
   }
  });
 }
 private void closeBook(){
  if(book==null||active||loading)return;
  Book closing=book;book=null;work.execute(closing::close);boolean redraw=prior.paperMode!=paperOn;prior.restore();prior=null;bookUnlock();if(redraw)updatePaper();
 }
 private void page(int target,boolean reflow){
  if(loading||active||book==null||target<0||target>=book.count())return;
  Book doc=book;Book.Style layout=style.copy();bookLock("Preparing page "+(target+1)+"…");
  work.execute(()->{
   int at=target;
   try{
    if(reflow)at=doc.paginate(layout,target);
    int index=at;
    byte[] raw=doc.render(index,layout,prefs().getBoolean("officialOff",false)?null:panel);Bitmap b=display(raw);byte[] encoded=new Photo().encode(raw);
    screen.post(()->{
     if(isDestroyed()||doc!=book)return;
     pageIndex=index;pageReady=true;frozen=doc.type()+" · Page "+(index+1)+(layout.manga?" · Manga":"");
     raster=raw;proof=detail=b;image=encoded;before=source=null;
     String k=doc.key;
     prefs().edit().putInt(k,index).putInt(k+"m",layout.margin).putInt(k+"s",layout.size)
      .putInt(k+"l",layout.leading).putInt(k+"f",layout.font).putBoolean(k+"b",layout.mono).putBoolean(k+"manga",layout.manga).apply();
     bookUnlock();
    });
   }catch(Exception|OutOfMemoryError e){
    int failed=at;
    screen.post(()->{if(!isDestroyed()&&doc==book){
     pageIndex=failed;pageReady=false;proof=detail=before=source=null;image=raster=null;frozen="Unreadable page";
     bookUnlock();progress.setText("Page unavailable. Skip it or close the book.");
    }});
   }
  });
 }
 private SeekBar readingSlider(LinearLayout box,String name,int min,int max,int initial){
  TextView label=line(box,name+"   "+initial,15);
  SeekBar bar=new SeekBar(this);bar.setMax(max-min);bar.setProgress(initial-min);bar.setContentDescription(name);box.addView(bar,-1,dp(44));
  bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
   public void onStartTrackingTouch(SeekBar b){}public void onStopTrackingTouch(SeekBar b){}
   public void onProgressChanged(SeekBar b,int n,boolean user){label.setText(name+"   "+(n+min));}
  });return bar;
 }
 private void pageOptions(){
  if(loading||book==null)return;
  LinearLayout list=new LinearLayout(this);android.app.Dialog d=sheet("Reading settings",list);
  Book.Style s=style.copy();boolean text=book.text();
  if(text){
   LinearLayout r=strip(list);String[] titles={"Serif","Sans","Mono"};
   for(int i=0;i<3;i++){
    int n=i;chip(r,titles[i],s.font==n,()->{
     s.font=n;
     for(int j=0;j<3;j++){Button b=(Button)r.getChildAt(j);b.setBackground(surface(n==j?ACC:CELL,22));b.setTextColor(n==j?BG:INK);}
    });
   }
  }else line(list,"Fixed pages keep their original typography.",14).setTextColor(MUTED);
  SeekBar size=text?readingSlider(list,"Font size",24,88,s.size):null;
  SeekBar space=text?readingSlider(list,"Line spacing (%)",100,180,s.leading):null;
  SeekBar margins=readingSlider(list,"Margins (px)",0,180,s.margin);
  line(list,"Page rendering",15);
  LinearLayout modes=strip(list);
  String[] choices={"Colour","Text","Manga"};
  for(int j=0;j<3;j++){
   int selected=j;
   chip(modes,choices[j],j==(s.manga?2:s.mono?1:0),()->{
    s.manga=selected==2;s.mono=selected==1;
    for(int i=0;i<3;i++){Button b=(Button)modes.getChildAt(i);b.setBackground(surface(i==selected?ACC:CELL,22));b.setTextColor(i==selected?BG:INK);}
   });
  }
  chip(row(list),"Apply",true,()->{
   if(text){s.size=24+size.getProgress();s.leading=100+space.getProgress();}
   s.margin=margins.getProgress();style=s;d.dismiss();page(pageIndex,true);
  });d.show();
 }
 private void smartFrame(){
  if(source==null)return;
  Bitmap tiny=Bitmap.createBitmap(120,160,Bitmap.Config.ARGB_8888);
  Canvas c=new Canvas(tiny);c.drawColor(Color.WHITE);
  c.translate(60,80);c.scale((state.flip?-120:120)/state.width(source),160/state.height(source));c.rotate(state.rot);
  c.drawBitmap(source,null,new RectF(-source.getWidth()/2f,-source.getHeight()/2f,source.getWidth()/2f,source.getHeight()/2f),new Paint(Paint.FILTER_BITMAP_FLAG));
  int[] px=new int[19200];tiny.getPixels(px,0,120,0,0,120,160);tiny.recycle();
  change(()->{
   state.align(source,true);
   float w=state.width(source)*state.scale,h=state.height(source)*state.scale;
   float x=FrameTools.focus(px,120,160,(1200-2*state.mat)/w,true);
   float y=FrameTools.focus(px,120,160,(1600-2*state.mat)/h,false);
   state.x=FrameTools.snap(600+(.5f-x)*w,w,1200,state.mat);
   state.y=FrameTools.snap(800+(.5f-y)*h,h,1600,state.mat);
  });
 }
 private void backdrop(int kind){
  if(kind==0){change(()->{state.backdrop=0;state.wall=null;});return;}
  Bitmap b=wallpaper(kind);change(()->{state.backdrop=kind;state.wall=b;state.align(source,false);});
 }
 private Bitmap wallpaper(int kind){
  Bitmap reduced=Bitmap.createBitmap(60,80,Bitmap.Config.ARGB_8888);Canvas c=new Canvas(reduced);
  State v=state.copy();v.wall=null;v.mat=0;v.align(source,true);c.scale(.05f,.05f);v.paint(c,source);
  int[] p=new int[4800];reduced.getPixels(p,0,60,0,0,60,80);
  if(kind==1)Arrays.fill(p,FrameTools.mean(p));else FrameTools.blur(p,60,80);
  reduced.setPixels(p,0,60,0,0,60,80);
  return reduced;
 }
 private void frameExtras(LinearLayout r){
  chip(r,"Smart crop",false,this::smartFrame);
  chip(r,"White",state.backdrop==0,()->backdrop(0));
  chip(r,"Match",state.backdrop==1,()->backdrop(1));
  chip(r,"Blur",state.backdrop==2,()->backdrop(2));
  chip(r,"Grid",state.grid,()->change(()->state.grid=!state.grid));
  chip(r,"Snap",state.snap,()->change(()->state.snap=!state.snap));
 }
 private void matControls(){
  LinearLayout r=strip(options);
  line(r,"  Mat   ",13).setTextColor(MUTED);
  for(int m:new int[]{0,24,48,80,120,160})chip(r,m==0?"None":m+" px",state.mat==m,()->change(()->{
   float old=state.fit(source,false),zoom=state.scale/old;
   state.mat=m;
   float next=state.fit(source,false)*zoom;
   state.x=FrameTools.snap(600+(state.x-600)*next/state.scale,state.width(source)*next,1200,m);
   state.y=FrameTools.snap(800+(state.y-800)*next/state.scale,state.height(source)*next,1600,m);
   state.scale=next;
  }));
 }
 private void finishFrame(int[] p,State s,Bitmap input){
  if(s.mat==0&&s.wall==null)return;
  float hw=s.width(input)*s.scale/2,hh=s.height(input)*s.scale/2;
  int[] bg=null;
  if(s.wall!=null){
   Bitmap full=Bitmap.createScaledBitmap(s.wall,1200,1600,true);
   bg=new int[p.length];full.getPixels(bg,0,1200,0,0,1200,1600);full.recycle();
  }
  for(int y=0;y<1600;y++)for(int x=0;x<1200;x++){
   int i=y*1200+x;
   if(x<s.mat||x>=1200-s.mat||y<s.mat||y>=1600-s.mat)p[i]=Color.WHITE;
   else if(bg!=null&&(x+.5f<s.x-hw||x+.5f>=s.x+hw||y+.5f<s.y-hh||y+.5f>=s.y+hh))p[i]=bg[i];
  }
 }
 private static void matWhite(int[] p,int m,int width){
  if(m<=0)return;
  int h=p.length/width;
  for(int y=0;y<h;y++){
   if(y<m||y>=h-m)Arrays.fill(p,y*width,(y+1)*width,Color.WHITE);
   else{Arrays.fill(p,y*width,y*width+m,Color.WHITE);Arrays.fill(p,(y+1)*width-m,(y+1)*width,Color.WHITE);}
  }
 }
 private final android.util.LruCache<String,Bitmap> thumbnails=new android.util.LruCache<>(64);
 private final java.util.concurrent.ExecutorService miniWorker=java.util.concurrent.Executors.newSingleThreadExecutor();
 private volatile int generation;
 private Bitmap instant;

 private final class Tray extends LinearLayout {
  float downX,downY;
  Tray(){super(Main.this);}
  @Override public boolean dispatchTouchEvent(MotionEvent e){
   if(e.getActionMasked()==MotionEvent.ACTION_DOWN){downX=e.getX();downY=e.getY();}
   if(e.getActionMasked()==MotionEvent.ACTION_MOVE&&downY-e.getY()>dp(26)&&downY-e.getY()>Math.abs(e.getX()-downX)*1.6f){
    MotionEvent cancel=MotionEvent.obtain(e);cancel.setAction(MotionEvent.ACTION_CANCEL);
    super.dispatchTouchEvent(cancel);cancel.recycle();downY=-10000;
    expandOptions();return true;
   }
   return super.dispatchTouchEvent(e);
  }
 }
 private android.app.Dialog expanded;
 private void expandOptions(){
  stage.cancelTap();
  if(expanded!=null||source==null||saved==null)return;
  ArrayList<View> items=new ArrayList<>();
  for(int i=0;i<options.getChildCount();i++){
   View child=options.getChildAt(i);
   if(!(child instanceof HorizontalScrollView))continue;
   ViewGroup strip=(ViewGroup)((HorizontalScrollView)child).getChildAt(0);
   for(int j=0;j<strip.getChildCount();j++){
    View item=strip.getChildAt(j);
    if(item instanceof Button&&((Button)item).getText().toString().trim().matches("✓?"))continue;
    if(item.isClickable())items.add(item);
   }
  }
  if(items.isEmpty()){allTools();return;}
  LinearLayout list=new LinearLayout(this);
  android.app.Dialog d=sheet(names[tab],list);expanded=d;
  ArrayList<ImageView> bound=new ArrayList<>();
  android.content.res.Configuration cfg=getResources().getConfiguration();
  boolean library=tab==1||tab==4||tab==2||tab==5||tab==EditorTabs.TEXTURE;
  int columns=library?StudioNav.columns(cfg.screenWidthDp,cfg.fontScale):cfg.screenWidthDp<340||cfg.fontScale>1.2?1:2;
  ArrayList<View> tiles=new ArrayList<>();
  ArrayList<String> titles=new ArrayList<>(),keywords=new ArrayList<>();
  for(int i=0;i<items.size();i++){
   View item=items.get(i);
   boolean selected=item.isSelected();
   String name=item instanceof Button?((Button)item).getText().toString():item.getContentDescription().toString();

   LinearLayout tile=new LinearLayout(this);tile.setOrientation(LinearLayout.VERTICAL);int inset=dp(columns==3?5:9);tile.setPadding(inset,inset,inset,dp(8));
   android.graphics.drawable.GradientDrawable bg=shape(selected?0xff352944:CELL,18);
   bg.setStroke(dp(selected?2:1),selected?ACC:HAIR);tile.setBackground(bg);
   LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(0,-1,1);lp.setMargins(dp(4),dp(4),dp(4),dp(5));tile.setLayoutParams(lp);tiles.add(tile);titles.add(name);
   if(item instanceof LinearLayout){
    ImageView originalIcon=(ImageView)((LinearLayout)item).getChildAt(0);
    ImageView large=new ImageView(this);large.setScaleType(ImageView.ScaleType.FIT_CENTER);
    large.setBackground(shape(BG,12));large.setClipToOutline(true);
    large.setImageDrawable(originalIcon.getDrawable()==null?null:originalIcon.getDrawable().getConstantState()==null?null:originalIcon.getDrawable().getConstantState().newDrawable(getResources()));
    tile.addView(large,-1,dp(Math.min(180,(Math.min(620,cfg.screenWidthDp)-36)/columns*4/3)));originalIcon.setTag(large);bound.add(originalIcon);
   }
   TextView title=line(tile,(selected?"✓  ":"")+name,17);title.setTextColor(selected?ACC:INK);title.setTypeface(Typeface.DEFAULT_BOLD);
   if(library){title.setGravity(Gravity.CENTER);title.setLayoutParams(new LinearLayout.LayoutParams(-1,scaled(56)));title.setPadding(0,dp(2),0,0);fitLabel(title,3,15);}
   String desc=item.isEnabled()?OptionGuide.description(tab,name):"Preparing calibration…";
   if(!desc.isEmpty()&&(!library||columns<3||!item.isEnabled())){TextView note=line(tile,desc,15);note.setPadding(0,0,0,0);}
   keywords.add(Picker.clean(name+" "+desc+" "+Picker.group(tab,name)));
   tile.setContentDescription(name+". "+desc);tile.setSelected(selected);tile.setFocusable(true);
   tile.setOnClickListener(v->{d.dismiss();item.performClick();});
   tile.setEnabled(item.isEnabled());if(!item.isEnabled())tile.setAlpha(.66f);
  }
  LinearLayout grid=new LinearLayout(this);grid.setOrientation(LinearLayout.VERTICAL);
  EditText search=new EditText(this);
  String[] filter={"All"};
  final int currentTab=tab;
  class Browser {
   String key(int i){return ChoiceOrder.pinKey(currentTab,titles.get(i));}
   boolean pinned(int i){return prefs().getBoolean(key(i),false);}
   void show(){
    grid.removeAllViews();
    LinearLayout pair=null;
    int count=0;
    for(int pass=0;pass<2;pass++)for(int i=0;i<tiles.size();i++){
     boolean pin=library&&pinned(i);
     if(pin!=(pass==0))continue;
     String category=Picker.group(currentTab,titles.get(i));
     if(!filter[0].equals("All")&&!filter[0].equals(category))continue;
     if(!Picker.match(keywords.get(i),search.getText().toString()))continue;
     View tile=tiles.get(i);
     if(tile.getParent()!=null)((ViewGroup)tile.getParent()).removeView(tile);
     if(count++%columns==0){pair=row(grid);pair.setGravity(Gravity.TOP);pair.setBaselineAligned(false);}
     pair.addView(tile);
     if(library){
      TextView label=(TextView)((ViewGroup)tile).getChildAt(items.get(i) instanceof LinearLayout?1:0);
      label.setText((tile.isSelected()?"✓  ":"")+(pin?"★  ":"")+titles.get(i));
     }
    }
    if(count==0)line(grid,"No matches. Try another name or category.",16);
    else if(count%columns!=0)for(int j=count%columns;j<columns;j++)pair.addView(new Space(Main.this),new LinearLayout.LayoutParams(0,1,1));
    if(list.getParent() instanceof ScrollView)((ScrollView)list.getParent()).scrollTo(0,0);
   }
  }
  Browser browser=new Browser();
  if(library){
   search.setSingleLine();search.setHint("Search "+names[tab].toLowerCase(Locale.ROOT));search.setTextColor(INK);
   search.setHintTextColor(MUTED);search.setTextSize(16);search.setPadding(dp(14),0,dp(14),0);
   search.setBackground(surface(CELL,14));search.setImeOptions(android.view.inputmethod.EditorInfo.IME_ACTION_DONE);
   LinearLayout fixed=new LinearLayout(this);fixed.setOrientation(LinearLayout.VERTICAL);
   fixed.setFocusableInTouchMode(true);fixed.addView(search,-1,dp(44));
   ScrollView sc=(ScrollView)list.getParent();
   LinearLayout page=(LinearLayout)sc.getParent();
   page.addView(fixed,page.indexOfChild(sc),new LinearLayout.LayoutParams(-1,-2));
   fixed.requestFocus();
   if(tab==1||tab==4){
    LinearLayout chips=strip(fixed);
    LinkedHashSet<String> groups=new LinkedHashSet<>();groups.add("All");
    for(String title:titles)groups.add(Picker.group(tab,title));
    for(String category:groups)chip(chips,category,category.equals("All"),()->{
     filter[0]=category;
     for(int j=0;j<chips.getChildCount();j++){
      Button button=(Button)chips.getChildAt(j);boolean on=category.contentEquals(button.getText());
      button.setSelected(on);button.setBackground(surface(on?ACC:CELL,22));button.setTextColor(on?BG:INK);
     }
     browser.show();
    });
   }
   line(list,"Hold a choice to pin it at the top or unpin it.",13).setTextColor(MUTED);
   for(int i=0;i<tiles.size();i++){
    int index=i;
    tiles.get(i).setOnLongClickListener(v->{
     boolean pin=!browser.pinned(index);
     prefs().edit().putBoolean(browser.key(index),pin).apply();
     browser.show();toast(pin?"Pinned":"Unpinned");return true;
    });
   }
   search.addTextChangedListener(new android.text.TextWatcher(){
    public void beforeTextChanged(CharSequence t,int start,int count,int after){}
    public void onTextChanged(CharSequence t,int start,int before,int count){}
    public void afterTextChanged(android.text.Editable t){browser.show();}
   });
  }
  list.addView(grid,-1,-2);browser.show();
  d.setOnDismissListener(x->{for(ImageView iv:bound)iv.setTag(null);expanded=null;});
  d.show();
 }
 private void thumbnails(){
  final int batch=generation;
  boolean second=tab==4||tab==EditorTabs.TEXTURE||tab==2&&state.pc;
  HorizontalScrollView scroll=new HorizontalScrollView(this);scroll.setHorizontalScrollBarEnabled(false);scroll.setFillViewport(true);
  LinearLayout cards=new LinearLayout(this);cards.setGravity(Gravity.CENTER);
  scroll.addView(cards,-2,-1);options.addView(scroll,-1,dp(second?52:102)+scaled(46));
  Bitmap crop=Bitmap.createBitmap(120,160,Bitmap.Config.ARGB_8888);
  Canvas c=new Canvas(crop);c.scale(.1f,.1f);state.paint(c,source);
  int[] px=new int[19200];crop.getPixels(px,0,120,0,0,120,160);
  String group=Arrays.hashCode(px)+":"+paperOn+":"+Arrays.hashCode(paper)+":";
  if(tab==EditorTabs.TEXTURE){
   for(int i=0;i<Texture.names.length;i++){
    State opt=state.copy();opt.texture=i;
    card(cards,Texture.names[i],opt,state.texture==i,batch,group,px,crop,second);
   }
   if(state.texture!=0)slider("Texture strength",state.textureAmount,0,100,v->state.textureAmount=v);
   else line(options,"Choose a texture to adjust its strength",14).setGravity(Gravity.CENTER);
  }else if(tab==5){
   for(int i=-1;i<profiles.length;i++){
    State opt=state.copy();opt.selectTable(i);
    boolean available=i<0||profiles[i]!=null;
    card(cards,i<0?"OFF":SpectraLooks.label(i,profiles),opt,state.calibration==i,batch,group,px,crop,second);
    View item=cards.getChildAt(cards.getChildCount()-1);
    item.setEnabled(available);if(!available)item.setAlpha(.55f);
   }
  }else if(tab==1){
   State neutral=state.copy();
   look(neutral,encodeLook(defaults()));
   boolean original=isDefault(state);
   card(cards,"Default",neutral,original,batch,group,px,crop,second,true);
   for(Profile profile:Profile.values()){
    State opt=state.copy();opt.pc=false;opt.profile=profile;if(profile==Profile.KUWAHARA||profile==Profile.ORCHID){opt.auto=true;opt.mode=0;opt.strength=100;}if(profile.full())opt.strength=85;if(profile.full()||profile==Profile.ORCHID){opt.auto=true;opt.mode=0;}if(profile==Profile.MANGA&&(PrintDither.triple(opt.mode)||opt.mode==Tetrahedral.MODE))opt.mode=PrintDither.HALF;if(opt.mode==Look.BASE)opt.mode=0;
    card(cards,profile.title,opt,!original&&!state.pc&&state.profile==profile&&!(state.baselineMode()&&profile==Profile.STANDARD),batch,group,px,crop,second);
   }
  }else if(tab==2){
   for(int n=-1;n<Pixel.filters.length;n++){
    State opt=state.copy();opt.pc=n<0;opt.filter=Math.max(n,0);
    card(cards,n<0?"PC-98":Pixel.filters[n],opt,n<0?state.pc:!state.pc&&state.filter==n,batch,group,px,crop,second);
   }
   if(state.pc){
    LinearLayout sizes=strip(options);
    for(int size:new int[]{2,4,5,8})chip(sizes,(1200/size)+" × "+(1600/size),state.block==size,()->change(()->state.block=size));
   }
  }else{
   int[] order=state.profile==Profile.MANGA?ExtraDither.mono:ExtraDither.colour;
   State base=state.copy();
   base.resetDither();
   card(cards,"Default",base,state.baselineMode()&&state.strength==100,batch,group,px,crop,second,true);
   for(int n:order){
    State opt=state.copy();opt.pc=false;opt.auto=n<0;opt.mode=n<0?0:n;
    String name=n<0?"Profile":n==0?"Floyd–Steinberg":n==1?"Serpentine":modeName(n);
    card(cards,name,opt,!state.pc&&(n<0?state.auto&&!(state.baselineMode()):!state.auto&&state.mode==n),batch,group,px,crop,second);
   }
   if(state.geometric()&&sizeRuler)slider("Size (px)",state.patternSize,4,32,v->state.patternSize=v);
   else if(state.mode!=5||state.pc)slider(strengthTitle(),state.strength,0,100,v->state.strength=v);
   else line(options,"No Dithering · Solid inks only",12);
  }
  // Sort the completed set so per-card availability and click handlers stay attached.
  ArrayList<View> sorted=new ArrayList<>();
  for(int i=0;i<cards.getChildCount();i++)sorted.add(cards.getChildAt(i));
  Comparator<String> rank=ChoiceOrder.byUse(tab,usage);
  sorted.sort((a,b)->rank.compare(a.getContentDescription().toString(),b.getContentDescription().toString()));
  cards.removeAllViews();
  for(View v:sorted){cards.addView(v);if(v.isSelected()&&(tab!=4||!state.auto))focusOption(cards,v);}
 }
 private void card(LinearLayout list,String name,State choice,boolean selected,int batch,String group,int[] input,Bitmap crop,boolean compact){
  card(list,name,choice,selected,batch,group,input,crop,compact,false);
 }
 private void card(LinearLayout list,String name,State choice,boolean selected,int batch,String group,int[] input,Bitmap crop,boolean compact,boolean resetLook){
  LinearLayout box=new LinearLayout(this);box.setOrientation(LinearLayout.VERTICAL);box.setGravity(Gravity.CENTER);
  int width=scaled(name.length()>16?184:name.length()>11?148:122);
  LinearLayout.LayoutParams cardSlot=new LinearLayout.LayoutParams(width,-1);
  cardSlot.setMargins(dp(3),0,dp(3),0);list.addView(box,cardSlot);
  box.setBackground(controlFace(selected?0xff423451:0xff23232b,selected?ACC:0xff55555f,16));
  ImageView icon=new ImageView(this);icon.setScaleType(ImageView.ScaleType.CENTER_CROP);
  icon.setBackground(shape(selected?ACC:0xff53535c,13));icon.setClipToOutline(true);
  int rim=dp(selected?3:1);icon.setPadding(rim,rim,rim,rim);icon.setCropToPadding(true);
  box.addView(icon,dp(compact?58:76),dp(compact?50:98));
  TextView label=new TextView(this);label.setText((selected?"✓ ":"")+name);
  label.setTypeface(Typeface.create("sans-serif-medium",0));label.setGravity(Gravity.CENTER);
  label.setTextColor(selected?ACC:INK);label.setPadding(dp(4),0,dp(4),0);fitLabel(label,2,15);
  box.addView(label,-1,scaled(46));box.setSelected(selected);box.setContentDescription(name);box.setFocusable(true);

  String key=group+encodeLook(choice);
  Bitmap hit=thumbnails.get(key);icon.setImageBitmap(hit==null?crop:hit);
  box.setOnClickListener(v->{
   if(batch!=generation||!v.isEnabled()||selected&&!(tab==5&&choice.calibration<0&&!state.tablesOff))return;
   if(tab!=4){
    String count=ChoiceOrder.countKey(tab,name);
    int uses=prefs().getInt(count,0);
    if(uses<Integer.MAX_VALUE)prefs().edit().putInt(count,uses+1).apply();
   }
   Bitmap cached=thumbnails.get(key);
   if(tab==EditorTabs.TEXTURE)change(()->state.texture=choice.texture);
   else if(tab==5)change(()->state.selectTable(choice.calibration));
   else if(resetLook&&tab==4)change(state::resetDither);
   else if(resetLook)restoreDefault();
   else change(()->{state.pc=choice.pc;state.profile=choice.profile;state.filter=choice.filter;state.mode=choice.mode;state.auto=choice.auto;if(tab==1&&(choice.profile.full()||choice.profile==Profile.KUWAHARA))state.strength=choice.strength;});
   if(cached!=null&&state.marks.isEmpty()){instant=cached;stage.invalidate();}
  });
  if(hit!=null)return;
  miniWorker.execute(()->{
   if(batch!=generation)return;
   int[] p=input.clone();
   for(int i=0;i<p.length;i++)p[i]=Colour.tune(Render.adjust(Pixel.filter(Studio.correct(p[i],choice.wr,choice.wg,choice.wb,choice.lightCurve),choice.filter),choice.sat,choice.contrast,choice.bright),choice.bands);
   Profile style=choice.pc?Profile.STANDARD:choice.profile;
   Paper.tone(p,choice,Studio.PAPER);
   style.prepare(p,0,0,120,160,choice.sharp,choice.clarity);
   Texture.apply(p,choice,0,0,120,160);
   if(choice.pc)choice.preparePC(p,profiles);
   else choice.renderColor(p,profiles,Studio.PAPER);
   matWhite(p,Math.round(choice.mat/10f),120);
   if(paperOn)for(int i=0;i<p.length;i++)for(int k=0;k<6;k++)if(p[i]==Photo.palette[k]){p[i]=paper[k];break;}
   Bitmap result=Bitmap.createBitmap(p,120,160,Bitmap.Config.ARGB_8888);
   if(batch!=generation)return;
   thumbnails.put(key,result);
   screen.post(()->{if(generation==batch){icon.setImageBitmap(result);if(icon.getTag() instanceof ImageView)((ImageView)icon.getTag()).setImageBitmap(result);}});
  });
 }
 private Designer designer;
 private final class Designer {
  Design model=new Design();
  android.app.Dialog dialog;
  LinearLayout form;
  ImageView picture;
  Button accept;
  TextView status;
  volatile int token;
  boolean settled;
  final Runnable repaint=()->render(true);
  Designer(int type,ArrayList<android.net.Uri> pics){
   model.type=type;model.pics.addAll(pics);
   if(type==3)model.members="Alex, Sam";
   form=new LinearLayout(Main.this);
   dialog=sheet(Design.names[type],form);
   picture=new ImageView(Main.this);picture.setBackground(shape(0xff2c2c2e,14));picture.setPadding(dp(5),dp(5),dp(5),dp(5));
   form.addView(picture,-1,dp(254));
   status=line(form,"",13);status.setTextColor(MUTED);status.setGravity(Gravity.CENTER);
   accept=chip(row(form),"Use in editor",true,()->render(false));flexible(accept,1);
   if(type==0||type==1||type==4){
    LinearLayout pickers=strip(form);chip(pickers,type==0?"Choose 2–12 photos":"Choose photo",false,()->select(type==0));
    if(type==0){
     chip(pickers,"Rotate order",false,()->{if(!model.pics.isEmpty())Collections.rotate(model.pics,1);changed();});
     chip(pickers,"Reorder",false,this::reorder);
    }
   }
   if(type==0)selectRow("Layout",new String[]{"Grid","Featured","Columns"},0,i->model.variant=i);
   if(type==1){
    LinearLayout m=row(form);Button minus=chip(m,"‹",false,()->{model.month=model.month.minusMonths(1);changed();});
    minus.setContentDescription("Previous month");
    TextView month=line(m,"",17);month.setGravity(Gravity.CENTER);month.setLayoutParams(new LinearLayout.LayoutParams(0,-2,1));
    Runnable update=()->month.setText(model.month.format(java.time.format.DateTimeFormatter.ofPattern("MMMM yyyy",Locale.getDefault())));
    update.run();minus.setOnClickListener(v->{model.month=model.month.minusMonths(1);update.run();changed();});
    chip(m,"›",false,()->{model.month=model.month.plusMonths(1);update.run();changed();}).setContentDescription("Next month");
   }
   if(type==2||type==3){
    field("Title",Design.names[type],60,true,s->model.title=s);
    if(type==3)field("Names, separated by commas","Alex, Sam",80,true,s->model.members=s);
    line(form,type==3?"One row per day. Separate people with | in name order.":"Enter the plan for each day.",14).setTextColor(MUTED);
    String[] days={"","","","","","",""};
    for(int j=0;j<7;j++){
     int i=j;field(Design.week[j],type==3?"School | Practice":"Plans",160,true,s->{days[i]=s;model.entries=String.join("\n",days);});
    }
   }
   if(type==4){
    selectRow("Poster",new String[]{"Classic","Editorial","Type only"},0,i->model.variant=i);
    field("Headline","Your title",96,false,s->model.title=s);field("Message","Your message",420,false,s->model.body=s);
    range("Headline size",40,175,model.size,v->model.size=v);
   }
   if(type!=0){
    selectRow("Typeface",new String[]{"Serif","Sans","Mono"},0,i->model.font=i);
    selectRow("Accent",new String[]{"Neutral","Red","Blue","Green"},0,i->model.accent=i);
   }
   selectRow("Paper",new String[]{"White","Black"},0,i->model.black=i==1);
   if(type==0||type==1||type==4){
    range("Border",0,110,model.border,v->model.border=v);
    if(type==0)range("Spacing",0,60,model.gap,v->model.gap=v);
    range("Corner radius",0,120,model.radius,v->model.radius=v);
   }
   dialog.setOnDismissListener(d->{token++;screen.removeCallbacks(repaint);if(designer==this)designer=null;});
   dialog.show();changed();
  }
  void select(boolean multiple){
   Intent i=new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*");
   i.putExtra(Intent.EXTRA_ALLOW_MULTIPLE,multiple);startActivityForResult(i,33);
  }
  void reorder(){
   int n=model.pics.size();if(n<2){toast("Choose at least two photos");return;}
   String[] labels=new String[n];for(int i=0;i<n;i++)labels[i]="Photo "+(i+1);
   new Prompt().setTitle("Move photo").setItems(labels,(d,from)->
    new Prompt().setTitle("Move to position").setItems(labels,(e,to)->{
     model.pics.add(to,model.pics.remove(from));changed();
    }).show()).show();
  }
  void field(String name,String hint,int max,boolean single,java.util.function.Consumer<String> update){
   line(form,name,14).setTextColor(MUTED);
   EditText input=new EditText(Main.this);input.setTextColor(INK);input.setHintTextColor(MUTED);input.setHint(hint);
   if(model.type==3&&name.startsWith("Names"))input.setText(model.members);
   input.setSingleLine(single);input.setFilters(new android.text.InputFilter[]{new android.text.InputFilter.LengthFilter(max)});
   input.setBackground(shape(SURFACE,10));input.setPadding(dp(12),dp(10),dp(12),dp(10));form.addView(input,-1,-2);
   input.addTextChangedListener(new android.text.TextWatcher(){
    public void beforeTextChanged(CharSequence s,int st,int c,int a){}
    public void onTextChanged(CharSequence s,int st,int b,int c){update.accept(s.toString());changed();}
    public void afterTextChanged(android.text.Editable e){}
   });
  }
  void range(String name,int min,int max,int at,java.util.function.IntConsumer update){
   TextView t=line(form,name+"   "+at,14);SeekBar b=new SeekBar(Main.this);b.setContentDescription(name);
   b.setMax(max-min);b.setProgress(at-min);form.addView(b,-1,dp(46));
   b.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
    public void onStartTrackingTouch(SeekBar b){}public void onStopTrackingTouch(SeekBar b){}
    public void onProgressChanged(SeekBar b,int value,boolean user){
     if(user){t.setText(name+"   "+(value+min));update.accept(value+min);changed();}
    }
   });
  }
  void selectRow(String name,String[] names,int selected,java.util.function.IntConsumer update){
   line(form,name,14).setTextColor(MUTED);LinearLayout r=strip(form);
   for(int i=0;i<names.length;i++){
    int n=i;
    chip(r,names[i],i==selected,()->{
     update.accept(n);
     for(int j=0;j<names.length;j++){Button b=(Button)r.getChildAt(j);b.setBackground(shape(j==n?ACC:SURFACE,15));b.setTextColor(n==j?BG:INK);}
     changed();
    });
   }
  }
  void changed(){
   token++;settled=false;accept.setEnabled(false);status.setText("Updating preview…");
   screen.removeCallbacks(repaint);screen.postDelayed(repaint,180);
  }
  void render(boolean draft){
   if(!draft&&!settled)return;
   int id=++token;Design request=model.copy();accept.setEnabled(false);
   if(!draft)status.setText("Preparing 1200 × 1600…");
   work.execute(()->{
    if(id!=token)return;
    try{
     Bitmap b=request.draw(getContentResolver(),draft);
     if(!draft&&panel==null)loadProfile();
     screen.post(()->{
      if(id!=token||!dialog.isShowing()||isDestroyed())return;
      if(draft){
       settled=true;picture.setImageBitmap(b);status.setText("Layout preview · 1200 × 1600");accept.setEnabled(true);
      }else{
       dialog.dismiss();openEditor(b,true);
      }
     });
    }catch(Exception|OutOfMemoryError e){
     screen.post(()->{if(id==token){
      status.setText(e instanceof IllegalArgumentException&&e.getMessage()!=null?e.getMessage():"Could not prepare the layout. Check the photos or text.");
      picture.setImageDrawable(null);accept.setEnabled(false);
     }});
    }
   });
  }
 }
 private void layouts(){
  if(active||loading||book!=null)return;
  designer=new Designer(0,new ArrayList<>());
 }
 private byte[] exporting;
 private boolean quickPicker;
 private int quickRender=-1;
 private void exportPng(){
  if(loading||active||raster==null)return;
  exporting=raster;
  Intent i=new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/png");
  i.putExtra(Intent.EXTRA_TITLE,"OpenReflection-"+System.currentTimeMillis()+".png");
  startActivityForResult(i,34);
 }
 private void writePng(android.net.Uri uri,byte[] bytes){
  files.execute(()->{
   try(java.io.OutputStream out=getContentResolver().openOutputStream(uri,"wt")){
    if(out==null)throw new java.io.IOException();
    InkPng.write(out,bytes);
   }catch(Exception|OutOfMemoryError e){screen.post(()->toast("PNG export failed"));return;}
   screen.post(()->toast("PNG saved · 1200 × 1600"));
  });
 }
 private java.io.File stars(){return new java.io.File(getFilesDir(),"favourites");}
 private void favourite(byte[] original,java.io.File from){
  files.execute(()->{
   try{
    byte[] bytes=original==null?Studio.read(from):original;
    Studio.pin(stars(),bytes);
    screen.post(()->toast("Saved to Favourites"));
   }catch(Exception e){screen.post(()->toast("Could not save favourite"));}
  });
 }
 private void pinRow(ImageView thumb,boolean on,Runnable fn){
  LinearLayout item=(LinearLayout)thumb.getParent();
  Button star=chip(item,on?"★":"☆",false,fn);
  star.setContentDescription(on?"Unpin preset":"Add to favourites");
  star.setTextColor(ACC);star.setPadding(0,0,0,0);star.setTextSize(22);
 }
 private static boolean content(android.net.Uri uri){return uri!=null&&"content".equals(uri.getScheme());}
 private ArrayList<android.net.Uri> shared(Intent data){
  LinkedHashSet<android.net.Uri> found=new LinkedHashSet<>();
  if(data.getClipData()!=null){
   ClipData clip=data.getClipData();
   for(int j=0;j<clip.getItemCount()&&found.size()<13;j++){
    android.net.Uri u=clip.getItemAt(j).getUri();if(content(u))found.add(u);
   }
  }
  if(content(data.getData()))found.add(data.getData());
  if(found.isEmpty()&&Intent.ACTION_SEND.equals(data.getAction())){
   Object o=data.getParcelableExtra(Intent.EXTRA_STREAM);
   if(o instanceof android.net.Uri&&content((android.net.Uri)o))found.add((android.net.Uri)o);
  }else if(found.isEmpty()&&Intent.ACTION_SEND_MULTIPLE.equals(data.getAction())){
   ArrayList<?> all=data.getParcelableArrayListExtra(Intent.EXTRA_STREAM);
   if(all!=null)for(Object o:all)if(o instanceof android.net.Uri&&content((android.net.Uri)o)&&found.size()<13)found.add((android.net.Uri)o);
  }
  return new ArrayList<>(found);
 }
 private void route(Intent intent){
  if(isDestroyed()||isFinishing()||active||loading||intent==null)return;
  String action=intent.getAction();
  try{
   if("org.openreflection.handoff.QUICK".equals(action)){quickPicker=true;choose();return;}
   if("org.openreflection.handoff.READ".equals(action)){
    String uri=prefs().getString("recentBook",null);
    if(uri==null)chooseBook();else openBook(android.net.Uri.parse(uri));return;
   }
   if(Intent.ACTION_VIEW.equals(action)&&content(intent.getData())){openBook(intent.getData());return;}
   if(Intent.ACTION_SEND.equals(action)||Intent.ACTION_SEND_MULTIPLE.equals(action)){
    ArrayList<android.net.Uri> list=shared(intent);
    if(list.size()==1)decodePhoto(list.get(0));
    else if(list.size()>=2&&list.size()<=12)designer=new Designer(0,list);
    else toast("Share 1 to 12 readable photos");
   }
  }catch(RuntimeException e){toast("Could not open the shared item");}
 }
}
