// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.graphics.ImageFormat;
import android.graphics.Rect;
import android.hardware.camera2.*;
import android.hardware.camera2.params.StreamConfigurationMap;
import android.media.Image;
import android.media.ImageReader;
import android.os.*;
import android.util.Size;
import android.view.*;
import android.widget.*;
import java.io.File;
import java.io.FileOutputStream;
import java.nio.ByteBuffer;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.util.Arrays;
import java.util.List;

/** Local camera view for the four-ring calibration chart. */
public final class CalibrationCamera extends Activity implements SurfaceHolder.Callback {
    private static final int PERMISSION=1;
    private static final long ANALYSIS_INTERVAL_MS=260, CAPTURE_TIMEOUT_MS=12000;
    private final Handler main=new Handler(Looper.getMainLooper());
    private SurfaceView preview;
    private FrameLayout frame;
    private TextView status;
    private Button shutter;
    private Switch auto;
    private boolean resumed,permissionAsked;
    private int expectedPage;
    private volatile boolean ending;
    private volatile boolean automatic=true;
    private volatile Run current;
    private int surfaceWidth,surfaceHeight;
    private Config config;
    private NativeLanguage language;

    @Override public void onCreate(Bundle saved){
        super.onCreate(saved);
        language=NativeLanguage.load(this);
        expectedPage=getIntent().getIntExtra("chartPage",-1);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        setResult(RESULT_CANCELED);
        LinearLayout column=new LinearLayout(this);
        column.setOrientation(LinearLayout.VERTICAL);
        column.setLayoutDirection(language.rtl?View.LAYOUT_DIRECTION_RTL:View.LAYOUT_DIRECTION_LTR);
        column.setBackgroundColor(0xff0b0b0e);
        column.setPadding(dp(16),dp(8),dp(16),dp(12));
        LinearLayout header=new LinearLayout(this);
        header.setGravity(Gravity.CENTER_VERTICAL);
        TextView title=new TextView(this);
        title.setText(language.text("Calibration camera"));title.setTextSize(20);title.setTextColor(Color.WHITE);
        header.addView(title,new LinearLayout.LayoutParams(0,dp(48),1));
        Button cancel=new Button(this);cancel.setText(language.text("Cancel"));
        cancel.setOnClickListener(v->cancel());header.addView(cancel);
        column.addView(header);
        frame=new FrameLayout(this);
        frame.setBackgroundColor(Color.BLACK);
        column.addView(frame,new LinearLayout.LayoutParams(-1,0,1));
        preview=new SurfaceView(this);
        preview.getHolder().addCallback(this);
        frame.addView(preview,new FrameLayout.LayoutParams(-1,-1,Gravity.CENTER));
        frame.addOnLayoutChangeListener((v,l,t,r,b,ol,ot,or,ob)->fitPreview());
        status=new TextView(this);
        status.setText(language.text("Opening camera…"));status.setTextColor(Color.WHITE);status.setTextSize(16);
        status.setGravity(Gravity.CENTER);status.setMinHeight(dp(60));
        column.addView(status,new LinearLayout.LayoutParams(-1,-2));
        LinearLayout controls=new LinearLayout(this);
        controls.setGravity(Gravity.CENTER_VERTICAL);
        auto=new Switch(this);auto.setText(language.text("Auto capture"));auto.setChecked(true);
        controls.addView(auto,new LinearLayout.LayoutParams(0,-2,1));
        shutter=new Button(this);shutter.setText(language.text("Capture manually"));shutter.setEnabled(false);
        shutter.setOnClickListener(v->{Run r=current;if(r!=null)r.capture();});
        controls.addView(shutter);
        column.addView(controls);
        auto.setOnCheckedChangeListener((button,checked)->{
            automatic=checked;
            Run r=current;
            if(r!=null){r.gate.reset();if(r.ready&&!r.capturing)showSearching();}
        });
        setContentView(column);
    }

    private int dp(int value){return Math.round(getResources().getDisplayMetrics().density*value);}
    private void showSearching(){
        status.setText(language.text(automatic?"Keep all four chart rings visible. Avoid glare.":"Capture when the four rings are visible."));
    }

    @Override protected void onResume(){
        super.onResume();FrameReader.suppress(this);resumed=true;prepare();
    }
    @Override protected void onPause(){
        resumed=false;stop();FrameReader.restore(this);super.onPause();
    }
    @Override protected void onDestroy(){
        stop();super.onDestroy();
    }
    @Override public void onRequestPermissionsResult(int request,String[] permissions,int[] results){
        super.onRequestPermissionsResult(request,permissions,results);
        if(request!=PERMISSION)return;
        if(results.length==0||results[0]!=PackageManager.PERMISSION_GRANTED){
            fail("Camera permission is required. You can also choose a chart photo.");
        }else prepare();
    }
    private void prepare(){
        if(!resumed||ending)return;
        if(checkSelfPermission(Manifest.permission.CAMERA)!=PackageManager.PERMISSION_GRANTED){
            if(!permissionAsked){
                permissionAsked=true;
                requestPermissions(new String[]{Manifest.permission.CAMERA},PERMISSION);
            }
            return;
        }
        if(config==null){
            try{
                CameraManager manager=(CameraManager)getSystemService(Context.CAMERA_SERVICE);
                config=chooseConfig(manager);
                preview.getHolder().setFixedSize(config.preview.getWidth(),config.preview.getHeight());
                fitPreview();
            }catch(Exception e){fail("Rear camera unavailable. Choose a chart photo instead.");return;}
        }
        start();
    }
    private void fitPreview(){
        if(config==null||frame.getWidth()==0||frame.getHeight()==0)return;
        double ratio=(double)config.preview.getWidth()/config.preview.getHeight();
        if(config.rotation()%180!=0)ratio=1/ratio;
        int w=frame.getWidth(),h=frame.getHeight();
        if(w>h*ratio)w=Math.max(1,(int)(h*ratio));else h=Math.max(1,(int)(w/ratio));
        ViewGroup.LayoutParams old=preview.getLayoutParams();
        if(old.width!=w||old.height!=h)preview.setLayoutParams(new FrameLayout.LayoutParams(w,h,Gravity.CENTER));
    }
    @Override public void surfaceCreated(SurfaceHolder holder){}
    @Override public void surfaceChanged(SurfaceHolder holder,int format,int width,int height){
        surfaceWidth=width;surfaceHeight=height;start();
    }
    @Override public void surfaceDestroyed(SurfaceHolder holder){
        surfaceWidth=surfaceHeight=0;stop();
    }
    private void start(){
        if(!resumed||ending||config==null||current!=null)return;
        if(surfaceWidth!=config.preview.getWidth()||surfaceHeight!=config.preview.getHeight()
                ||!preview.getHolder().getSurface().isValid())return;
        Run r=new Run(config,preview.getHolder().getSurface());
        current=r;status.setText(language.text("Opening camera…"));
        try{r.open();}catch(Exception e){fail("Could not start camera. Choose a chart photo instead.");}
    }
    private void stop(){
        Run r=current;current=null;
        shutter.setEnabled(false);auto.setEnabled(true);
        if(r!=null)r.close();
    }
    private void cancel(){ending=true;stop();finish();}
    @Override public void onBackPressed(){cancel();}
    private void fail(String message){
        if(ending||isFinishing())return;
        ending=true;stop();Toast.makeText(this,language.text(message),Toast.LENGTH_LONG).show();finish();
    }
    private void complete(Run r,File temp){
        if(!r.live()){temp.delete();return;}
        try{
            Files.move(temp.toPath(),Capture.file(this).toPath(),StandardCopyOption.REPLACE_EXISTING);
            ending=true;setResult(RESULT_OK);stop();finish();
        }catch(Exception e){temp.delete();fail("Could not save the chart photo.");}
    }

    private final class Config {
        final CameraManager manager;
        final String id;
        final CameraCharacteristics characteristics;
        final Size preview,analysis,jpeg;
        Config(CameraManager manager,String id,CameraCharacteristics characteristics,Size preview,Size analysis,Size jpeg){
            this.manager=manager;this.id=id;this.characteristics=characteristics;
            this.preview=preview;this.analysis=analysis;this.jpeg=jpeg;
        }
        int rotation(){
            Integer sensor=characteristics.get(CameraCharacteristics.SENSOR_ORIENTATION);
            int display=getWindowManager().getDefaultDisplay().getRotation()*90;
            return ((sensor==null?90:sensor)-display+360)%360;
        }
        static boolean has(int[] modes,int value){
            if(modes!=null)for(int mode:modes)if(mode==value)return true;
            return false;
        }
    }
    private Config chooseConfig(CameraManager manager)throws CameraAccessException{
        for(String id:manager.getCameraIdList()){
            CameraCharacteristics c=manager.getCameraCharacteristics(id);
            Integer facing=c.get(CameraCharacteristics.LENS_FACING);
            if(facing==null||facing!=CameraCharacteristics.LENS_FACING_BACK)continue;
            StreamConfigurationMap map=c.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP);
            if(map==null)continue;
            Size p=chooseSize(map.getOutputSizes(SurfaceHolder.class),4./3,1280*960,true);
            if(p==null)continue;
            double ratio=(double)p.getWidth()/p.getHeight();
            Size a=chooseSize(map.getOutputSizes(ImageFormat.YUV_420_888),ratio,1280*960,true);
            Size jpeg=chooseSize(map.getOutputSizes(ImageFormat.JPEG),ratio,4000000,false);
            if(a!=null&&jpeg!=null)return new Config(manager,id,c,p,a,jpeg);
        }
        throw new IllegalStateException("No rear camera");
    }
    private static Size chooseSize(Size[] sizes,double ratio,int target,boolean preview){
        if(sizes==null||sizes.length==0)return null;
        Size best=null;double cost=Double.POSITIVE_INFINITY;
        for(Size s:sizes){
            int w=s.getWidth(),h=s.getHeight();
            if(w<=0||h<=0)continue;
            double score=100*Math.abs(Math.log((double)w/h/ratio))+Math.abs(Math.log((double)w*h/target));
            // Keep preview and analysis streams within the ordinary 1080p class.
            if(preview&&(Math.max(w,h)>1920||Math.min(w,h)>1080))score+=1000;
            if(score<cost){cost=score;best=s;}
        }
        return best;
    }

    private final class Run {
        final Config config;
        final Surface surface;
        final AutoChartCapture gate=new AutoChartCapture();
        HandlerThread thread;
        Handler worker;
        CameraDevice camera;
        CameraCaptureSession session;
        ImageReader analysis,jpeg;
        boolean ready,analysisAvailable;
        volatile boolean capturing,settled;
        long lastAnalysis=-ANALYSIS_INTERVAL_MS;
        Run(Config config,Surface surface){this.config=config;this.surface=surface;}
        boolean live(){return current==this&&!ending;}
        void open()throws Exception{
            thread=new HandlerThread("Chart analysis");thread.start();
            worker=new Handler(thread.getLooper());
            analysis=ImageReader.newInstance(config.analysis.getWidth(),config.analysis.getHeight(),ImageFormat.YUV_420_888,2);
            jpeg=ImageReader.newInstance(config.jpeg.getWidth(),config.jpeg.getHeight(),ImageFormat.JPEG,2);
            analysis.setOnImageAvailableListener(this::analyze,worker);
            jpeg.setOnImageAvailableListener(this::save,worker);
            config.manager.openCamera(config.id,new CameraDevice.StateCallback(){
                @Override public void onOpened(CameraDevice device){
                    if(!live()){device.close();return;}
                    camera=device;configure(true);
                }
                @Override public void onDisconnected(CameraDevice device){
                    device.close();if(live())fail("Camera disconnected. Try again.");
                }
                @Override public void onError(CameraDevice device,int error){
                    device.close();if(live())fail("Camera unavailable. Try again.");
                }
            },main);
        }
        void configure(boolean withAnalysis){
            if(!live())return;
            List<Surface> outputs=withAnalysis?Arrays.asList(surface,analysis.getSurface(),jpeg.getSurface()):
                Arrays.asList(surface,jpeg.getSurface());
            try{
                camera.createCaptureSession(outputs,new CameraCaptureSession.StateCallback(){
                    @Override public void onConfigured(CameraCaptureSession value){
                        if(!live()){value.close();return;}
                        session=value;analysisAvailable=withAnalysis;
                        try{
                            CaptureRequest.Builder request=camera.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW);
                            request.addTarget(surface);
                            if(withAnalysis)request.addTarget(analysis.getSurface());
                            controls(request);
                            session.setRepeatingRequest(request.build(),new CameraCaptureSession.CaptureCallback(){
                                @Override public void onCaptureCompleted(CameraCaptureSession s,CaptureRequest request,TotalCaptureResult result){
                                    settled=settled(result);
                                }
                            },main);
                            ready=true;shutter.setEnabled(true);
                            auto.setEnabled(withAnalysis);
                            if(withAnalysis)showSearching();
                            else {
                                auto.setChecked(false);
                                status.setText(language.text("Automatic detection unavailable. Keep all four rings visible and capture manually."));
                            }
                        }catch(Exception e){
                            value.close();
                            if(withAnalysis)configure(false);else fail("Could not start the camera preview.");
                        }
                    }
                    @Override public void onConfigureFailed(CameraCaptureSession value){
                        value.close();if(!live())return;
                        if(withAnalysis)configure(false);else fail("Could not configure the camera.");
                    }
                },main);
            }catch(Exception e){
                if(withAnalysis)configure(false);else fail("Could not configure the camera.");
            }
        }
        void controls(CaptureRequest.Builder request){
            int[] af=config.characteristics.get(CameraCharacteristics.CONTROL_AF_AVAILABLE_MODES);
            if(Config.has(af,CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE))
                request.set(CaptureRequest.CONTROL_AF_MODE,CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE);
            else if(Config.has(af,CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_VIDEO))
                request.set(CaptureRequest.CONTROL_AF_MODE,CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_VIDEO);
            request.set(CaptureRequest.CONTROL_AE_MODE,CaptureRequest.CONTROL_AE_MODE_ON);
            if(Config.has(config.characteristics.get(CameraCharacteristics.CONTROL_AWB_AVAILABLE_MODES),CaptureRequest.CONTROL_AWB_MODE_AUTO))
                request.set(CaptureRequest.CONTROL_AWB_MODE,CaptureRequest.CONTROL_AWB_MODE_AUTO);
            request.set(CaptureRequest.FLASH_MODE,CaptureRequest.FLASH_MODE_OFF);
        }
        boolean settled(CaptureResult result){
            Integer af=result.get(CaptureResult.CONTROL_AF_STATE);
            Integer ae=result.get(CaptureResult.CONTROL_AE_STATE);
            Integer awb=result.get(CaptureResult.CONTROL_AWB_STATE);
            return (af==null||af!=CaptureResult.CONTROL_AF_STATE_PASSIVE_SCAN&&af!=CaptureResult.CONTROL_AF_STATE_ACTIVE_SCAN)
                &&(ae==null||ae==CaptureResult.CONTROL_AE_STATE_CONVERGED||ae==CaptureResult.CONTROL_AE_STATE_LOCKED
                    ||ae==CaptureResult.CONTROL_AE_STATE_FLASH_REQUIRED||ae==CaptureResult.CONTROL_AE_STATE_INACTIVE)
                &&(awb==null||awb!=CaptureResult.CONTROL_AWB_STATE_SEARCHING);
        }
        ChartCameraPixels.Plane plane(Image.Plane p){
            ByteBuffer buffer=p.getBuffer();byte[] bytes=new byte[buffer.remaining()];buffer.get(bytes);
            return new ChartCameraPixels.Plane(bytes,p.getRowStride(),p.getPixelStride());
        }
        void analyze(ImageReader reader){
            ChartCameraPixels.Frame image;
            long observed;
            boolean cameraReady;
            try(Image input=reader.acquireLatestImage()){
                if(input==null||!live()||capturing||!automatic)return;
                observed=SystemClock.elapsedRealtime();
                if(observed-lastAnalysis<ANALYSIS_INTERVAL_MS)return;
                lastAnalysis=observed;cameraReady=settled;
                Image.Plane[] p=input.getPlanes();Rect crop=input.getCropRect();
                image=ChartCameraPixels.convert(plane(p[0]),plane(p[1]),plane(p[2]),crop.left,crop.top,crop.width(),crop.height());
            }catch(RuntimeException e){return;}
            Finder.Result found;
            try{found=Finder.find(image.pixels,image.width,image.height);}
            catch(RuntimeException e){found=null;}
            boolean wrongSheet=found!=null&&((expectedPage>=0&&found.page!=expectedPage)
                ||(expectedPage==-2&&found.page==1));
            boolean poorChart=found!=null&&found.page>=0&&found.colors.length<6;
            float[] corners=found!=null&&!wrongSheet&&found.colors.length>=6?found.corners:null;
            int w=image.width,h=image.height;
            main.post(()->{
                if(!live()||!ready||capturing||!automatic||!analysisAvailable)return;
                if(SystemClock.elapsedRealtime()-observed>1600){gate.reset();showSearching();return;}
                if(wrongSheet){gate.reset();status.setText(language.text(expectedPage==1?"Wrong chart. Send Professional sheet 2.":"Wrong chart. Send sheet 1."));return;}
                if(poorChart){gate.reset();status.setText(language.text("Chart detected. Move closer and avoid reflections or uneven light."));return;}
                AutoChartCapture.State state=gate.observe(corners,w,h,cameraReady&&settled,observed);
                switch(state){
                    case SEARCHING:showSearching();break;
                    case FRAME:status.setText(language.text("Move closer. Keep all four rings inside the image."));break;
                    case SETTLING:status.setText(language.text("Four rings detected. Waiting for focus and exposure…"));break;
                    case HOLD_STEADY:status.setText(language.text("Four rings detected. Hold steady…"));break;
                    case READY:capture();break;
                }
            });
        }
        void capture(){
            if(!live()||!ready||capturing)return;
            capturing=true;gate.reset();shutter.setEnabled(false);auto.setEnabled(false);
            status.setText(language.text("Capturing chart…"));
            try{
                CaptureRequest.Builder request=camera.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE);
                request.addTarget(jpeg.getSurface());controls(request);
                if(settled){
                    if(Boolean.TRUE.equals(config.characteristics.get(CameraCharacteristics.CONTROL_AE_LOCK_AVAILABLE)))
                        request.set(CaptureRequest.CONTROL_AE_LOCK,true);
                    if(Boolean.TRUE.equals(config.characteristics.get(CameraCharacteristics.CONTROL_AWB_LOCK_AVAILABLE)))
                        request.set(CaptureRequest.CONTROL_AWB_LOCK,true);
                }
                request.set(CaptureRequest.JPEG_ORIENTATION,config.rotation());
                request.set(CaptureRequest.JPEG_QUALITY,(byte)95);
                session.capture(request.build(),new CameraCaptureSession.CaptureCallback(){
                    @Override public void onCaptureFailed(CameraCaptureSession s,CaptureRequest request,CaptureFailure failure){
                        if(live())fail("Could not capture the chart. Try again.");
                    }
                },main);
                main.postDelayed(()->{if(live()&&capturing)fail("Camera capture timed out. Try again.");},CAPTURE_TIMEOUT_MS);
            }catch(Exception e){fail("Could not capture the chart. Try again.");}
        }
        void save(ImageReader reader){
            File temp=null;
            try(Image input=reader.acquireLatestImage()){
                if(input==null||!live()||!capturing)return;
                ByteBuffer buffer=input.getPlanes()[0].getBuffer();
                byte[] data=new byte[buffer.remaining()];buffer.get(data);
                temp=File.createTempFile("chart-", ".jpg",getCacheDir());
                try(FileOutputStream stream=new FileOutputStream(temp)){stream.write(data);}
                File result=temp;main.post(()->complete(this,result));
            }catch(Exception e){
                if(temp!=null)temp.delete();
                main.post(()->{if(live())fail("Could not save the chart photo.");});
            }
        }
        void close(){
            ready=false;
            if(session!=null){session.close();session=null;}
            if(camera!=null){camera.close();camera=null;}
            if(analysis!=null)analysis.setOnImageAvailableListener(null,null);
            if(jpeg!=null)jpeg.setOnImageAvailableListener(null,null);
            if(worker!=null){
                worker.post(()->{
                    if(analysis!=null)analysis.close();
                    if(jpeg!=null)jpeg.close();
                    thread.quitSafely();
                });
            }
        }
    }
}
