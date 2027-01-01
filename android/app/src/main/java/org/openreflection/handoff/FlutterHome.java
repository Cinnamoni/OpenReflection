package org.openreflection.handoff;

import android.content.*;
import android.graphics.*;
import android.net.Uri;
import android.os.Bundle;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.*;
import java.util.*;
import java.util.concurrent.*;
import java.io.ByteArrayOutputStream;

public class FlutterHome extends TransferHost {
    private static final LaunchAnimationGate STARTUP = new LaunchAnimationGate();
    private boolean restoredActivity;
    private int documentRequest;
    private MethodChannel.Result waitingForDocument;
    private void reportLaunch(MethodChannel.Result result){
        if(documentRequest!=0 && picker==null){
            waitingForDocument=result;
        }else result.success(sharedLaunch&&!shareConsumed?sharedCount:null);
    }
    // A recreated engine cannot resume a Dart callback or safely repeat writes.
    private void recoverDocument(int request,int code,Intent intent){
        documentRequest=0;
        if(code==RESULT_OK){
            Uri uri=intent==null?null:intent.getData();
            if(request==DocumentPickerReply.PHOTO && uri!=null && "content".equals(uri.getScheme())){
                sharedLaunch=true;shareConsumed=false;sharedCount=1;
                sharedPhotos.clear();sharedPhotos.add(uri);
            }else{
                String task=switch(request){
                    case 725,728,730,731,732,733,734 -> "Export interrupted. Reopen the original and retry export.";
                    case 735 -> "Restore interrupted. Choose the backup again to retry.";
                    default -> "Import interrupted. Choose the document again to retry.";
                };
                android.widget.Toast.makeText(this,task,android.widget.Toast.LENGTH_LONG).show();
            }
        }
        if(waitingForDocument!=null){
            MethodChannel.Result pending=waitingForDocument;waitingForDocument=null;
            reportLaunch(pending);
        }
    }
    private boolean shareConsumed;
    private final ArrayList<Uri> sharedPhotos=new ArrayList<>();
    private boolean sharedLaunch;
    private int sharedCount;

    @Override protected void onCreate(Bundle savedInstanceState) {
        restoredActivity = savedInstanceState != null;
        if(restoredActivity)documentRequest=savedInstanceState.getInt("documentRequest");
        sharedLaunch=(this instanceof ShareImport||this instanceof ShareImport.Editor) &&
            (ShareImport.ACTION.equals(getIntent().getAction())||
                (savedInstanceState!=null&&savedInstanceState.containsKey("pendingSharedCount")));
        shareConsumed=savedInstanceState!=null&&savedInstanceState.getBoolean("sharedImportConsumed");
        if(savedInstanceState!=null&&savedInstanceState.containsKey("pendingSharedCount"))sharedLaunch=true;
        if(sharedLaunch&&!shareConsumed){
            // Android may recreate the share host using an already normalized
            // Intent. Restore only data saved after sanitizing the original
            // sender payload, not arbitrary external extras.
            if(savedInstanceState!=null&&savedInstanceState.containsKey("pendingSharedCount")){
                ArrayList<Uri> pending=savedInstanceState.getParcelableArrayList("pendingSharedPhotos");
                if(pending!=null)sharedPhotos.addAll(pending);
                sharedCount=savedInstanceState.getInt("pendingSharedCount");
            }else{
                ClipData clip=getIntent().getClipData();
                if(clip!=null)for(int i=0;i<clip.getItemCount();i++)sharedPhotos.add(clip.getItemAt(i).getUri());
                sharedCount=getIntent().getBooleanExtra("tooMany",false)?ShareImport.MAX_PHOTOS+1:sharedPhotos.size();
            }
        }
        super.onCreate(savedInstanceState);
    }
    @Override public void onSaveInstanceState(Bundle state){
        super.onSaveInstanceState(state);
        state.putBoolean("sharedImportConsumed",shareConsumed);
        state.putInt("documentRequest",documentRequest);
        if(sharedLaunch&&!shareConsumed){
            state.putParcelableArrayList("pendingSharedPhotos",new ArrayList<>(sharedPhotos));
            state.putInt("pendingSharedCount",sharedCount);
        }
    }

    private final ExecutorService worker = LibrarySyncJob.studio;
    private final SavedThumbnailQueue savedThumbnails = new SavedThumbnailQueue(task->
        LibrarySyncJob.studio.thumbnail(task));
    private static final ExecutorService remoteChecks=new ThreadPoolExecutor(0,1,15,TimeUnit.SECONDS,
        new ArrayBlockingQueue<Runnable>(1),r->new Thread(r,"PendingWindowsTap"));
    private DerivedTableBank tables;
    private volatile Bitmap source;
    private byte[] approved;
    private boolean paperProof;
    private int proofLight,proofDistance;
    private MethodChannel.Result picker, pairingScan;
    private List<String> restoreGroups;
    private MethodCall batchRecipe;
    private List<Uri> batchInputs;
    private volatile int revision;
    private int ready = -1;
    private volatile int displayEpoch;

    // The three rendering lanes own their own mutable display bitmap. The
    // surface copy and PNG encoding finish before the owner reuses it.
    private static final class DisplayBitmap {
        private Bitmap bitmap;
        Bitmap acquire(int[] pixels,int width,int height,boolean reuse){
            if(!reuse){clear();return Bitmap.createBitmap(pixels,width,height,Bitmap.Config.ARGB_8888);}
            if(bitmap==null||bitmap.getWidth()!=width||bitmap.getHeight()!=height){
                clear();bitmap=Bitmap.createBitmap(width,height,Bitmap.Config.ARGB_8888);
            }
            bitmap.setPixels(pixels,0,width,0,0,width,height);
            return bitmap;
        }
        void release(Bitmap frame){if(frame!=bitmap)frame.recycle();}
        void clear(){if(bitmap!=null){bitmap.recycle();bitmap=null;}}
    }
    private final DisplayBitmap finalBitmap=new DisplayBitmap(),draftBitmap=new DisplayBitmap(),optionBitmap=new DisplayBitmap();
    // A tiny scaled image is captured while the approved display is available.
    // PNG encoding waits for the debounced save (or explicit flush).
    private Bitmap pendingThumbnail;
    private long thumbnailToken;
    private void clearThumbnail(){
        if(pendingThumbnail!=null){pendingThumbnail.recycle();pendingThumbnail=null;}
        thumbnailToken++;
    }
    private void captureThumbnail(Bitmap frame,Map<String,Object> output,boolean defer){
        clearThumbnail();
        Bitmap thumb=null;
        try{
            thumb=Bitmap.createScaledBitmap(frame,120,160,true);
            if(defer&&thumb!=frame){
                pendingThumbnail=thumb;thumb=null;
                output.put("thumbToken",thumbnailToken);
            }else{
                ByteArrayOutputStream bytes=new ByteArrayOutputStream();
                if(thumb.compress(Bitmap.CompressFormat.PNG,100,bytes))output.put("thumb",bytes.toByteArray());
            }
        }catch(RuntimeException|OutOfMemoryError ignored){
            // Thumbnail failure must not invalidate the approved proof.
        }finally{if(thumb!=null&&thumb!=frame)thumb.recycle();}
    }
    private byte[] encodeThumbnail(long token){
        if(token!=thumbnailToken||pendingThumbnail==null)return null;
        try{
            ByteArrayOutputStream bytes=new ByteArrayOutputStream();
            return pendingThumbnail.compress(Bitmap.CompressFormat.PNG,100,bytes)?bytes.toByteArray():null;
        }finally{clearThumbnail();}
    }

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        worker.execute(()->{
            try{new LibrarySyncStore(getFilesDir(),prefs()).recover();}
            catch(Exception e){android.util.Log.w("OpenReflection","Library sync recovery deferred",e);}
        });
        try{
            textureRegistry=engine.getRenderer();
            for(int i=0;i<surfaces.length;i++)surfaces[i]=new PreviewSurface(textureRegistry);
        }catch(RuntimeException unavailable){ /* Fallback to byte previews. */ }
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),
            "org.openreflection/updates").setMethodCallHandler((call,result)->ReleaseUpdater.get(this).call(this,call,result));
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),
            "org.openreflection/studio").setMethodCallHandler(this::call);
    }
    private void submit(MethodChannel.Result result, Callable<Object> work) {
        long queued=android.os.SystemClock.elapsedRealtime();
        worker.execute(()->{
            long delay=android.os.SystemClock.elapsedRealtime()-queued;
            if(delay>=250&&android.util.Log.isLoggable("StudioQueue",android.util.Log.DEBUG))
                android.util.Log.d("StudioQueue","Queue wait ms="+delay);
            studioTask(result,work).run();
        });
    }
    private Runnable studioTask(MethodChannel.Result result, Callable<Object> work) {
        return () -> {
            try {
                Object value = work.call();
                runOnUiThread(() -> result.success(value));
            } catch(Exception | OutOfMemoryError e) {
                runOnUiThread(() -> result.error("studio",e.toString(),null));
            }
        };
    }
    private List<String> modes(int[] ids) {
        List<String> names = new ArrayList<>();
        for(int id:ids) names.add(id<0?"Profile default":Main.modeName(id));
        names.add("Adaptive");
        names.add("Adaptive ordered");
        names.add(""); // Reserved legacy slot. Never reuse this index.
        Collections.addAll(names,Serpentine.names);
        names.add(Fingerprint.NAME);
        Collections.addAll(names,Fractal.names);
        names.add(Main.modeName(Look.GRADIENTS));
        names.add(Main.modeName(Silk.MODE));
        names.add("Official");
        if(ids==ExtraDither.colour){names.add(SkipperHybrid.BALANCED_NAME);names.add(SkipperHybrid.STRONGER_NAME);}
        Collections.addAll(names,ExperimentalDither.names);
        if(ids==ExtraDither.colour){names.add(SkipperHybrid.NIGHT_NAME);Collections.addAll(names,NeonGamut.names);Collections.addAll(names,PastelGamut.names);} // append, preserve old picker IDs
        names.add(MonochromePreset.GRAY_DITHER);
        names.add(MonochromePreset.BIT_DITHER);
        return names;
    }
    private volatile Panel privatePlus;
    private synchronized boolean changePlus(java.io.InputStream input,boolean remove)throws java.io.IOException{
        if(remove)PlusPack.remove(getNoBackupFilesDir());
        privatePlus=remove?null:PlusPack.install(getNoBackupFilesDir(),input);
        resetTables();
        return true;
    }
    private synchronized void resetTables(){
        tables=null;revision++;optionEpoch++;optionWorker.cancelAll();approved=null;ready=-1;auxiliary=null;
        for(int i=0;i<4;i++)lab.set(i,null);
    }
    // One immutable calibration identity per session. Lazy slot creation does
    // not invalidate existing previews; a changed calibration always does.
    private synchronized PanelBank bank(int slot,boolean sheet){
        if(tables==null)tables=new DerivedTableBank(
            prefs().getBoolean("measured",false)?paper():null,privatePlus,derivativePreference());
        return tables.bank(slot,sheet);
    }
    private String derivativePreference(){return DerivedTableBank.normalize(prefs().getString("derivativeBasePreference",DerivedTableBank.DEFAULT_PREFERENCE));}
    private boolean measuredBase(){return prefs().getBoolean("measured",false)&&DerivedTableBank.validSamples(paper());}
    private String derivativeBase(){
        return DerivedTableBank.resolved(derivativePreference(),measuredBase(),privatePlus!=null);
    }
    private synchronized Object catalog() {
        privatePlus=PlusPack.load(getNoBackupFilesDir());
        int[] measured=prefs().getBoolean("measured",false)?paper():null;
        if(tables!=null&&!tables.matches(measured,privatePlus,derivativePreference()))resetTables();
        Map<String,Object> out = new HashMap<>();
        List<String> profiles = new ArrayList<>(), colors = new ArrayList<>();
        profiles.add("Default");
        List<Integer> full=new ArrayList<>();
        for(Profile p:Profile.values()){
            if(p.full())full.add(profiles.size());
            profiles.add(p.title);
        }
        // Append a recipe ID without shifting saved profile ordinals.
        profiles.add(""); // retired ID
        profiles.add(""); // retired ID
        profiles.add(""); // Append to preserve saved profile IDs.
        profiles.add("Skipper Anime"); // Look.SKIPPER_ANIME_PROFILE
        profiles.add(SkipperHybrid.BALANCED_NAME);
        profiles.add(SkipperHybrid.STRONGER_NAME);
        profiles.add(""); // retired ID
        profiles.add(SkipperHybrid.NIGHT_NAME); // appended optional skin recipe
        Collections.addAll(profiles,NeonGamut.names);
        Collections.addAll(profiles,PastelGamut.names);
        profiles.add("Skipper Ideal"); // Look.SKIPPER_IDEAL_PROFILE
        profiles.add("Skipper Refined"); // Look.SKIPPER_REFINED_PROFILE
        profiles.add(AnimePreset.NAME); // appended; existing IDs stay stable
        profiles.add(PhotosPreset.NAME); // appended after Anime
        profiles.add(MonochromePreset.GRAYSCALE);
        profiles.add(MonochromePreset.BIT_COLOUR);
        profiles.add(ArtPreset.NAME); // appended after monochrome presets
        profiles.add("Skipper Vivid"); // Look.SKIPPER_VIVID_PROFILE
        profiles.add(""); // retired ID 52
        profiles.add(Skipper.SMOOTH_NAME); // 53
        out.put("full",full);
        colors.add("Off");
        colors.add(""); // retired ID 1
        while(colors.size()<16)colors.add("");
        colors.add("");
        colors.add("");
        for(int i=1;i<Main.labels.length;i++)colors.add(Main.labels[i]);
        colors.add(""); // Stable colour ID 33
        colors.add(""); // 34
        colors.add(privatePlus==null?"":"Imported"); // 35
        colors.add(""); // 36: retired; preserve subsequent IDs
        colors.add(""); // 37
        colors.add(""); // 38
        colors.add(prefs().getBoolean("measured",false)?SpectraLooks.MY_FRAME:""); // 39
        colors.add(Skipper.NAME); // 40: independent camera-calibrated table
        colors.add("Ideal"); // 41
        colors.add("Skipper Refined"); // 42
        colors.add(""); // retired ID 43
        colors.add(Skipper.SMOOTH_NAME); // 44
        out.put("Profile",profiles);
        out.put("Color",colors);
        out.put("archivedProfiles",ArchivedOptions.PROFILES);
        out.put("archivedColors",ArchivedOptions.COLORS);
        out.put("privatePlus",privatePlus!=null);
        out.put("animeCameraImport",privatePlus!=null&&privatePlus.hasCameraInkCoordinates());
        out.put("derivativeBase",derivativeBase());
        out.put("autoIdentity",getApplicationInfo().sourceDir.hashCode()+"/"+Arrays.hashCode(paper())
            +"/"+Arrays.hashCode(measured)+"/"+(privatePlus==null?"":privatePlus.contentIdentity()));
        out.put("derivativeBaseIdentity",DerivedTableBank.previewIdentity(derivativePreference(),measured,privatePlus));
        out.put("Dither",modes(ExtraDither.colour));
        out.put("Mono",modes(ExtraDither.mono));
        out.put("Texture",Arrays.asList(Texture.names));
        out.put("Filter",Arrays.asList(Pixel.filters));
        out.put("advanced",prefs().getBoolean("advanced",false));
        out.put("optionShelf",prefs().getString("optionShelf","{}"));
        out.put("norwegian",prefs().getBoolean("norwegian",false));
        out.put("languageCode",prefs().getString("languageCode",prefs().getBoolean("norwegian",false)?"nb":"en"));
        out.put("showTour",!prefs().getBoolean("tourSeen",false));
        out.put("projectTags",prefs().getString("projectTags","{}"));
        out.put("defaultColor",prefs().getBoolean("calibrationOff",false)?0:Skipper.ID);
        return out;
    }
    private SharedPreferences prefs(){return CalibrationPreferences.read(this);}
    private final java.util.concurrent.atomic.AtomicReferenceArray<byte[]> lab=new java.util.concurrent.atomic.AtomicReferenceArray<>(4);
    private byte[] auxiliary,transmitting;
    private volatile String editInfo="{}",extraInfo="{}",sendInfo="{}";
    private volatile String ratingTarget;
    private volatile long sendGeneration;
    private long startedSend;
    private List<Map<String,Object>> exportRows;
    private LibraryStore library(){return new LibraryStore(getFilesDir(),prefs());}

    private byte[] libraryRaw(Map<String,Object> row)throws Exception{
        String kind=(String)row.get("kind"),id=(String)row.get("id");
        if(!"project".equals(kind))return Studio.read(library().image("favorite".equals(kind),id));
        Bitmap input=new Projects(getFilesDir()).open(id);
        try{
            MethodCall recipe=new MethodCall("batchZip",row.get("edit"));
            byte[] raw=(byte[])computePreview(recipe,revision,1200,input,true,null);
            if(raw==null)throw new java.io.IOException("Preview interrupted");
            return raw;
        }finally{input.recycle();}
    }
    private Object libraryPreview(Map<String,Object> row,boolean review)throws Exception{
        byte[] raw=libraryRaw(row);
        if(review){
            extraInfo=(String)row.get("details");
            return showSaved(raw);
        }
        return savedProofPng(Studio.preview(raw,paper()),Photo.W,Photo.H);
    }
    // Shared state is accessed on the studio lane for just one row at a time.
    // Never wait on the export executor from that lane.
    private int libraryExport(List<Map<String,Object>> rows,Uri uri)throws Exception{
        java.io.File temp=java.io.File.createTempFile("library-export-",".part",getCacheDir());
        try{
            try(java.io.OutputStream file=new java.io.BufferedOutputStream(new java.io.FileOutputStream(temp));
                java.util.zip.ZipOutputStream zip=rows.size()==1?null:new java.util.zip.ZipOutputStream(file)){
                if(zip!=null)zip.setLevel(0);
                int n=0;
                for(Map<String,Object> row:rows){
                    if(exportCancelled)return 0;
                    byte[] raw=worker.submit(()->libraryRaw(row)).get();
                    if(exportCancelled)return 0;
                    byte[] image=png(raw,false);
                    if(image.length==0)throw new java.io.IOException("Could not encode photo");
                    n++;
                    if(zip==null)file.write(image);
                    else{
                        zip.putNextEntry(new java.util.zip.ZipEntry(String.format(Locale.ROOT,"Photo-%03d.png",n)));
                        zip.write(image);zip.closeEntry();
                    }
                    exportDone=n;
                }
            }
            synchronized(this){
                if(exportCancelled)return 0;
                exportCommitting=true;
            }
            try(java.io.InputStream input=new java.io.FileInputStream(temp);
                java.io.OutputStream stream=getContentResolver().openOutputStream(uri,"wt")){
                if(stream==null)throw new java.io.IOException("Cannot open document");
                byte[] buffer=new byte[65536];
                for(int n;(n=input.read(buffer))!=-1;)stream.write(buffer,0,n);
            }
            return rows.size();
        }finally{temp.delete();}
    }
    private Book book;
    private Book.Style style;
    private int page;
    private final Map<Integer,Uri> photos=new HashMap<>();
    private int nextPhoto;
    private int[] sampled,scanPixels;
    private int sampledPage=-1;
    private int scanWidth,scanHeight;
    private Main.State lastLook;
    private String approvedGeometry;
    // A cached proof can be displayed without reconstructing the original crop.
    // Materialise it only for the tools that read pre-dither pixels.
    private int[] resized(){
        if(lastLook==null||source==null||ready!=revision)throw new IllegalStateException("Wait for the preview");
        if(!approvedGeometry.equals(finalCache.geometry)){
            Bitmap canvas=lastLook.lanczos?null:Bitmap.createBitmap(1200,1600,Bitmap.Config.ARGB_8888);
            try{finalCache.update(approvedGeometry,Main.resize(lastLook,source,canvas,canvas==null?null:new Canvas(canvas)));}
            finally{if(canvas!=null)canvas.recycle();}
        }
        return finalCache.pixels;
    }
    private String analysisGeometry;
    private boolean analysisAdvanced;
    private List<Map<String,Object>> analysis;
    private Object sheet(MethodCall m){
        Panel[] tables=bank(0,true).panels;
        Main.State v=lastLook.copy();
        if(v.pc||v.profile==Profile.MANGA)throw new IllegalArgumentException("Use a colour profile");
        int x=val(m,"x")&~1,y=val(m,"y");
        int first=v.calibration<0||tables[0]==null?-1:0;
        int second=v.calibration>=3?v.calibration:first<0?-1:tables[2]!=null?2:tables[1]!=null?1:-1;
        int[] modes={-1,-1,9,9,12,13};
        if(first==second){modes[1]=1;modes[3]=2;}
        byte[] raw=new byte[Studio.SIZE];Arrays.fill(raw,(byte)17);
        int[] paper=paper();
        for(int i=0;i<6;i++){
            int index=i%2==0?first:second;
            v.selectTable(index);v.auto=modes[i]<0;v.mode=Math.max(0,modes[i]);
            Bitmap canvas=Bitmap.createBitmap(1200,1600,Bitmap.Config.ARGB_8888);
            byte[] sample=Main.process(v,source,resized().clone(),canvas,new Canvas(canvas),-1,()->0,
                prefs().getBoolean("measured",false),paper,tables);
            LabSheet.place(raw,sample,i,x,y);
            Main.stamp(raw,i,DisplayNames.label(5,index<0?"Off":SpectraLooks.label(index,tables))+" / "+
                DisplayNames.label(4,v.auto?"Profile default":SkipperHybrid.valid(v.mode)?SkipperHybrid.name(v.mode):Main.modeName(v.mode)));
        }
        return show(raw);
    }
    private int[] paper(){
        int[] colors=Arrays.copyOf(Studio.PAPER,CalibrationPreferences.count(prefs()));
        for(int i=0;i<colors.length;i++)colors[i]=prefs().getInt("ink"+i,colors[i]);
        return colors;
    }
    private java.io.File dir(boolean stars){return new java.io.File(getFilesDir(),stars?"favourites":"sent");}
    private java.io.File item(MethodCall m){
        String name=m.argument("name");
        if(!name.matches("[a-f0-9-]+[.]e13"))throw new IllegalArgumentException();
        return new java.io.File(dir(m.argument("stars")),name);
    }
    private byte[] target(boolean extra){
        byte[] raw=extra?auxiliary:(ready==revision?approved:null);
        if(raw==null)throw new IllegalStateException("Refresh the preview first");
        return raw;
    }
    @Override void sent(){
        byte[] raw=transmitting;
        final String info=sendInfo,frame=prefs().getString("hardware","skipper");
        final long elapsed=android.os.SystemClock.elapsedRealtime()-startedSend;
        final long generation=sendGeneration;
        if(raw!=null&&prefs().getBoolean("keep",true))worker.execute(()->{
            try{String saved=library().record(false,raw,new org.json.JSONObject(info).put("duration",elapsed).put("frame",frame));
                if(generation==sendGeneration)ratingTarget=saved;}
            catch(Exception e){runOnUiThread(()->android.widget.Toast.makeText(this,"Could not save history",0).show());}
        });
    }
    private byte[] png(byte[] raw,boolean thumb){
        Bitmap b=Bitmap.createBitmap(Studio.preview(raw,Photo.palette),1200,1600,Bitmap.Config.ARGB_8888);
        if(thumb){Bitmap small=Bitmap.createScaledBitmap(b,180,240,true);b.recycle();b=small;}
        ByteArrayOutputStream stream=new ByteArrayOutputStream();
        b.compress(Bitmap.CompressFormat.PNG,100,stream);b.recycle();
        return stream.toByteArray();
    }
    private Object show(byte[] raw){
        byte[] preview=png(raw,false);auxiliary=raw;extraInfo="{}";return preview;
    }
    // Saved photos are the exact transmitted wire raster, not the source image.
    // Use the same paper colours as the editor's E Ink preview.
    private static byte[] savedProofPng(int[] pixels,int width,int height){
        Bitmap b=Bitmap.createBitmap(pixels,width,height,Bitmap.Config.ARGB_8888);
        try{
            ByteArrayOutputStream stream=new ByteArrayOutputStream();
            if(!b.compress(Bitmap.CompressFormat.PNG,100,stream))throw new IllegalStateException("Could not encode saved preview");
            return stream.toByteArray();
        }finally{b.recycle();}
    }
    private byte[] savedThumbnail(byte[] raw){
        return savedProofPng(SavedPanelPreview.thumbnail(raw,
            prefs().getBoolean("libraryInkPreview",true)?paper():Photo.palette),SavedPanelPreview.WIDTH,SavedPanelPreview.HEIGHT);
    }
    private Object showSaved(byte[] raw){
        byte[] preview=savedProofPng(Studio.preview(raw,paper()),Photo.W,Photo.H);
        // The preview is display-only. Re-sending and sharing still use the original packed raster.
        auxiliary=raw;
        return preview;
    }
    private Object openBook(Uri uri)throws Exception{
        String key="reading."+android.util.Base64.encodeToString(java.security.MessageDigest.getInstance("SHA-256").digest(uri.toString().getBytes("UTF-8")),2);
        if(book!=null){book.close();book=null;}
        try(java.io.InputStream in=getContentResolver().openInputStream(uri)){
            book=new Book(getCacheDir(),in,key);
        }
        style=new Book.Style();
        style.margin=prefs().getInt(key+"m",book.text()?56:0);
        style.size=prefs().getInt(key+"s",46);
        style.mono=prefs().getBoolean(key+"b",!book.type().equals("Comic"));
        style.manga=prefs().getBoolean(key+"manga",false);
        page=book.paginate(style,prefs().getInt(key,0));
        Object out=readPage(page,style);
        try{
            getContentResolver().takePersistableUriPermission(uri,Intent.FLAG_GRANT_READ_URI_PERMISSION);
            String old=prefs().getString("recentBook",null);
            prefs().edit().putString("recentBook",uri.toString()).apply();
            if(old!=null&&!old.equals(uri.toString()))getContentResolver().releasePersistableUriPermission(Uri.parse(old),1);
        }catch(Exception ignored){}
        return out;
    }
    private Object readPage(int index,Book.Style s)throws Exception{
        byte[] raw=book.render(index,s,prefs().getBoolean("calibrationOff",false)?null:bank(0,false).panels[0]);
        Map<String,Object> out=new HashMap<>();
        out.put("preview",show(raw));out.put("page",index);out.put("count",book.count());
        out.put("type",book.type());out.put("mono",s.mono);out.put("manga",s.manga);
        out.put("size",s.size);out.put("margin",s.margin);
        style=s;page=index;
        String k=book.key;
        prefs().edit().putInt(k,index).putInt(k+"m",s.margin).putInt(k+"s",s.size)
          .putBoolean(k+"b",s.mono).putBoolean(k+"manga",s.manga).apply();
        return out;
    }
    private Object chartPhoto(Uri uri)throws Exception{
        sampled=null;sampledPage=-1;
        Bitmap b=ImageDecoder.decodeBitmap(ImageDecoder.createSource(getContentResolver(),uri),(decoder,info,s)->{
            decoder.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);
            int w=info.getSize().getWidth(),h=info.getSize().getHeight();
            double f=Math.min(1,1500.0/Math.max(w,h));
            decoder.setTargetSize(Math.max(1,(int)(w*f)),Math.max(1,(int)(h*f)));
        });
        int w=b.getWidth(),h=b.getHeight();int[] pixels=new int[w*h];b.getPixels(pixels,0,w,0,0,w,h);
        scanPixels=pixels;scanWidth=w;scanHeight=h;
        ByteArrayOutputStream jpg=new ByteArrayOutputStream();
        b.compress(Bitmap.CompressFormat.JPEG,92,jpg);b.recycle();
        Map<String,Object> out=new HashMap<>();
        out.put("photo",jpg.toByteArray());out.put("ratio",(double)w/h);
        Finder.Result found=Finder.find(pixels,w,h);
        if(found!=null)out.putAll(reviewScan(found));
        return out;
    }
    private Map<String,Object> reviewScan(Finder.Result found){
        sampled=CalibrationFit.fit(found,scanPixels,scanWidth,scanHeight);
        sampledPage=found.page;
        Map<String,Object> out=new HashMap<>();
        out.put("colors",sampled);out.put("page",sampledPage);
        out.put("message",found.message);out.put("quality",found.quality);
        out.put("confidence",found.confidence);
        double[] points=new double[found.points.length];
        for(int i=0;i<points.length;i++)points[i]=found.points[i]/(i%2==0?scanWidth:scanHeight);
        out.put("points",points);
        return out;
    }
    private Object manual(MethodCall m){
        List<Number> coords=m.arguments();
        float[] taps=new float[coords.size()];
        for(int i=0;i<taps.length;i++)taps[i]=coords.get(i).floatValue()*(i%2==0?scanWidth:scanHeight);
        Finder.Result found;
        if(taps.length==8)found=Finder.align(scanPixels,scanWidth,scanHeight,taps);
        else{
            int[] picked=new int[6];
            for(int i=0;i<6;i++)picked[i]=Recovery.spot(scanPixels,scanWidth,scanHeight,taps[2*i],taps[2*i+1]);
            found=new Finder.Result(new float[8],taps,picked);
        }
        if(found==null)throw new IllegalArgumentException("Check ring order and try again");
        return reviewScan(found);
    }
    private synchronized void installCalibration(int[] colors){
        if(colors!=null&&!DerivedTableBank.validSamples(colors))
            throw new IllegalArgumentException("Retake the calibration chart in even light");
        SharedPreferences.Editor e=prefs().edit();
        for(int i=0;i<CalibrationSheet.PROFESSIONAL;i++){
            if(colors!=null&&i<colors.length)e.putInt("ink"+i,colors[i]);else e.remove("ink"+i);
        }
        e.putBoolean("measured",colors!=null).putBoolean("mix51",colors!=null&&colors.length>=51).putInt("measurementCount",colors==null?6:colors.length).apply();
        resetTables();
    }
    private boolean ringlet(){return "ringlet".equals(prefs().getString("hardware","skipper"));}
    private boolean otherDevice(){return "other".equals(prefs().getString("hardware","skipper"));}
    private String panelPrefix(){return otherDevice()?"other.panel.":ringlet()?"ringlet.panel.":"panel.";}
    private int[] calibrationProfile(String name) throws org.json.JSONException {
        if(name==null){
            if(!prefs().getBoolean("measured",false))throw new IllegalStateException("Measure the chart before exporting");
            return paper();
        }
        org.json.JSONArray values=new org.json.JSONArray(prefs().getString(panelPrefix()+name,"[]"));
        if(!CalibrationSheet.validLength(values.length()))throw new IllegalArgumentException("Calibration profile not found");
        int[] colors=new int[values.length()];
        for(int i=0;i<colors.length;i++)colors[i]=values.getInt(i);
        if(!DerivedTableBank.validSamples(colors))throw new IllegalArgumentException("Invalid camera calibration");
        return colors;
    }

    // Keep the active ink keys shared with Classic Studio. Older installs used Skipper.
    private synchronized boolean selectHardware(String model) throws Exception {
        if(!"skipper".equals(model)&&!"ringlet".equals(model)&&!"other".equals(model))throw new IllegalArgumentException();
        SharedPreferences preferences=prefs();
        String previous=preferences.getString("hardware","skipper");
        SharedPreferences.Editor edit=preferences.edit().putString("hardware",model);
        if(!model.equals(previous)){
            if(preferences.getBoolean("measured",false))
                edit.putString("camera."+previous,new org.json.JSONArray(paper()).toString());
            else edit.remove("camera."+previous);
            org.json.JSONArray saved=new org.json.JSONArray(preferences.getString("camera."+model,"[]"));
            int n=saved.length();
            if(n!=0&&!CalibrationSheet.validLength(n))throw new IllegalStateException("Invalid frame calibration");
            for(int i=0;i<CalibrationSheet.PROFESSIONAL;i++){
                if(i<n)edit.putInt("ink"+i,saved.getInt(i));
                else edit.remove("ink"+i);
            }
            edit.putBoolean("measured",n>0).putBoolean("mix51",n>=51).putInt("measurementCount",n==0?6:n);
        }
        // This runs on the worker. Persist model and calibration together.
        boolean stored=edit.commit();
        resetTables();
        return stored;
    }
    // Run on the same worker as saves, copies and tag edits, only after a
    // new working copy has been successfully written. No gallery/sent files
    // are involved. A cleanup error must not turn a successful save into a failure.
    private void pruneProjects(Projects projects,String saved){
        try{
            int limit=prefs().getInt("projectLimit",0);
            if(limit<=0||limit>10000)return;
            org.json.JSONObject tags=new org.json.JSONObject(prefs().getString("projectTags","{}"));
            Set<String> favourites=new HashSet<>();
            for(Iterator<String> keys=tags.keys();keys.hasNext();){
                String id=keys.next();
                org.json.JSONObject fields=tags.getJSONObject(id);
                if(fields.has("star")&&!(fields.get("star") instanceof Boolean))
                    throw new IllegalStateException("Invalid favourite metadata");
                if(fields.optBoolean("star",false))favourites.add(id);
            }
            boolean changed=false;
            for(String id:projects.expired(limit,favourites,saved)){
                library().trash("project",id);
                if(projects.file(id,".json").exists()){
                    android.util.Log.w("OpenReflection","Could not remove old project "+id);
                    continue;
                }
                FileMemo.remove(getCacheDir(),id);RenderDisk.clear(getCacheDir());
                tags.remove(id);
                changed=true;
            }
            if(changed&&!prefs().edit().putString("projectTags",tags.toString()).commit())
                android.util.Log.w("OpenReflection","Could not persist project cleanup metadata");
        }catch(Exception e){
            android.util.Log.w("OpenReflection","Automatic project cleanup incomplete",e);
        }
    }

    private Object action(MethodCall m)throws Exception{
        switch(m.method){
        case "clearLab":for(int k=0;k<4;k++)lab.set(k,null);return true;
        case "labSheet":{
            byte[] sheet=new byte[Studio.SIZE];
            int x=(val(m,"x")-300)&~1,y=val(m,"y")-400;
            for(int k=0;k<4;k++){
                byte[] raw=lab.get(k);if(raw==null)throw new IllegalStateException("Wait for previews");
                for(int j=0;j<800;j++)System.arraycopy(raw,(y+j)*600+x/2,sheet,(k/2*800+j)*600+k%2*300,300);
            }
            return show(sheet);
        }
        case "projectTags":{
            LibraryStore store=library();
            org.json.JSONObject before=store.tags(),after=new org.json.JSONObject((String)m.arguments);
            // Only explicit heart transitions touch saved pictures. Deleting
            // a project must leave its earlier snapshots and deliveries alone.
            for(Iterator<String> it=after.keys();it.hasNext();){
                String id=it.next();
                org.json.JSONObject old=before.optJSONObject(id);
                boolean was=old!=null&&old.optBoolean("star"),now=after.getJSONObject(id).optBoolean("star");
                if(was||!now)continue;
                Projects projects=new Projects(getFilesDir());
                org.json.JSONObject recipe=new org.json.JSONObject(projects.read(id)).getJSONObject("edit");
                Map<String,Object> values=new HashMap<>(),row=new HashMap<>();
                for(Iterator<String> keys=recipe.keys();keys.hasNext();){
                    String key=keys.next();values.put(key,recipe.get(key));
                }
                row.put("kind","project");row.put("id",id);row.put("edit",values);
                store.record(true,libraryRaw(row),new org.json.JSONObject().put("project",id).put("edit",recipe));
            }
            for(Iterator<String> it=before.keys();it.hasNext();){
                String id=it.next();
                if(!before.getJSONObject(id).optBoolean("star")||
                    (after.has(id)&&after.getJSONObject(id).optBoolean("star"))||
                    !new Projects(getFilesDir()).file(id,".json").exists())continue;
                for(java.io.File f:store.list(true))
                    if(id.equals(LibraryStore.read(LibraryStore.meta(f)).optString("project")))
                        store.trash("favorite",f.getName());
            }
            store.tags(after);return true;
        }
        case "smartFrame":{
            Bitmap input=source;
            if(input==null||lastLook==null||ready!=revision)return null;
            Main.State v=lastLook.copy();
            v.align(input,true);
            Bitmap small=Bitmap.createBitmap(120,160,Bitmap.Config.ARGB_8888);
            int[] pixels=new int[120*160];
            try{
                Canvas canvas=new Canvas(small);
                canvas.drawColor(Color.WHITE);
                canvas.translate(60,80);
                canvas.scale((v.flip?-120f:120f)/v.width(input),160f/v.height(input));
                canvas.rotate(v.rot);
                canvas.drawBitmap(input,null,new RectF(-input.getWidth()/2f,-input.getHeight()/2f,
                    input.getWidth()/2f,input.getHeight()/2f),new Paint(Paint.FILTER_BITMAP_FLAG));
                small.getPixels(pixels,0,120,0,0,120,160);
            }finally{small.recycle();}
            float w=v.width(input)*v.scale,h=v.height(input)*v.scale;
            float x=FrameTools.focus(pixels,120,160,(1200-2*v.mat)/w,true);
            float y=FrameTools.focus(pixels,120,160,(1600-2*v.mat)/h,false);
            return Arrays.asList(FrameTools.cropOffset(x,w,1200,v.mat),FrameTools.cropOffset(y,h,1600,v.mat));
        }
        case "renderReport":{
            RenderReport report=new RenderReport(resized(),target(false),paper());
            Bitmap heat=Bitmap.createBitmap(report.heat,300,400,Bitmap.Config.ARGB_8888);
            ByteArrayOutputStream png=new ByteArrayOutputStream();
            heat.compress(Bitmap.CompressFormat.PNG,100,png);heat.recycle();
            Map<String,Object> data=new HashMap<>();
            data.put("image",png.toByteArray());data.put("counts",report.counts);
            data.put("outside",report.outside);data.put("black",report.clippedBlack);
            data.put("white",report.clippedWhite);data.put("changes",report.changes);
            data.put("error",report.mean);
            data.put("accuracy",savedProofPng(report.accuracy,300,400));
            data.put("crop",savedProofPng(report.crop,300,400));
            data.put("bands",report.bands);
            return data;
        }
        case "homeGroups":return library().homeGroups((int)m.arguments);
        case "libraryIndex":return library().index();
        case "libraryStacks":{
            if(!(m.arguments instanceof String)||((String)m.arguments).length()>1048576)
                throw new IllegalArgumentException("Invalid library stacks");
            org.json.JSONObject stacks=new org.json.JSONObject((String)m.arguments);
            return prefs().edit().putString("libraryStacks",stacks.toString()).commit();
        }
        case "libraryBrowse":{
            if(!(m.arguments instanceof String)||((String)m.arguments).length()>65536)
                throw new IllegalArgumentException("Invalid library preferences");
            org.json.JSONObject browse=new org.json.JSONObject((String)m.arguments);
            return prefs().edit().putString("libraryBrowse",browse.toString()).commit();
        }
        case "librarySummaries":{
            org.json.JSONObject summaries=new org.json.JSONObject();
            Projects projects=new Projects(getFilesDir());
            for(Object row:projects.list(false)){
                String id=(String)((List<?>)row).get(0);
                try{
                    org.json.JSONObject edit=new org.json.JSONObject(projects.read(id)).getJSONObject("edit");
                    org.json.JSONObject fields=new org.json.JSONObject();
                    for(String key:new String[]{"Profile","Color","Dither"})fields.put(key,edit.opt(key));
                    summaries.put(id,fields);
                }catch(java.io.IOException|org.json.JSONException ignored){/* One unreadable edit must not hide others. */}
            }
            return summaries.toString();
        }
        case "libraryStorage":{
            LibraryStore store=library();
            Map<String,Object> sizes=new LinkedHashMap<>();
            sizes.put("Projects",LibraryStore.size(new java.io.File(getFilesDir(),"projects")));
            sizes.put("Favourites",LibraryStore.size(dir(true)));
            sizes.put("Sent",LibraryStore.size(dir(false)));
            sizes.put("Recently deleted",LibraryStore.size(new java.io.File(getFilesDir(),"recently-deleted")));
            sizes.put("Cache",LibraryStore.size(getCacheDir()));
            return sizes;
        }
        case "sentLimit":{
            int count=(Integer)m.arguments;
            if(!Arrays.asList(0,12,24,48,100).contains(count))throw new IllegalArgumentException();
            return prefs().edit().putInt("sentLimit",count).commit();
        }
        case "libraryEdit":return new org.json.JSONObject(new Projects(getFilesDir()).read((String)m.arguments)).getJSONObject("edit").toString();
        case "libraryReview":case "libraryProof":return libraryPreview((Map<String,Object>)m.arguments,m.method.equals("libraryReview"));
        case "libraryPin":{
            Map<String,Object> row=(Map<String,Object>)m.arguments;
            library().record(true,libraryRaw(row),new org.json.JSONObject((String)row.get("details")));
            return true;
        }
        case "libraryAlbum":{
            java.io.File f=item(m);
            if(!f.exists())throw new java.io.FileNotFoundException();
            java.io.File side=LibraryStore.meta(f);
            org.json.JSONObject info=LibraryStore.read(side);
            LibraryStore.write(side,info.put("album",(String)m.argument("album")));
            if(info.has("date"))side.setLastModified(info.getLong("date"));
            return true;
        }
        case "libraryTrash":return library().trash(m.argument("kind"),m.argument("id"));
        case "libraryRestore":case "libraryPurge":library().restore((String)m.arguments,m.method.equals("libraryPurge"));return true;
        case "projects":
            try{library().deleted(true);}catch(Exception error){android.util.Log.w("OpenReflection","Cleanup deferred",error);}
            return new Projects(getFilesDir()).list(!Boolean.TRUE.equals(m.arguments));
        case "projectThumb":return new Projects(getFilesDir()).thumbnail((String)m.arguments);
        case "saveProject":{
            if(source==null||val(m,"epoch")!=sourceEpoch)return false;
            Projects projects=new Projects(getFilesDir());
            String id=m.argument("id");
            boolean added=!projects.file(id,".json").exists();
            projects.save(id,source,m.argument("state"),m.argument("thumb"));
            editInfo=new org.json.JSONObject().put("project",id)
                .put("edit",new org.json.JSONObject((String)m.argument("state")).getJSONObject("edit")).toString();
            if(added)pruneProjects(projects,id);
            return true;
        }
        case "copyProject":{
            Projects projects=new Projects(getFilesDir());
            String next=m.argument("next");
            projects.copy(m.argument("id"),next);
            pruneProjects(projects,next);
            return true;
        }
        case "removeProject":{
            String token=library().trash("project",(String)m.arguments);
            FileMemo.remove(getCacheDir(),(String)m.arguments);RenderDisk.clear(getCacheDir());
            return token;
        }
        case "openProject":{
            Projects projects=new Projects(getFilesDir());
            String id=(String)m.arguments;String data=projects.read(id);
            replaceSource(projects.open(id));
            editInfo=new org.json.JSONObject().put("project",id).put("edit",new org.json.JSONObject(data).getJSONObject("edit")).toString();
            return data;
        }
        case "manual":return manual(m);
        case "releaseScan":scanPixels=null;sampled=null;sampledPage=-1;return true;
        case "sheet":return sheet(m);
        case "refreshBudget":return refreshBudget();
        case "refreshMotionBudget":refreshBudget();return motionConstrained;
        case "setAnimationMode":{
            if(!Arrays.asList("Off","Minimal","Adaptive","Full").contains(m.arguments))throw new IllegalArgumentException();
            return prefs().edit().putString("animationMode",(String)m.arguments).commit();
        }
        case "setRenderBudget":{
            if(!Arrays.asList("Power saving","Balanced","Performance").contains(m.arguments))throw new IllegalArgumentException();
            prefs().edit().putString("renderBudget",(String)m.arguments).apply();
            refreshBudget();return true;
        }
        case "ratingTarget":return ratingTarget;
        case "frameFeedback":{
            if(!prefs().getBoolean("learnAuto",false))return false;
            String model=m.argument("frame"),name=m.argument("name"),rating=m.argument("rating");
            if(!Arrays.asList("skipper","ringlet").contains(model)||
                !Arrays.asList("Too dark","Too bright","Too grainy","Lost detail","Too saturated","Washed out","Looks right").contains(rating))
                throw new IllegalArgumentException();
            java.io.File file=library().image(false,name);
            if(!file.isFile()||!model.equals(LibraryStore.read(LibraryStore.meta(file)).optString("frame")))return false;
            // One replaceable vote per sent record. Keep only the last 24
            // ratings per frame model, never the photo, path or recipe.
            String key="frameFeedback."+model;
            org.json.JSONArray old=new org.json.JSONArray(prefs().getString(key,"[]"));
            org.json.JSONArray next=new org.json.JSONArray();
            next.put(new org.json.JSONObject().put("id",name).put("rating",rating));
            for(int i=0;i<old.length()&&next.length()<24;i++){
                org.json.JSONObject vote=old.getJSONObject(i);
                if(!name.equals(vote.optString("id")))next.put(vote);
            }
            return prefs().edit().putString(key,next.toString()).commit();
        }
        case "learnAuto":{
            if(!prefs().getBoolean("learnAuto",false))return false;
            List<Number> weights=m.argument("weights");
            if(weights==null||weights.size()!=6)return false;
            SharedPreferences.Editor editor=prefs().edit();
            for(int i=0;i<6;i++)editor.putFloat("autoBias"+i,Math.max(-1f,Math.min(1f,weights.get(i).floatValue())));
            editor.apply();return true;
        }
        case "setAutoPreferences":{
            String speed=m.argument("speed");
            if(!Arrays.asList("Fast","Balanced","Thorough").contains(speed))throw new IllegalArgumentException();
            String preference=m.argument("preference");
            List<String> locks=m.argument("locks");
            if(!Arrays.asList("Balanced","Smooth","Detailed","Colourful","Natural","Night","Illustration").contains(preference)||
                locks==null||!Arrays.asList("Color","Dither","Brightness","Saturation","Framing").containsAll(locks))
                throw new IllegalArgumentException("Invalid Auto preferences");
            SharedPreferences.Editor editor=prefs().edit();
            if(Boolean.TRUE.equals(m.argument("reset"))){
                for(int i=0;i<6;i++)editor.remove("autoBias"+i);
                editor.remove("frameFeedback.skipper").remove("frameFeedback.ringlet");
            }
            if(m.hasArgument("review"))editor.putBoolean("reviewAuto",Boolean.TRUE.equals(m.argument("review")));
            if(m.hasArgument("learn"))editor.putBoolean("learnAuto",Boolean.TRUE.equals(m.argument("learn")));
            return editor.putString("autoPreference",preference).putString("autoSpeed",speed)
                .putStringSet("autoLocks",new HashSet<>(locks)).commit();
        }
        case "setAppearance":{
            String theme=(String)m.arguments;
            if(!Arrays.asList("Dark","Light","OLED").contains(theme))throw new IllegalArgumentException();
            prefs().edit().putString("appearance",theme).apply();
            return true;
        }
        case "setDefaultProfile":{
            if(!(m.arguments instanceof String))throw new IllegalArgumentException("Select a profile");
            String name=(String)m.arguments;
            if(name.startsWith("look:")){
                if(!new org.json.JSONObject(prefs().getString("flutterPresets","{}")).has(name.substring(5)))
                    throw new IllegalArgumentException("Profile unavailable");
            }else if(name.isEmpty()||!((List<?>)((Map<?,?>)catalog()).get("Profile")).contains(name))
                throw new IllegalArgumentException("Profile unavailable");
            return prefs().edit().putString("defaultProfile",name).commit();
        }
        case "setDerivativeBase":{
            if(!(m.arguments instanceof String))throw new IllegalArgumentException("Choose a base LUT");
            String next=(String)m.arguments;
            if(!DerivedTableBank.choices(measuredBase(),privatePlus!=null).contains(next))
                throw new IllegalArgumentException("Base LUT unavailable");
            if(next.equals(derivativePreference()))return true;
            if(!prefs().edit().putString("derivativeBasePreference",next).commit())return false;
            resetTables();
            return true;
        }
        case "setProjectLimit":{
            if(!(m.arguments instanceof Integer))throw new IllegalArgumentException("Invalid project limit");
            int limit=(Integer)m.arguments;
            if(limit<0||limit>10000)throw new IllegalArgumentException("Invalid project limit");
            return prefs().edit().putInt("projectLimit",limit).commit();
        }
        case "saveWorkspace":{
            String label=(String)m.arguments;
            org.json.JSONObject all=new org.json.JSONObject(prefs().getString("frameWorkspaces","{}"));
            if(label.trim().isEmpty()||all.has(label))throw new IllegalArgumentException("Choose a different name");
            org.json.JSONObject snapshot=new org.json.JSONObject().put("model",prefs().getString("hardware","skipper"))
                .put("camera",prefs().getBoolean("measured",false)?new org.json.JSONArray(paper()):new org.json.JSONArray())
                .put("profile",prefs().getString("defaultProfile",null)).put("base",derivativePreference())
                .put("fast",prefs().getBoolean("fast",false)).put("confirm",prefs().getBoolean("confirmSend",false));
            return prefs().edit().putString("frameWorkspaces",all.put(label,snapshot).toString()).commit();
        }
        case "openWorkspace":{
            org.json.JSONObject snapshot=new org.json.JSONObject(prefs().getString("frameWorkspaces","{}")).getJSONObject((String)m.arguments);
            String model=snapshot.getString("model"),previous=prefs().getString("hardware","skipper");
            org.json.JSONArray colors=snapshot.getJSONArray("camera");
            int count=colors.length();
            if(count!=0&&!CalibrationSheet.validLength(count))throw new IllegalArgumentException("Invalid frame calibration");
            SharedPreferences.Editor change=prefs().edit();
            if(!model.equals(previous)){
                if(prefs().getBoolean("measured",false))change.putString("camera."+previous,new org.json.JSONArray(paper()).toString());
                else change.remove("camera."+previous);
            }
            for(int i=0;i<CalibrationSheet.PROFESSIONAL;i++){
                if(i<count)change.putInt("ink"+i,colors.getInt(i));else change.remove("ink"+i);
            }
            boolean ok=change.putString("hardware",model).putBoolean("measured",count>0).putBoolean("mix51",count>=51)
                .putInt("measurementCount",count==0?6:count).putString("defaultProfile",snapshot.optString("profile",null))
                .putString("derivativeBasePreference",snapshot.getString("base")).putBoolean("fast",snapshot.getBoolean("fast"))
                .putBoolean("confirmSend",snapshot.getBoolean("confirm")).commit();
            resetTables();return ok;
        }
        case "profileManager":{
            SharedPreferences.Editor change=prefs().edit().putString("flutterPresets",m.argument("profiles"))
                .putString("profileNotes",m.argument("notes"));
            if(m.hasArgument("default"))change.putString("defaultProfile",m.argument("default"));
            return change.commit();
        }
        case "setHardware":return selectHardware((String)m.arguments);
        case "removePlus":return changePlus(null,true);
        case "settings":
            Map<String,Object> opts=new HashMap<>();
            for(String k:new String[]{"fast","adaptiveBle","keep","measured","mix51","advanced","calibrationOff","highContrast","confirmSend"})
                opts.put(k,prefs().getBoolean(k,k.equals("keep")));
            opts.put("measurementCount",CalibrationPreferences.count(prefs()));
            opts.put("appearance",prefs().getString("appearance","Dark"));
            opts.put("defaultProfile",prefs().getString("defaultProfile",null));
            opts.put("sentLimit",library().limit());
            opts.put("autoLibrarySync",automaticSyncEnabled());
            opts.put("libraryInkPreview",prefs().getBoolean("libraryInkPreview",true));
            opts.put("projectLimit",prefs().getInt("projectLimit",0));
            opts.put("constrained",refreshBudget());
            opts.put("renderBudget",prefs().getString("renderBudget","Balanced"));
            opts.put("animationMode",prefs().getString("animationMode","Adaptive"));
            opts.put("startupAnimation",prefs().getBoolean("startupAnimation",true));
            opts.put("motionConstrained",motionConstrained);
            opts.put("reviewAuto",prefs().getBoolean("reviewAuto",false));
            opts.put("learnAuto",prefs().getBoolean("learnAuto",false));
            List<Double> biases=new ArrayList<>();
            for(int i=0;i<6;i++)biases.add((double)prefs().getFloat("autoBias"+i,0));
            opts.put("autoBias",biases);
            opts.put("frameFeedback",prefs().getString("frameFeedback."+prefs().getString("hardware","skipper"),"[]"));
            opts.put("autoSpeed",prefs().getString("autoSpeed","Thorough"));
            opts.put("autoPreference",prefs().getString("autoPreference","Balanced"));
            opts.put("autoLocks",new ArrayList<>(prefs().getStringSet("autoLocks",Collections.singleton("Framing"))));
            opts.put("hardware",prefs().getString("hardware",""));
            opts.put("calibrationDraft",prefs().getString("calibrationDraft."+opts.get("hardware"),""));
            opts.put("privatePlus",privatePlus!=null);
            opts.put("derivativeBase",derivativeBase());
            opts.put("derivativeBasePreference",derivativePreference());
            opts.put("derivativeBaseOptions",DerivedTableBank.choices(measuredBase(),privatePlus!=null));
            List<String> banks=new ArrayList<>();
            for(String name:prefs().getAll().keySet())if(name.startsWith(panelPrefix()))banks.add(name.substring(panelPrefix().length()));
            Collections.sort(banks);opts.put("banks",banks);
            opts.put("proEdit",prefs().getBoolean("proEdit",prefs().getBoolean("advanced",false)));
            opts.put("recent",prefs().contains("recentBook"));
            opts.put("workspaces",prefs().getString("frameWorkspaces","{}"));
            opts.put("profileNotes",prefs().getString("profileNotes","{}"));
            opts.put("presets",prefs().getString("flutterPresets","{}"));return opts;
        case "calibrationDraft":{
            String draftKey="calibrationDraft."+prefs().getString("hardware","");
            if(m.arguments==null)return prefs().edit().remove(draftKey).commit();
            if(!(m.arguments instanceof String)||((String)m.arguments).length()>4096)
                throw new IllegalArgumentException("Invalid calibration draft");
            org.json.JSONObject draft=new org.json.JSONObject((String)m.arguments);
            int step=draft.getInt("step");
            if(step<0||step>6)throw new IllegalArgumentException("Invalid calibration step");
            org.json.JSONArray samples=draft.optJSONArray("first");
            if(samples!=null&&samples.length()!=51)throw new IllegalArgumentException("Invalid calibration samples");
            return prefs().edit().putString(draftKey,draft.toString()).commit();
        }
        case "setLanguage":{
            if(!(m.arguments instanceof String))throw new IllegalArgumentException("Invalid language");
            String language=(String)m.arguments;
            if(!language.matches("[a-z]{2,3}(?:-[A-Za-z]{2,4})?"))throw new IllegalArgumentException("Invalid language");
            return prefs().edit().putString("languageCode",language).putBoolean("norwegian","nb".equals(language)).commit();
        }
        case "setting":
            String key=m.argument("key");
            if("autoLibrarySync".equals(key))return automaticSync(Boolean.TRUE.equals(m.argument("value")));
            if(!Arrays.asList("fast","adaptiveBle","keep","advanced","calibrationOff","norwegian","highContrast","confirmSend","proEdit","tourSeen","startupAnimation","libraryInkPreview").contains(key))throw new IllegalArgumentException();
            if("norwegian".equals(key))return prefs().edit().putBoolean(key,m.argument("value"))
                .putString("languageCode",Boolean.TRUE.equals(m.argument("value"))?"nb":"en").commit();
            if("startupAnimation".equals(key))return prefs().edit().putBoolean(key,m.argument("value")).commit();
            prefs().edit().putBoolean(key,m.argument("value")).apply();return true;
        case "presets":prefs().edit().putString("flutterPresets",(String)m.arguments).apply();return true;
        case "chart":return show(CalibrationSheet.chart(m.arguments==null?0:((Number)m.arguments).intValue()));
        case "acceptSheet":
            if(sampledPage!=0||sampled==null||sampled.length!=51||!DerivedTableBank.validSamples(sampled))
                throw new IllegalStateException("Measure all patches on V2 sheet 1 first");
            return sampled.clone();
        case "applyProfessional":
            if(sampledPage!=1||sampled==null||sampled.length!=51)
                throw new IllegalStateException("Measure all patches on V2 sheet 2 first");
            installCalibration(CalibrationSheet.combine((int[])m.arguments,sampled));return true;
        case "apply":
            if((boolean)m.arguments&&(sampled==null||sampledPage==1))throw new IllegalStateException();
            installCalibration((boolean)m.arguments?sampled:null);return true;
        case "panelSave":
            if(!prefs().getBoolean("measured",false))throw new IllegalStateException();
            prefs().edit().putString(panelPrefix()+m.arguments,new org.json.JSONArray(paper()).toString()).apply();return true;
        case "panelRemove":prefs().edit().remove(panelPrefix()+m.arguments).apply();return true;
        case "panelLoad":{
            if(!(m.arguments instanceof String))throw new IllegalArgumentException("Select a saved calibration");
            installCalibration(calibrationProfile((String)m.arguments));return true;
        }
        case "list":
            List<String> names=new ArrayList<>();
            for(java.io.File f:library().list((boolean)m.arguments))names.add(f.getName());
            return names;
        case "thumb":return savedThumbnail(Studio.read(item(m)));
        case "saved":{
            java.io.File f=item(m);
            extraInfo=LibraryStore.read(LibraryStore.meta(f)).toString();
            return showSaved(Studio.read(f));
        }
        case "remove":return library().trash((boolean)m.argument("stars")?"favorite":"sent",m.argument("name"));
        case "favoriteTransfer":
            library().record(true,target(false),new org.json.JSONObject(editInfo).put("project",(String)m.arguments));return true;
        case "star":{
            boolean extra=(boolean)m.arguments;
            library().record(true,target(extra),new org.json.JSONObject(extra?extraInfo:editInfo));return true;
        }
        case "resume":return openBook(Uri.parse(prefs().getString("recentBook","")));
        case "closeBook":if(book!=null)book.close();book=null;return true;
        case "page":
            Book.Style next=style.copy();
            next.mono=m.argument("mono");next.manga=m.argument("manga");
            next.size=val(m,"size");next.margin=val(m,"margin");
            int index=val(m,"page");
            if(style.size!=next.size||style.margin!=next.margin||style.manga!=next.manga)
                index=book.paginate(next,index);
            return readPage(index,next);
        case "collageCrop":{
            int id=val(m,"id");
            Uri uri=photos.get(id);
            if(uri==null)throw new IllegalArgumentException("Please select your photos again");
            return CollageInput.crop(getContentResolver(),uri,m.arguments());
        }
        case "collageKeep":{
            List<Integer> keep=m.arguments();
            photos.keySet().retainAll(keep);return true;
        }
        case "design":{
            byte[] data=m.arguments();
            Bitmap layout=BitmapFactory.decodeByteArray(data,0,data.length);
            if(layout==null||layout.getWidth()!=1200||layout.getHeight()!=1600)
                throw new IllegalArgumentException("Could not prepare the collage");
            replaceSource(layout);return true;
        }
        default:throw new IllegalArgumentException(m.method);
        }
    }
    private String outgoingLook,outgoingCalibration;
    private boolean extraExport;
    private void launch(MethodCall m,MethodChannel.Result result){
        if(picker!=null){result.error("busy","Picker already open",null);return;}
        picker=result;
        int code=722;
        Intent i=new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*");
        switch(m.method){
        case "camera":
            code=723;Capture.file(this).delete();
            i=new Intent(this,CalibrationCamera.class).putExtra("chartPage",m.arguments==null?-1:((Number)m.arguments).intValue());break;
        case "sample":code=724;i.setType("image/*");break;
        case "export":
            code=725;extraExport=(boolean)m.arguments;
            i=new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/png")
              .putExtra(Intent.EXTRA_TITLE,"OpenReflection.png");break;
        case "workspaceSave":
            restoreGroups=(List<String>)m.arguments;code=734;i=new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                .setType("application/zip").putExtra(Intent.EXTRA_TITLE,"OpenReflection.zip");break;
        case "workspaceRestore":code=735;restoreGroups=(List<String>)m.arguments;break;
        case "importPlus":code=729;break;
        case "exportCalibrationLut":
            code=730;outgoingCalibration=(String)m.arguments;
            i=new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
              .setType("application/octet-stream").putExtra(Intent.EXTRA_TITLE,
                CameraLut.filename(outgoingCalibration,prefs().getString("hardware","skipper")));break;
        case "importLook":code=727;break;
        case "exportLook":
            code=728;outgoingLook=(String)m.arguments;
            i=new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
              .setType("application/octet-stream").putExtra(Intent.EXTRA_TITLE,"OpenReflection.orlook");break;
        case "libraryExport":
            exportRows=new ArrayList<>();
                for(Map<String,Object> row:(List<Map<String,Object>>)m.arguments){
                    Map<String,Object> copy=new HashMap<>(row);
                    if(row.get("edit") instanceof Map)copy.put("edit",new HashMap<>((Map<?,?>)row.get("edit")));
                    exportRows.add(Collections.unmodifiableMap(copy));
                }
            code=733;
            boolean single=exportRows.size()==1;
            i=new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                .setType(single?"image/png":"application/zip").putExtra(Intent.EXTRA_TITLE,single?"OpenReflection.png":"OpenReflection.zip");break;
        case "batchZip":
            batchRecipe=m;code=731;i.setType("image/*").putExtra(Intent.EXTRA_ALLOW_MULTIPLE,true);break;
        case "photos":code=726;i.setType("image/*").putExtra(Intent.EXTRA_ALLOW_MULTIPLE,(boolean)m.arguments);break;
        }
        documentRequest=code;
        if(code==726&&launchPhotoPicker((boolean)m.arguments,code))return;
        try{startActivityForResult(i,code);}catch(Exception err){documentRequest=0;picker=null;result.error("picker",err.toString(),null);}
    }
    private boolean launchPhotoPicker(boolean multiple,int code){
        if(android.os.Build.VERSION.SDK_INT<33||!prefs().getBoolean("androidPicker",false))return false;
        try{
            Intent intent=new Intent(android.provider.MediaStore.ACTION_PICK_IMAGES).setType("image/*");
            if(multiple){
                if(android.provider.MediaStore.getPickImagesMaxLimit()<12)return false;
                intent.putExtra(android.provider.MediaStore.EXTRA_PICK_IMAGES_MAX,12);
            }
            startActivityForResult(intent,code);
            return true;
        }catch(android.content.ActivityNotFoundException|SecurityException unavailable){return false;}
    }
    private void sharePhoto(MethodCall call,MethodChannel.Result result){
        if(sending()||picker!=null){result.error("busy","Another action is running",null);return;}
        final byte[] raw;
        try{raw=target(Boolean.TRUE.equals(call.arguments));}
        catch(Exception e){result.error("preview","Refresh the preview first",null);return;}
        // Snapshot the approved wire raster, not the scaled screenshot or
        // current editor source. Match the established Export PNG path.
        worker.execute(()->{
            try{
                final java.io.File file=ReviewShareFile.store(ShareImageProvider.directory(this),png(raw,false));
                final Uri uri=ShareImageProvider.uri(this,file.getName());
                runOnUiThread(()->{
                    try{
                        if(isFinishing()||isDestroyed()||!hasWindowFocus())throw new IllegalStateException();
                        Intent intent=new Intent(Intent.ACTION_SEND).setType("image/png")
                            .putExtra(Intent.EXTRA_STREAM,uri)
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                        intent.setClipData(ClipData.newUri(getContentResolver(),"OpenReflection image",uri));
                        Intent chooser=Intent.createChooser(intent,null);
                        chooser.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                        startActivity(chooser);
                        result.success(true);
                    }catch(RuntimeException e){
                        file.delete();
                        result.error("share","Could not open the Android share sheet",null);
                    }
                });
            }catch(Exception e){runOnUiThread(()->result.error("share","Could not prepare the image",null));}
        });
    }
    private boolean automaticSyncEnabled(){return LibrarySyncJob.enabled(this);}
    private boolean automaticSync(boolean enable){return LibrarySyncJob.configure(this,enable);}
    private MethodChannel.Result notificationReply;
    @Override public void onRequestPermissionsResult(int request, String[] names, int[] grants) {
        super.onRequestPermissionsResult(request, names, grants);
        if (request == 7164 && notificationReply != null) {
            MethodChannel.Result reply = notificationReply;
            notificationReply = null;
            reply.success(grants.length > 0 && grants[0] == 0 && RemoteListener.enable(this));
        }
    }
    private PhoneTap phoneTap;
    private LibrarySyncSession librarySync;
    private LibrarySyncSession librarySync(){
        if(librarySync==null)librarySync=LibrarySyncJob.session(this);
        return librarySync;
    }
    @Override protected void onPause() {
        RemoteListener.visible(false);
        if (phoneTap != null) phoneTap.stop();
        if (librarySync != null) librarySync.stopManual();
        super.onPause();
    }
    private void call(MethodCall call,MethodChannel.Result result) {
        switch(call.method) {
            case "librarySyncStatus": result.success(LibrarySyncJob.status(this));break;
            case "librarySyncAllowReimport": submit(result,()->{
                new LibrarySyncStore(getFilesDir(),prefs()).allowReimport((String)call.arguments);return true;
            });break;
            case "librarySyncHistory": submit(result,()->new LibrarySyncStore(getFilesDir(),prefs()).history());break;
            case "librarySyncDismiss": librarySync().stopManual();result.success(true);break;
            case "librarySyncStop": librarySync().stop();result.success(true);break;
            case "librarySyncStart":{
                try{
                    if(sending())throw new java.io.IOException();
                    SharedPreferences pair=getSharedPreferences("phoneTap",0);
                    String address=pair.getString("address",""), key=pair.getString("key","");
                    if(!address.matches("[0-9]{1,3}(\\.[0-9]{1,3}){3}"))throw new java.io.IOException();
                    librarySync().start(false,java.net.InetAddress.getByName(address),key);
                    result.success(true);
                }catch(Exception e){result.error("sync","Check pairing and private Wi-Fi",null);}
                break;
            }
            case "tapScan": {
                if (pairingScan != null || sending()) {
                    result.error("busy", "Scanner unavailable", null);
                    break;
                }
                pairingScan = result;
                try {
                    new com.google.zxing.integration.android.IntentIntegrator(this)
                        .setDesiredBarcodeFormats(java.util.Collections.singletonList("QR_CODE"))
                        .setRequestCode(736)
                        .setPrompt("Scan the pairing QR code on your PC")
                        .setBeepEnabled(false)
                        .setBarcodeImageEnabled(false)
                        .initiateScan();
                } catch (RuntimeException unavailable) {
                    pairingScan = null;
                    result.error("scan", "Camera unavailable", null);
                }
                break;
            }
            case "tapOpened":
                getSharedPreferences("phoneTap",0).edit().putString("openedRequest",(String)call.arguments).apply();
                result.success(true);break;
            case "tapListening": result.success(RemoteListener.enabled(this)); break;
            case "tapListen":
                if (!Boolean.TRUE.equals(call.arguments)) {
                    RemoteListener.disable(this);
                    result.success(false);
                } else if (android.os.Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission("android.permission.POST_NOTIFICATIONS") != 0) {
                    notificationReply = result;
                    requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, 7164);
                } else result.success(RemoteListener.enable(this));
                break;
            case "tapPending": {
                SharedPreferences pair = getSharedPreferences("phoneTap", 0);
                String key = pair.getString("key", "");
                String address = pair.getString("address", "");
                if (key.isEmpty() || sending()) { result.success(null); break; }
                try{remoteChecks.execute(() -> {
                    String request = RemoteListener.connected(this)?org.openreflection.Remote.pendingTap(
                        "openreflection:tap:1:" + address + ":" + key):null;
                    runOnUiThread(() -> result.success(!sending() && key.equals(pair.getString("key", ""))
                        && address.equals(pair.getString("address", ""))
                        && !pair.getString("openedRequest", "").equals(request) ? request : null));
                });}catch(RejectedExecutionException busy){result.success(null);}
                break;
            }
            case "tapPaired": case "tapForget": case "tapStart": case "tapStatus": case "tapStop":{
                if (phoneTap == null) phoneTap = new PhoneTap(this);
                try {
                    switch (call.method) {
                        case "tapPaired": result.success(phoneTap.paired()); break;
                        case "tapStatus": result.success(phoneTap.snapshot()); break;
                        case "tapForget": automaticSync(false);librarySync().stop();phoneTap.forget(); result.success(true); break;
                        case "tapStop": phoneTap.stop(); result.success(true); break;
                        default:
                            if (sending()) throw new IllegalStateException();
                            if(!"".equals(call.argument("code"))&&automaticSyncEnabled())automaticSync(false);
                            phoneTap.arm(call.argument("ip"), call.argument("code"));
                            result.success(transport.tapArmed());
                    }
                } catch (RuntimeException failed) {
                    phoneTap.stop();
                    result.error("tap", "Check NFC and pairing details", null);
                }
                break;
            }
            case "claimLaunchAnimation":{
                boolean cold=STARTUP.claim(restoredActivity);
                result.success(cold&&!sharedLaunch&&prefs().getBoolean("startupAnimation",true));break;
            }
            case "sharedImportCount":reportLaunch(result);break;
            case "importSharedPhoto":{
                if(shareConsumed||sharedPhotos.size()!=1){result.error("share","No shared photo",null);break;}
                final Uri uri=sharedPhotos.get(0);
                submit(result,()->readPhoto(uri));break;
            }
            case "importSharedCollage":{
                if(shareConsumed||sharedPhotos.size()<2||sharedPhotos.size()>ShareImport.MAX_PHOTOS){
                    result.error("share","Invalid shared photos",null);break;
                }
                final ArrayList<Uri> selected=new ArrayList<>(sharedPhotos);
                submit(result,()->collagePhotos(selected));break;
            }
            case "finishSharedImport":shareConsumed=true;sharedPhotos.clear();result.success(null);break;
            case "sampleHue": submit(result,()->{
                Main.State v=lastLook;
                if(v==null||ready!=revision)return -1;
                int x=val(call,"x"),y=val(call,"y");
                if(x<v.mat||y<v.mat||x>=1200-v.mat||y>=1600-v.mat)return -1;
                int c=resized()[y*1200+x];
                c=Colour.tune(Render.adjust(Pixel.filter(Studio.correct(c,v.wr,v.wg,v.wb,v.lightCurve),v.filter),
                    v.sat,v.contrast,v.bright),v.bands);
                return HueMixer.band(c);
            });break;
            case "smartImage": submit(result,()->{
                Main.State v=lastLook;
                if(v==null||source==null||ready!=revision)throw new IllegalStateException("Wait for the photo preview.");
                float w=v.width(source)*v.scale/2,h=v.height(source)*v.scale/2;
                boolean advanced=prefs().getBoolean("advanced",false);
                if(analysis!=null&&advanced==analysisAdvanced&&approvedGeometry.equals(analysisGeometry))return analysis;
                analysis=SmartImage.suggest(resized(),Math.max(v.mat,Math.round(v.x-w)),Math.max(v.mat,Math.round(v.y-h)),
                    Math.min(1200-v.mat,Math.round(v.x+w)),Math.min(1600-v.mat,Math.round(v.y+h)),advanced);
                analysisGeometry=approvedGeometry;analysisAdvanced=advanced;
                return analysis;
            });break;
            case "androidPresentation": {
                android.content.SharedPreferences ui=getSharedPreferences("android_presentation",MODE_PRIVATE);
                if(call.arguments==null){result.success(ui.getString("last",null));break;}
                String state=(String)call.arguments;
                if(state.length()<=1024)ui.edit().putString("last",state).apply();
                result.success(null);
                break;
            }
            case "optionShelf":
                prefs().edit().putString("optionShelf",(String)call.arguments).apply();
                result.success(null);break;
            case "catalog": submit(result,this::catalog); break;
            case "pick":
                if(picker!=null){result.error("busy","Picker already open",null);return;}
                picker=result;
                try {
                    documentRequest=DocumentPickerReply.PHOTO;
                    if(launchPhotoPicker(false,DocumentPickerReply.PHOTO))break;
                    startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE).setType("image/*"),DocumentPickerReply.PHOTO);
                } catch(Exception e){documentRequest=0;picker=null;result.error("picker",e.toString(),null);}
                break;
            case "source":{
                Bitmap input=source;
                if(input==null){result.success(null);break;}
                result.success(Arrays.asList(hasSourceTexture?surfaces[0].id():-1L,input.getWidth(),input.getHeight(),sourceEpoch));break;
            }
            case "releaseSource":{
                int epoch=((Number)call.arguments).intValue();
                worker.execute(()->{
                    boolean released=releaseEditorSource(epoch);
                    runOnUiThread(()->{
                        if(released&&source==null&&!isDestroyed())resetEditorSurfaces();
                        result.success(released);
                    });
                });break;
            }
            case "snapshot":
                submit(result,()->{
                    byte[] bytes=target(false);
                    if(!paperProof)return png(bytes,false);
                    int[] simulated=Studio.preview(bytes,paper());
                    LocalEdits.simulate(simulated,1200,proofLight,proofDistance,ringlet());
                    Bitmap b=Bitmap.createBitmap(simulated,1200,1600,Bitmap.Config.ARGB_8888);
                    ByteArrayOutputStream buf=new ByteArrayOutputStream();
                    b.compress(Bitmap.CompressFormat.PNG,100,buf);b.recycle();return buf.toByteArray();
                });break;
            case "invalidate":revision++;displayEpoch++;optionWorker.cancelAll();drafts.cancelAll();result.success(null);break;
            case "projectPreviewThumbnail":{
                long token=((Number)call.arguments).longValue();
                submit(result,()->encodeThumbnail(token));break;
            }
            case "refreshProof":{
                // Display-only edits reuse the approved six-ink raster. They must
                // never rerun Skipper, change the transfer bytes, or touch LUTs.
                int ticket=revision,epoch=++displayEpoch;
                int simulate=val(call,"paper"),lamp=val(call,"light"),distance=val(call,"distanceSim");
                worker.execute(()->{
                    try{
                        FrameTools.superseded.set(()->ticket!=revision||epoch!=displayEpoch);
                        Object frame=refreshProof(ticket,epoch,simulate==1,lamp,distance,
                            Boolean.TRUE.equals(call.argument("deferThumbnail")));
                        runOnUiThread(()->result.success(ticket==revision&&epoch==displayEpoch?frame:null));
                    }catch(CancellationException cancelled){
                        runOnUiThread(()->result.success(null));
                    }catch(Exception|OutOfMemoryError error){
                        runOnUiThread(()->result.error("preview",error.toString(),null));
                    }finally{FrameTools.superseded.remove();}
                });
                break;
            }
            case "cancelIdeas":optionWorker.cancelPrefix("ideas");result.success(null);break;
            case "closeOptions":{
                boolean cancelAuto=Boolean.TRUE.equals(call.arguments);
                optionEpoch++;
                if(cancelAuto)autoOptionEpoch++;
                optionWorker.closeOptions(cancelAuto);
                optionWorker.maintain(()->{
                    releaseOptionBuffers(false);
                    // Full-size proof rasters are cheap to reconstruct compared
                    // with retaining the entire native Auto/lab working set.
                    labCache.memo.clear();
                });
                result.success(null);break;
            }
            case "closeProofTextures":{
                String prefix="proof/"+(String)call.arguments+"/";
                optionWorker.cancelPrefix(prefix);
                for(Iterator<Map.Entry<String,PreviewSurface>> it=proofSurfaces.entrySet().iterator();it.hasNext();){
                    Map.Entry<String,PreviewSurface> entry=it.next();
                    if(entry.getKey().startsWith(prefix)){entry.getValue().close();it.remove();}
                }
                result.success(null);break;
            }
            case "scorePreviewBatch":{
                int ticket=revision,epoch=autoOptionEpoch;
                Bitmap input=source;
                int requested=val(call,"previewWidth");
                int width=requested==1200?1200:requested==600?600:requested==150?150:300;
                List<Map<String,Object>> entries=call.argument("candidates");
                if(entries==null||entries.isEmpty()||entries.size()>16||
                    width==1200&&entries.size()>2){
                    result.error("preview","Invalid scoring batch",null);break;
                }
                optionWorker.submit(PreviewScheduler.SCORE,"auto/batch",cancelled->{
                    java.util.function.BooleanSupplier stale=()->cancelled.getAsBoolean()||
                        epoch!=autoOptionEpoch||ticket!=revision||input!=source;
                    FrameTools.superseded.set(stale);
                    try{
                        List<Object> scores=new ArrayList<>(entries.size());
                        for(Map<String,Object> entry:entries){
                            FrameTools.checkpoint(0);
                            if(input==null)throw new CancellationException();
                            Map<String,Object> args=new HashMap<>(entry);
                            args.put("previewWidth",width);
                            args.put("autoMetrics",true);
                            if(width==1200)args.put("autoNative",true);
                            try{scores.add(computePreview(new MethodCall("scorePreview",args),ticket,width,input,true,null));}
                            catch(CancellationException stop){throw stop;}
                            catch(Exception|OutOfMemoryError failed){scores.add(null);}
                        }
                        runOnUiThread(()->result.success(stale.getAsBoolean()?null:scores));
                    }catch(Exception|OutOfMemoryError failed){
                        runOnUiThread(()->result.success(null));
                    }finally{FrameTools.superseded.remove();}
                },()->runOnUiThread(()->result.success(null)));break;
            }
            case "shadowProof":
            case "inkProof":
            case "scorePreview":
            case "optionPreview":{
                boolean autoScore=call.method.equals("scorePreview")&&Boolean.TRUE.equals(call.argument("autoMetrics"));
                int ticket=revision,epoch=autoScore?autoOptionEpoch:optionEpoch;
                Bitmap input=source;
                int requested=call.hasArgument("previewWidth")?val(call,"previewWidth"):300;
                int width=call.method.equals("inkProof")?1200:call.method.equals("shadowProof")?600:call.method.equals("scorePreview")?
                    (requested==1200&&Boolean.TRUE.equals(call.argument("autoNative"))?1200:requested==600?600:requested==150?150:300):requested==600?600:120;
                String session=call.argument("proofSession"),slot=call.argument("proofSlot");
                String channel=call.argument("previewChannel");
                PreviewSurface surface=null;
                if(session!=null&&slot!=null&&Arrays.asList("a","b","audition").contains(slot)){
                    channel="proof/"+session+"/"+slot;
                    if(textureRegistry!=null)try{
                        surface=proofSurfaces.computeIfAbsent(channel,k->new PreviewSurface(textureRegistry));
                    }catch(RuntimeException unavailable){/* PNG fallback */}
                }
                final PreviewSurface target=surface;
                int priority=call.method.equals("scorePreview")?
                    (autoScore?PreviewScheduler.SCORE:PreviewScheduler.TILE):
                    channel!=null&&!channel.startsWith("proof/")?PreviewScheduler.ADJUST:
                    "tile".equals(call.argument("previewPriority"))?PreviewScheduler.TILE:
                    call.method.equals("inkProof")||width==600?PreviewScheduler.PROOF:
                    call.hasArgument("projectId")?PreviewScheduler.PROJECT:PreviewScheduler.TILE;
                optionWorker.submit(priority,channel,cancelled->{
                    java.util.function.BooleanSupplier stale=()->cancelled.getAsBoolean()||
                        epoch!=(autoScore?autoOptionEpoch:optionEpoch)||ticket!=revision||input!=source;
                    FrameTools.superseded.set(stale);
                    try{
                        Object data=stale.getAsBoolean()||input==null?null:computePreview(call,ticket,width,input,true,target);
                        runOnUiThread(()->result.success(stale.getAsBoolean()?null:data));
                    }catch(Exception|OutOfMemoryError error){
                        runOnUiThread(()->result.success(null));
                    }finally{FrameTools.superseded.remove();}
                },()->runOnUiThread(()->result.success(null)));break;
            }
            case "draft":{
                int ticket=revision;
                int requested=val(call,"previewWidth");
                int width=requested==120?120:requested==300?300:600;
                Bitmap input=source;
                drafts.submit(PreviewScheduler.ADJUST,"editor",cancelled->{
                    try{
                        Object out=cancelled.getAsBoolean()||input==null?null:
                            render(call,ticket,width,input,()->cancelled.getAsBoolean()||input!=source);
                        runOnUiThread(()->result.success(cancelled.getAsBoolean()||ticket!=revision?null:out));
                    }catch(Exception|OutOfMemoryError e){runOnUiThread(()->result.success(null));}
                },()->runOnUiThread(()->result.success(null)));break;
            }
            case "render":{
                int ticket=revision;Bitmap input=source;
                if(input==null){result.success(null);break;}
                submit(result,()->render(call,ticket,1200,input));break;
            }
            case "studio":
                startActivity(new Intent(this,Main.class));result.success(null);break;
            case "homeOriginal":
                savedThumbnails.offer(studioTask(result,()->{
                    String path=new Projects(getFilesDir()).file((String)call.arguments,".png").getAbsolutePath();
                    BitmapFactory.Options options=new BitmapFactory.Options();
                    options.inJustDecodeBounds=true;
                    BitmapFactory.decodeFile(path,options);
                    options.inJustDecodeBounds=false;
                    options.inSampleSize=1;
                    int edge=Math.max(options.outWidth,options.outHeight);
                    while(edge/options.inSampleSize>=1280)options.inSampleSize*=2;
                    Bitmap photo=BitmapFactory.decodeFile(path,options);
                    if(photo==null)return null;
                    Bitmap small=photo;
                    try{
                        int w=photo.getWidth(),h=photo.getHeight();
                        double scale=Math.min(1,640.0/Math.max(w,h));
                        if(scale<1)small=Bitmap.createScaledBitmap(photo,Math.max(1,(int)(w*scale)),
                            Math.max(1,(int)(h*scale)),true);
                        java.io.ByteArrayOutputStream bytes=new java.io.ByteArrayOutputStream();
                        return small.compress(Bitmap.CompressFormat.PNG,100,bytes)?bytes.toByteArray():null;
                    }finally{
                        if(small!=photo)small.recycle();
                        photo.recycle();
                    }
                }),()->runOnUiThread(()->result.error("studio","Thumbnail queue closed",null)));break;
            case "thumb":savedThumbnails.offer(studioTask(result,()->action(call)),
                ()->runOnUiThread(()->result.error("studio","Thumbnail queue closed",null)));break;
            case "sharePhoto":sharePhoto(call,result);break;
            case "send":
                if(otherDevice()){result.error("hardware","Share this image with another app",null);return;}
                if(sending()){result.error("busy","Already sending",null);return;}
                try{
                    boolean extra=(boolean)call.arguments;
                    sendGeneration++;ratingTarget=null;
                    transmitting=target(extra);
                    sendInfo=extra?extraInfo:editInfo;
                    startedSend=android.os.SystemClock.elapsedRealtime();
                }
                catch(Exception err){result.error("preview",err.toString(),null);return;}
                if(isDestroyed()||!hasWindowFocus()){
                    result.error("paused","Return to the app and retry",null);return;
                }
                transmit(transmitting);
                result.success(transferState());break;
            case "armNfc":armTransferTap();result.success(transferState());break;
            case "batchProgress":
                synchronized(this){
                    long retryId=batchRetry.awaiting();
                    result.success(batchTotal==0?null:Map.of("total",batchTotal,"done",exportDone,
                        "failed",retryId!=0,"retryId",retryId,"writing",exportCommitting));
                }
                break;
            case "batchDecision":
                synchronized(this){
                    if(batchTotal==0||exportCommitting){result.success(false);break;}
                    if(Boolean.FALSE.equals(call.arguments)){
                        exportCancelled=true;
                        batchRetry.cancel();
                        result.success(true);
                    }else if(call.arguments instanceof Number){
                        result.success(batchRetry.retry(((Number)call.arguments).longValue()));
                    }else result.success(false);
                }
                break;
            case "libraryExportProgress":result.success(exportActive?(exportCommitting?-2:exportDone):-1);break;
            case "libraryExportCancel":
                synchronized(this){
                    if(exportActive&&!exportCommitting)exportCancelled=true;
                    result.success(exportCancelled);
                }
                break;
            case "progress":result.success(transferState());break;
            case "stop":cancelTransfer();result.success(transferState());break;
            case "workspaceSave":case "workspaceRestore":case "libraryExport":case "batchZip":case "exportCalibrationLut":case "importPlus":case "importLook":case "exportLook":case "book":case "camera":case "sample":case "export":case "photos":launch(call,result);break;
            case "settings":submit(result,()->{
                Map<String,Object> opts=(Map<String,Object>)action(call);
                for(String option:Arrays.asList("androidLeft","androidRight","androidQuiet","androidDynamic","androidPicker"))opts.put(option,prefs().getBoolean(option,false));
                opts.put(NfcTapFeedback.KEY,NfcTapFeedback.normalize(prefs().getAll().get(NfcTapFeedback.KEY)));
                if(android.os.Build.VERSION.SDK_INT>=31){
                    opts.put("androidAccentLight",getColor(android.R.color.system_accent1_700));
                    opts.put("androidAccentDark",getColor(android.R.color.system_accent1_200));
                }
                return opts;
            });break;
            case "setting":
                String uiKey=call.argument("key");
                if(NfcTapFeedback.KEY.equals(uiKey)){
                    Object value=call.argument("value");
                    if(!NfcTapFeedback.valid(value)){
                        result.error("setting","Invalid NFC vibration strength",null);
                        break;
                    }
                    submit(result,()->prefs().edit().putString(NfcTapFeedback.KEY,(String)value).commit());
                }else if("androidHand".equals(uiKey)){
                    String hand=call.argument("value");
                    if(!Arrays.asList("default","left","right").contains(hand)){
                        result.error("setting","Unknown control placement",null);
                        break;
                    }
                    submit(result,()->prefs().edit().putBoolean("androidLeft","left".equals(hand))
                        .putBoolean("androidRight","right".equals(hand)).commit());
                }else if(Arrays.asList("androidLeft","androidQuiet","androidDynamic","androidPicker").contains(uiKey)){
                    submit(result,()->prefs().edit().putBoolean(uiKey,call.argument("value")).commit());
                }else submit(result,()->action(call));
                break;
            case "setAppearance":
                if("System".equals(call.arguments)){
                    prefs().edit().putString("appearance","System").apply();
                    result.success(true);
                }else submit(result,()->action(call));
                break;
            default:submit(result,()->action(call));
        }
    }
    @Override protected void onActivityResult(int request,int code,Intent intent) {
        super.onActivityResult(request,code,intent);
        if(request==736){
            MethodChannel.Result pending=pairingScan;
            pairingScan=null;
            if(pending!=null)pending.success(code==RESULT_OK && intent!=null
                ? intent.getStringExtra("SCAN_RESULT") : null);
            return;
        }
        if(request<721||request>735||request!=documentRequest)return;
        if(picker==null){recoverDocument(request,code,intent);return;}
        documentRequest=0;
        MethodChannel.Result result=picker;picker=null;
        if(request==734||request==735){
            final List<String> groups=restoreGroups;restoreGroups=null;
            if(code!=RESULT_OK||intent==null||intent.getData()==null){result.success(null);return;}
            final Uri uri=intent.getData();
            submit(result,()->{
                WorkspaceArchive archive=new WorkspaceArchive(getFilesDir(),getNoBackupFilesDir(),getCacheDir(),prefs());
                if(request==734){
                    try(java.io.OutputStream out=getContentResolver().openOutputStream(uri,"wt")){archive.save(out,groups);}
                }else{
                    try(java.io.InputStream in=getContentResolver().openInputStream(uri)){archive.restore(in,groups);}
                    privatePlus=PlusPack.load(getNoBackupFilesDir());resetTables();
                }
                return true;
            });return;
        }
        if(request==733){
            final List<Map<String,Object>> rows=exportRows;exportRows=null;
            if(code!=RESULT_OK||intent==null||intent.getData()==null||rows==null){result.success(null);return;}
            if(exportActive){result.error("busy","Export in progress",null);return;}
            exportDone=0;exportCancelled=false;exportCommitting=false;exportActive=true;
            try{
                exports.execute(studioTask(result,()->{
                    try{return libraryExport(rows,intent.getData());}
                    finally{exportActive=false;}
                }));
            }catch(RejectedExecutionException closed){exportActive=false;result.error("busy","Export unavailable",null);}
            return;
        }
        if(request==731||request==732){
            final MethodCall recipe=batchRecipe;
            final List<Uri> inputs=batchInputs;
            batchInputs=null;batchRecipe=null;
            if(code!=RESULT_OK||intent==null||recipe==null){result.success(null);return;}
            if(request==731){
                List<Uri> picked=new ArrayList<>();
                ClipData clip=intent.getClipData();
                if(clip!=null){
                    if(clip.getItemCount()>12){result.error("batch","Choose up to 12 photos",null);return;}
                    for(int n=0;n<clip.getItemCount();n++)picked.add(clip.getItemAt(n).getUri());
                }else if(intent.getData()!=null)picked.add(intent.getData());
                if(picked.isEmpty()){result.success(null);return;}
                picker=result;documentRequest=732;batchInputs=picked;batchRecipe=recipe;
                try{startActivityForResult(new Intent(Intent.ACTION_CREATE_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE).setType("application/zip")
                    .putExtra(Intent.EXTRA_TITLE,"OpenReflection.zip"),732);}
                catch(Exception e){documentRequest=0;picker=null;batchInputs=null;batchRecipe=null;result.error("batch",e.toString(),null);}
                return;
            }
            Uri destination=intent.getData();
            if(destination==null||inputs==null){result.success(null);return;}
            if(exportActive){result.error("busy","Export in progress",null);return;}
            final int ticket=revision;
            exportDone=0;exportCancelled=false;exportCommitting=false;exportActive=true;
            try{
                exports.execute(studioTask(result,()->{
                    synchronized(this){batchTotal=inputs.size();}
                    try{return exportBatch(recipe,inputs,destination,ticket);}
                    finally{synchronized(this){batchTotal=0;exportActive=false;}}
                }));
            }catch(RejectedExecutionException closed){exportActive=false;result.error("busy","Export unavailable",null);}
            return;
        }
        final String exportProfile=outgoingCalibration;
        outgoingCalibration=null;
        if(code!=RESULT_OK){result.success(DocumentPickerReply.cancelled(request));return;}
        Uri uri=request==723?Capture.uri(this):intent==null?null:intent.getData();
        submit(result,()->{
            if(request==730){
                if(uri==null)return null;
                // Compile/validate before opening the document; never change My Frame,
                // its saved profile, the Imported slot, or the editor's active LUT.
                byte[] bytes=CameraLut.encode(calibrationProfile(exportProfile));
                try(java.io.OutputStream out=getContentResolver().openOutputStream(uri,"wt")){
                    if(out==null)throw new java.io.IOException("Cannot write LUT file");
                    out.write(bytes);
                }
                return true;
            }
            if(request==729){
                if(uri==null)return null;
                // Providers use inconsistent MIME types for binary tables.
                String column=android.provider.OpenableColumns.DISPLAY_NAME;
                try(android.database.Cursor cursor=getContentResolver().query(
                        uri,new String[]{column},null,null,null)){
                    if(cursor!=null&&cursor.moveToFirst()){
                        int index=cursor.getColumnIndex(column);
                        String name=index<0?null:cursor.getString(index);
                        if(name!=null&&!name.toLowerCase(java.util.Locale.ROOT).endsWith(".bin"))
                            throw new java.io.IOException("Select an EI41 .bin LUT file");
                    }
                }
                try(java.io.InputStream input=getContentResolver().openInputStream(uri)){
                    return changePlus(input,false);
                }
            }
            if(request==727||request==728){
                if(uri==null)return null;
                if(request==728){
                    try(java.io.OutputStream out=getContentResolver().openOutputStream(uri,"wt")){
                        out.write(outgoingLook.getBytes("UTF-8"));return true;
                    }
                }
                try(java.io.InputStream in=getContentResolver().openInputStream(uri)){
                    ByteArrayOutputStream data=new ByteArrayOutputStream();
                    byte[] buf=new byte[2048];int n;
                    while((n=in.read(buf))!=-1){
                        if(data.size()+n>32768)throw new IllegalArgumentException("Look is too large");
                        data.write(buf,0,n);
                    }
                    return data.toString("UTF-8");
                }
            }
            if(request==726){
                ArrayList<Uri> picked=new ArrayList<>();
                if(intent!=null&&intent.getClipData()!=null){
                    ClipData data=intent.getClipData();
                    if(data.getItemCount()>12)throw new IllegalArgumentException("Choose up to 12 photos");
                    for(int i=0;i<data.getItemCount();i++)picked.add(data.getItemAt(i).getUri());
                }else if(uri!=null)picked.add(uri);
                return collagePhotos(picked);
            }
            if(uri==null)return null;
            if(request==722)return openBook(uri);
            if(request==723||request==724){
                try{return chartPhoto(uri);}finally{if(request==723)Capture.file(this).delete();}
            }
            if(request==725){
                try(java.io.OutputStream out=getContentResolver().openOutputStream(uri,"wt")){
                    out.write(png(target(extraExport),false));return true;
                }
            }
            return readPhoto(uri);
        });
    }
    // The document picker and Android shares use the same bounded, oriented
    // sRGB decoder and the same renderer/source lifecycle.
    private boolean readPhoto(Uri uri)throws java.io.IOException{
        replaceSource(decodeInput(uri));return true;
    }
    private Bitmap decodeInput(Uri uri)throws java.io.IOException{
        return ImageDecoder.decodeBitmap(ImageDecoder.createSource(getContentResolver(),uri),
            (decoder,info,src)->{
                decoder.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);
                int w=info.getSize().getWidth(),h=info.getSize().getHeight();
                double ratio=Math.min(1,3200.0/Math.max(w,h));
                decoder.setTargetSize(Math.max(1,(int)(w*ratio)),Math.max(1,(int)(h*ratio)));
                decoder.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB));
            });
    }
    private int batchTotal;
    private final BatchRetryGate batchRetry=new BatchRetryGate();
    private boolean retryBatchPhoto()throws Exception{
        final CompletableFuture<Boolean> decision;
        synchronized(this){
            if(exportCancelled||isDestroyed())return false;
            decision=batchRetry.begin();
        }
        try{return decision.get(5,TimeUnit.MINUTES);}
        finally{batchRetry.finish(decision);}
    }
    private int exportBatch(MethodCall recipe,List<Uri> inputs,Uri destination,int ticket)throws Exception{
        java.io.File temp=java.io.File.createTempFile("batch",".zip",getCacheDir());
        try{
            try(java.util.zip.ZipOutputStream zip=new java.util.zip.ZipOutputStream(new java.io.FileOutputStream(temp))){
                zip.setLevel(0);
                int index=0;
                for(Uri item:inputs){
                    if(exportCancelled)return 0;
                    if(isDestroyed()||revision!=ticket)throw new java.io.IOException("Batch interrupted");
                    byte[] encoded;
                    while(true){
                        try{
                            Bitmap image=decodeInput(item);
                            try{
                                // Never block the studio worker while waiting for user input.
                                byte[] raw=worker.submit(()->(byte[])computePreview(recipe,ticket,1200,image,true,null)).get();
                                if(exportCancelled)return 0;
                                if(raw==null)throw new java.io.IOException("Batch interrupted");
                                encoded=png(raw,false);
                                if(encoded.length==0)throw new java.io.IOException("Cannot encode photo");
                                break;
                            }finally{image.recycle();}
                        }catch(java.io.IOException|RuntimeException|ExecutionException failed){
                            if(isDestroyed()||revision!=ticket)throw failed;
                            if(!retryBatchPhoto())return 0;
                        }
                    }
                    if(exportCancelled)return 0;
                    zip.putNextEntry(new java.util.zip.ZipEntry(String.format(Locale.ROOT,"Photo-%02d.png",++index)));
                    zip.write(encoded);zip.closeEntry();exportDone=index;
                }
            }
            synchronized(this){
                if(exportCancelled)return 0;
                if(isDestroyed()||revision!=ticket)throw new java.io.IOException("Batch interrupted");
                exportCommitting=true;
            }
            try(java.io.OutputStream out=getContentResolver().openOutputStream(destination,"wt")){
                if(out==null)throw new java.io.IOException("Cannot write ZIP");
                java.nio.file.Files.copy(temp.toPath(),out);
            }
            return inputs.size();
        }finally{temp.delete();}
    }
    private List<Object> collagePhotos(List<Uri> picked)throws java.io.IOException{
        List<Object> previews=new ArrayList<>();
        Map<Integer,Uri> prepared=new HashMap<>();
        for(Uri photo:picked){
            int id=++nextPhoto;
            previews.add(CollageInput.preview(getContentResolver(),photo,id));
            prepared.put(id,photo);
        }
        photos.putAll(prepared);
        return previews;
    }
    private int val(MethodCall m,String key){return ((Number)m.argument(key)).intValue();}
    private Object refreshProof(int ticket,int epoch,boolean simulate,int lamp,int distance,boolean deferThumbnail){
        long start=System.nanoTime();
        if(ticket!=revision||epoch!=displayEpoch||ready!=revision||approved==null)return null;
        byte[] raw=approved;
        int[] palette=simulate?paper():Photo.palette;
        int[] display=Studio.unpack(raw,simulate?LocalEdits.lightPalette(palette,lamp):palette,
            finalCache.work(Photo.W*Photo.H));
        if(simulate&&distance!=0)LocalEdits.simulate(display,Photo.W,0,distance,ringlet(),finalCache::blurWork);
        if(ticket!=revision||epoch!=displayEpoch)return null;
        Bitmap frame=finalBitmap.acquire(display,Photo.W,Photo.H,!constrained);
        Map<String,Object> output=new HashMap<>();
        try{
            FrameTools.checkpoint(0);
            PreviewSurface surface=surfaces[3];
            if(surface!=null){
                try{surface.draw(frame,Photo.W,Photo.H);output.put("texture",surface.id());}
                catch(RuntimeException unavailable){/* PNG fallback below. */}
            }
            if(!output.containsKey("texture")){
                ByteArrayOutputStream bytes=new ByteArrayOutputStream();
                if(!frame.compress(Bitmap.CompressFormat.PNG,100,bytes))return null;
                output.put("bytes",bytes.toByteArray());
            }
            FrameTools.checkpoint(0);
            captureThumbnail(frame,output,deferThumbnail);
        }finally{finalBitmap.release(frame);}
        if(ticket!=revision||epoch!=displayEpoch)return null;
        paperProof=simulate;proofLight=lamp;proofDistance=distance;
        output.put("width",Photo.W);
        output.put("resize","cached");
        output.put("prepared",true);
        output.put("cached",true);
        output.put("processing",0);
        output.put("display",(System.nanoTime()-start)/1000000);
        return output;
    }
    private Object render(MethodCall m,int ticket,int width,Bitmap input) {
        return render(m,ticket,width,input,()->false);
    }
    private Object render(MethodCall m,int ticket,int width,Bitmap input,java.util.function.BooleanSupplier cancelled) {
        FrameTools.superseded.set(()->ticket!=revision||cancelled.getAsBoolean()||input!=source);
        try{return computePreview(m,ticket,width,input,false,null);}
        catch(CancellationException interrupted){return null;}
        finally{
            FrameTools.superseded.remove();
            // Native final rendering is infrequent; don't leave a second
            // 7.68 MB working raster behind once the texture is published.
            if(width==1200)finalCache.releaseScratch();
        }
    }
    // The option scheduler serializes all Auto requests. Never retain bitmaps.
    private final Map<List<?>,Object> scores=Collections.synchronizedMap(
        new LinkedHashMap<List<?>,Object>(128,.75f,true){
            @Override protected boolean removeEldestEntry(Map.Entry<List<?>,Object> e){return size()>160;}
        });
    private Object rememberScore(List<?> key,Object result){
        if(key!=null&&!constrained)scores.put(key,result);
        return result;
    }
    private Object computePreview(MethodCall m,int ticket,int width,Bitmap input,boolean option,PreviewSurface proofSurface){
        long start=System.nanoTime();
        if(ticket!=revision)return null;
        FrameTools.checkpoint(0);
        // Photos preserves the normal photographic preparation and uses the
        // dedicated six-pigment coverage only for the selected compatible finish.
        final int requestedProfile=val(m,"Profile"),requestedFinish=val(m,"Dither");
        final int binary=MonochromePreset.finish(requestedProfile,requestedFinish);
        final int oneBitInk=m.hasArgument("1-bit ink")?val(m,"1-bit ink"):0;
        final int oneBitThreshold=m.hasArgument("1-bit threshold")?val(m,"1-bit threshold"):0;
        final boolean oneBitInvert=m.hasArgument("Invert 1-bit")&&val(m,"Invert 1-bit")==1;
        final boolean tintedPocket=oneBitInk!=0&&MonochromePreset.pocket(requestedProfile,requestedFinish);
        Main.State v=binary!=MonochromePreset.NONE||tintedPocket||requestedProfile==PhotosPreset.ID?new Main.State(){
            @Override byte[] renderColor(int[] pixels,Panel[] panels,int[] paper){
                if(binary!=MonochromePreset.NONE&&!pc){
                    if(adaptiveSharp>0&&!sharpeningOff)Quality.adaptive(pixels,Silk.detail(adaptiveSharp),sharpeningCutoff());
                    return BinaryInk.raster(pixels,binary==MonochromePreset.GRAY?0:oneBitInk,strength,
                        binary==MonochromePreset.COLOUR?oneBitThreshold:0,
                        binary==MonochromePreset.COLOUR&&oneBitInvert);
                }
                byte[] coverage=requestedProfile==PhotosPreset.ID?PhotosPreset.renderIfApplicable(this,pixels,panels):null;
                byte[] raw=coverage!=null?coverage:super.renderColor(pixels,panels,paper);
                return tintedPocket&&pocket()?BinaryInk.tintPocket(pixels,raw,oneBitInk):raw;
            }
        }:new Main.State();
        // The review page passes a snapshot, never installing a provisional scan.
        int[] chart=option&&width==600&&m.method.equals("optionPreview")?m.argument("chartSamples"):null;
        PanelBank snapshot=bank(chart==null?SpectraLooks.slot(val(m,"Color")):0,false);
        Panel[] bank=snapshot.panels;
        if(chart!=null&&val(m,"Color")==39){
            bank=bank.clone();
            bank[SpectraLooks.slot(39)]=Prism.base().cameraTable(chart);
        }
        Look.frameDefault(v,bank[0]!=null);
        if(m.hasArgument("@count"))v.local=new LocalEdits((Map<?,?>)m.arguments);
        v.oled=m.hasArgument("OLED lift")?val(m,"OLED lift"):0;
        if(m.hasArgument("Shadow cutoff"))v.shadowCutoff=val(m,"Shadow cutoff");
        v.smartStrength=m.hasArgument("Smart strength")&&val(m,"Smart strength")==1;
        v.selectEditorProfile(MonochromePreset.rendererProfile(PhotosPreset.rendererProfile(AnimePreset.rendererProfile(requestedProfile))),MonochromePreset.rendererDither(requestedProfile,requestedFinish));
        for(int k=0;k<27;k++){
            Number amount=m.argument("mix"+k);
            if(amount!=null&&amount.intValue()!=0){
                if(v.mixer==null)v.mixer=new int[27];
                v.mixer[k]=amount.intValue();
            }
        }
        int colourId=val(m,"Color");
        v.selectTable(SpectraLooks.slot(colourId));
        String brightnessKey="Table brightness "+colourId;
        v.tableBrightness=m.hasArgument(brightnessKey)?val(m,brightnessKey):(colourId==39?-5:0);
        if(v.calibration>=Main.labels.length&&v.selectedTable(bank)==null)v.selectTable(0);
        v.filter=val(m,"Filter");v.texture=val(m,"Texture");
        v.sat=val(m,"Saturation");v.bright=val(m,"Brightness");
        v.contrast=val(m,"Contrast");v.sharp=val(m,"Sharpness");
        v.clarity=val(m,"Clarity");v.strength=val(m,"Strength");
        v.mat=val(m,"Border")*2;v.textureAmount=val(m,"Texture mix");
        if(m.hasArgument("Adaptive sharpening"))v.adaptiveSharp=Math.max(0,Math.min(100,val(m,"Adaptive sharpening")));
        if(m.hasArgument("Ideal softening"))v.idealSoftening=Math.max(0,Math.min(100,val(m,"Ideal softening")));
        if(m.hasArgument("Softness"))v.softness=Math.max(0,Math.min(100,val(m,"Softness")));
        if(m.hasArgument("Smoothing"))v.smoothing=Math.max(0,Math.min(100,val(m,"Smoothing")));
        v.patternSize=val(m,"Pattern size");v.lanczos=val(m,"Lanczos3")==1;
        if(val(m,"Edges")>=0)v.setEdges(val(m,"Edges"));
        for(int i=0;i<8;i++)v.bands[i]=val(m,Colour.bands[i]);
        v.ev=val(m,"Exposure");v.curve=val(m,"S-curve");v.range=val(m,"Lab range");v.protect=val(m,"Text protection")==1;
        v.pc=val(m,"PC-98")==1;v.block=val(m,"Pixel size");
        v.finishControls(m.hasArgument("Edge damping")?val(m,"Edge damping"):-1,
            !m.hasArgument("Sharpening")||val(m,"Sharpening")==1);
        v.rot=val(m,"rotation");v.flip=val(m,"flip")==1;
        v.align(input,val(m,"fill")==1);
        v.scale*=((Number)m.argument("zoom")).floatValue();
        v.x+=val(m,"x");v.y+=val(m,"y");
        boolean measured=chart!=null||prefs().getBoolean("measured",false);
        int[] inks=chart!=null?chart:paper();
        boolean full=width==1200;
        boolean nativeAuto=option&&full&&m.method.equals("scorePreview")&&Boolean.TRUE.equals(m.argument("autoNative"));
        boolean batch=m.method.equals("batchZip");
        if(option&&full&&!batch&&!nativeAuto&&!m.method.equals("inkProof"))throw new IllegalArgumentException();
        PreviewCache cache=batch?new PreviewCache(0,1,false):chart!=null?new PreviewCache():option?(full?labCache:width==120?tileCache:width==150?screenCache:optionCache):
            full?finalCache:width==600?quickCache:width==300?mediumCache:smallCache;
        int height=width*4/3;
        int slot=full?3:width==600?2:1;
        String key=Arrays.asList(sourceEpoch,input.getGenerationId(),width,v.rot,v.flip,v.scale,v.x,v.y,v.mat,v.lanczos).toString();
        boolean reused=key.equals(cache.geometry);
        Map<Object,Object> settings=new HashMap<>((Map<?,?>)m.arguments);
        if(binary!=MonochromePreset.COLOUR&&!tintedPocket)settings.remove("1-bit ink");
        if(binary!=MonochromePreset.COLOUR||v.pc){
            settings.remove("1-bit threshold");settings.remove("Invert 1-bit");
        }
        // Display-only choices never alter the six-pigment raster.
        settings.remove("autoScene");settings.remove("autoMetrics");settings.remove("autoDetails");settings.remove("autoNative");settings.remove("paper");settings.remove("light");settings.remove("distanceSim");
        settings.remove("gamutWarning");settings.remove("labIndex");settings.remove("projectId");
        settings.remove("deferThumbnail");settings.remove("proofSession");settings.remove("proofSlot");settings.remove("previewChannel");settings.remove("previewPriority");settings.remove("shadowEndpoints");settings.remove("shadowOverlay");

        settings.put("prismRevision",20);
        Panel manualTable=v.selectedTable(bank);
        if(!v.auto&&!v.pc&&v.mode!=SkipperHybrid.BALANCED&&manualTable!=null&&manualTable.spectraCoordinates())
            settings.put("spectralManualRevision",1);
        if(v.mode==NeonGamut.BALANCE||v.calibration==SpectraLooks.slot(Skipper.ID)&&v.mode==SkipperHybrid.BALANCED)
            settings.put("skipperNeonRevision",1);
        if(SkipperHybrid.valid(v.mode)&&v.mode!=SkipperHybrid.STRONGER&&v.mode!=SkipperHybrid.NIGHT_PORTRAIT)
            settings.put("skipperPortraitRevision",1);
        if(v.calibration==SpectraLooks.slot(Skipper.ID)&&SkipperHybrid.valid(v.mode)&&
            v.mode!=SkipperHybrid.STRONGER&&v.mode!=SkipperHybrid.NIGHT_PORTRAIT)
            settings.put("skipperMutedDaylightRevision",1);
        if(v.calibration==SpectraLooks.slot(Skipper.ID)&&v.mode==SkipperHybrid.BALANCED)
            settings.put("skipperDiffusedLightRevision",2);
        settings.put("privatePlus",privatePlus!=null);
        if(v.calibration==SpectraLooks.slot(35)&&bank[SpectraLooks.slot(35)]!=null)
            settings.put("importedLutIdentity",bank[SpectraLooks.slot(35)].contentIdentity());
        if(v.calibration==SpectraLooks.slot(Skipper.ID)&&bank[v.calibration]!=null)
            settings.put("skipperLutIdentity",bank[v.calibration].contentIdentity());
        if((colourId==Skipper.IDEAL||colourId==Skipper.REFINED||colourId==Skipper.SMOOTH)&&v.selectedTable(bank)!=null)
            settings.put("experimentalLutIdentity",v.selectedTable(bank).contentIdentity());
        // Include the runtime base and resolved slot before hashing thumbnails.
        if(DerivedTableBank.isDerivative(v.calibration)){
            settings.put("derivativeBase",snapshot.derivativeBase);
            settings.put("derivativeLutIdentity",snapshot.derivativeIdentity());
        }else settings.put("derivativeBase",DerivedTableBank.baseName(bank)); // preserve standalone cache keys
        settings.put("resolvedColor",v.calibration);
        FileMemo disk=option&&width==120&&m.hasArgument("projectId")?
            new FileMemo(getCacheDir(),m.argument("projectId"),settings,inks):null;
        // Gamut overlays need the prepared image from this request as well as its raster.
        boolean gamutWarning=option&&Boolean.TRUE.equals(m.argument("gamutWarning"));
        boolean shadowProof=option&&m.method.equals("shadowProof")&&!Boolean.FALSE.equals(m.argument("shadowOverlay"));
        Map<Object,Object> memoryKey=new HashMap<>(settings);
        memoryKey.put("sourceGeometry",key);
        List<?> scoreKey=null;
        if(option&&m.method.equals("scorePreview")&&Boolean.TRUE.equals(m.argument("autoMetrics"))&&!constrained){
            scoreKey=Arrays.asList(snapshot.generation,memoryKey,m.argument("autoScene"),m.argument("autoDetails"),
                nativeAuto,m.argument("light"),m.argument("distanceSim"),ringlet(),Arrays.toString(inks));
            Object known=scores.get(scoreKey);
            if(known!=null)return known;
        }
        byte[] raw=cache.memo.find(memoryKey,snapshot.generation);
        if(gamutWarning||shadowProof)raw=null;
        else if(raw==null&&disk!=null)raw=disk.load();
        boolean originalCrop=m.method.equals("optionPreview")&&Boolean.TRUE.equals(m.argument("originalCrop"));
        if(originalCrop)raw=null;
        boolean cached=raw!=null;
        if(!reused&&(!cached||m.method.equals("scorePreview"))){
            // Lanczos reads directly from the source and never paints a canvas.
            Bitmap canvas=full&&v.lanczos?null:Bitmap.createBitmap(width,height,Bitmap.Config.ARGB_8888);
            Canvas c=canvas==null?null:new Canvas(canvas);
            int[] next;
            try{
                if(full)next=Main.resize(v,input,canvas,c);
                else{
                    c.scale(width/1200f,width/1200f);
                    v.paint(c,input);
                    next=new int[width*height];
                    canvas.getPixels(next,0,width,0,0,width,height);
                }
            }finally{if(canvas!=null)canvas.recycle();}
            cache.update(key,next);
        }
        if(originalCrop)return savedProofPng(cache.pixels,width,height);
        if(!full){
            float ratio=width/1200f;
            v.x*=ratio;v.y*=ratio;v.scale*=ratio;
            v.mat=2*Math.round(v.mat*ratio/2);
            v.patternSize=Math.max(4,Math.round(v.patternSize*ratio));
        }
        if(ticket!=revision)return null;
        long scaled=System.nanoTime();
        cache.hit=false;

        RenderDisk persistent=null;
        if(!cached&&!constrained&&chart==null&&!shadowProof&&!gamutWarning&&width>=300
            &&(!option||m.method.equals("optionPreview")||m.method.equals("scorePreview"))){
            Panel table=v.selectedTable(bank);
            String recipe=Arrays.asList(getApplicationInfo().sourceDir,width,input.getWidth(),input.getHeight(),
                v.scale,v.x,v.y,measured,ringlet(),Arrays.toString(inks),new TreeMap<>(settings),
                table==null?"-":table.contentIdentity()).toString();
            persistent=new RenderDisk(getCacheDir(),recipe,cache.pixels.length/2,cache.sourceKey());
            raw=persistent.load();
            cached=raw!=null;
            if(cached)cache.memo.save(memoryKey,raw);
        }
        byte[] shadowMask=null;
        if(!cached){
            if(shadowProof&&(!v.supportsShadowInspection()))throw new IllegalArgumentException("Choose Adaptive with dithering enabled");
            if(shadowProof)ShadowInspection.begin(width*height);
            try{raw=Main.process(v,input,cache.pixels,null,null,ticket,()->revision,measured,inks,bank,cache);}
            finally{if(shadowProof)shadowMask=ShadowInspection.end();}
            if(raw!=null&&ticket==revision){
                cache.memo.save(memoryKey,raw);
                if(disk!=null)disk.write(raw);
                if(persistent!=null)persistent.write(raw);
            }
        }
        if(raw==null||ticket!=revision)return null;
        if(batch)return raw;
        if(full&&option&&m.hasArgument("labIndex"))lab.set(val(m,"labIndex"),raw);
        int lamp=m.hasArgument("light")?val(m,"light"):0;
        int distanceSim=m.hasArgument("distanceSim")?val(m,"distanceSim"):0;
        if(option&&m.method.equals("scorePreview")){
            float halfW=v.width(input)*v.scale/2,halfH=v.height(input)*v.scale/2;
            int left=Math.max(v.mat,Math.round(v.x-halfW)),top=Math.max(v.mat,Math.round(v.y-halfH));
            int right=Math.min(width-v.mat,Math.round(v.x+halfW)),bottom=Math.min(height-v.mat,Math.round(v.y+halfH));
            if(nativeAuto){
                boolean serial=constrained;
                double[] risk=AutoArtifacts.verify(cache.pixels,raw,inks,width,left,top,right,bottom,
                    serial?null:cache.auto.artifacts(cache.pixels,width,left,top,right,bottom),true,!serial);
                List<Double> nativeMetrics=new ArrayList<>(risk.length);
                for(double metric:risk)nativeMetrics.add(metric);
                return rememberScore(scoreKey,nativeMetrics);
            }
            if(Boolean.TRUE.equals(m.argument("autoMetrics"))){
                PanelFidelity.Scene scene=PanelFidelity.Scene.from(m.argument("autoScene"));
                int[] display=cache.work(width*height);
                double[] metrics=constrained?ProofScore.autoMetrics(cache.pixels,raw,inks,width,left,top,right,bottom,
                    lamp,distanceSim,ringlet(),scene,display):
                    ProofScore.autoMetrics(cache.auto.proof(cache.pixels,width,left,top,right,bottom),raw,inks,
                        lamp,distanceSim,ringlet(),scene,display);
                if(Boolean.TRUE.equals(m.argument("autoDetails"))){
                    List<Double> details=new ArrayList<>();
                    for(double metric:metrics)details.add(metric);
                    return rememberScore(scoreKey,details);
                }
                return rememberScore(scoreKey,Arrays.asList(metrics[0],metrics[1],metrics[2]));
            }
            return ProofScore.score(cache.pixels,Studio.unpack(raw,Photo.palette),width,left,top,right,bottom);
        }
        boolean simulate=val(m,"paper")==1;
        long processed=System.nanoTime();
        int[] palette=simulate?LocalEdits.lightPalette(inks,lamp):Photo.palette;
        int[] display=Studio.unpack(raw,palette,cache.work(width*height));
        if(simulate&&distanceSim!=0)LocalEdits.simulate(display,width,0,distanceSim,ringlet(),cache::blurWork);
        if(shadowProof){
            if(shadowMask==null)throw new IllegalStateException("Shadow inspection unavailable");
            ShadowInspection.overlay(display,shadowMask,width,v.mat,Boolean.TRUE.equals(m.argument("shadowEndpoints")));
        }
        if(gamutWarning){
            // Overlay the nominal six-ink hull on the proof only, before calibration.
            for(int i=0;i<display.length;i++){
                if((i&4095)==0)FrameTools.checkpoint(0);
                int x=i%width,y=i/width,c=cache.prepared[i];
                if(x<v.mat||y<v.mat||x>=width-v.mat||y>=height-v.mat)continue;
                if(Math.abs((c>>16&255)-(c>>8&255))+(c&255)>255)
                    display[i]=((x+y)%12<6)?0xffff489a:0xff481641;
            }
        }
        FrameTools.checkpoint(0);
        DisplayBitmap buffers=option?optionBitmap:full?finalBitmap:draftBitmap;
        Bitmap proof=buffers.acquire(display,width,height,!constrained);
        Map<String,Object> output=new HashMap<>();
        try{
            if(ticket!=revision)return null;
            // Picker images never touch the editor textures or the approved raster.
            if(option){
                FrameTools.checkpoint(0);
                if(proofSurface!=null)try{
                    proofSurface.draw(proof,width,height);
                    return Collections.singletonMap("texture",proofSurface.id());
                }catch(RuntimeException unavailable){/* PNG fallback */}
                ByteArrayOutputStream bytes=new ByteArrayOutputStream();
                if(!proof.compress(Bitmap.CompressFormat.PNG,100,bytes))return null;
                return bytes.toByteArray();
            }
            FrameTools.checkpoint(0);
            try{
                PreviewSurface surface=surfaces[slot];
                if(ticket!=revision)return null;
                if(surface==null)throw new IllegalStateException();
                surface.draw(proof,width,height);
                output.put("texture",surface.id());
            }catch(RuntimeException unavailable){
                ByteArrayOutputStream bytes=new ByteArrayOutputStream();
                if(!proof.compress(Bitmap.CompressFormat.PNG,100,bytes))return null;
                output.put("bytes",bytes.toByteArray());
            }
            FrameTools.checkpoint(0);
            if(full&&ticket==revision)captureThumbnail(proof,output,Boolean.TRUE.equals(m.argument("deferThumbnail")));
        }finally{buffers.release(proof);}
        FrameTools.checkpoint(0);
        if(ticket!=revision)return null;
        if(full){
            if(raw.length!=Studio.SIZE)throw new IllegalStateException("Invalid final size");
            lastLook=v;approvedGeometry=key;
            paperProof=simulate;proofLight=lamp;proofDistance=distanceSim;approved=raw;ready=ticket;
        }
        if(full&&android.os.SystemClock.elapsedRealtime()>=nextBudgetCheck)refreshBudget();
        output.put("constrained",constrained);
        output.put("motionConstrained",motionConstrained);
        output.put("width",width);
        output.put("resize",reused||cached&&!m.method.equals("scorePreview")?"cached":((scaled-start)/1000000)+" ms");
        output.put("prepared",cache.hit);
        output.put("cached",cached);
        output.put("processing",(processed-scaled)/1000000);
        output.put("display",(System.nanoTime()-processed)/1000000);
        return output;
    }
    // Temporary route cleanup must not invalidate the editor's Auto replies.
    private volatile int optionEpoch,autoOptionEpoch;
    private final PreviewScheduler optionWorker=new PreviewScheduler();
    private io.flutter.view.TextureRegistry textureRegistry;
    // Created and released on the platform thread, separate from editor surfaces.
    private final Map<String,PreviewSurface> proofSurfaces=new HashMap<>();
    private final PreviewCache labCache=new PreviewCache(1920000,2);
    private final PreviewCache optionCache=new PreviewCache(1440000,48),
        tileCache=new PreviewCache(960000,96),screenCache=new PreviewCache(960000,64);
    private final PreviewScheduler drafts=new PreviewScheduler();
    private final PreviewSurface[] surfaces=new PreviewSurface[4];
    // Keep only two packed native proofs and the unedited crop. Avoid a
    // separate native prepared copy; option lanes still memoize preparation.
    private final PreviewCache finalCache=new PreviewCache(1920000,2,false),
        quickCache=new PreviewCache(720000,3);
    private volatile boolean hasSourceTexture;
    private volatile int sourceEpoch;
    private final PreviewCache mediumCache=new PreviewCache(360000,6),smallCache=new PreviewCache(115200,12);
    private void releaseOptionBuffers(boolean newSource){
        optionBitmap.clear();
        for(PreviewCache cache:new PreviewCache[]{labCache,optionCache,tileCache,screenCache}){
            if(newSource)cache.forgetSource();else cache.discardBuffers();
        }
    }
    private void releaseDraftBuffers(boolean newSource){
        draftBitmap.clear();
        for(PreviewCache cache:new PreviewCache[]{quickCache,mediumCache,smallCache}){
            if(newSource)cache.forgetSource();else cache.discardBuffers();
        }
    }
    private void replaceSource(Bitmap next){
        revision++;displayEpoch++;optionEpoch++;optionWorker.cancelAll();sourceEpoch++;
        source=next;editInfo="{}";approved=null;ready=-1;hasSourceTexture=false;
        drafts.cancelAll();scores.clear();lastLook=null;approvedGeometry=null;analysis=null;
        // replaceSource runs on the final worker. The other two lanes may
        // still be finishing a cancelled request that owns the old arrays.
        finalBitmap.clear();clearThumbnail();finalCache.forgetSource();
        drafts.maintain(()->releaseDraftBuffers(true));
        optionWorker.maintain(()->releaseOptionBuffers(true));
        if(surfaces[0]!=null)try{
            float factor=Math.min(1,1600f/Math.max(next.getWidth(),next.getHeight()));
            surfaces[0].draw(next,Math.max(1,Math.round(factor*next.getWidth())),Math.max(1,Math.round(factor*next.getHeight())));
            hasSourceTexture=true;
        }catch(RuntimeException unavailable){hasSourceTexture=false;}
    }
    // Called on the final worker only, after the Dart editor has flushed its
    // project. A delayed release must never discard a newly opened source.
    private boolean releaseEditorSource(int epoch){
        if(epoch!=sourceEpoch)return false;
        revision++;displayEpoch++;sourceEpoch++;optionEpoch++;optionWorker.cancelAll();drafts.cancelAll();
        source=null;hasSourceTexture=false;approved=null;ready=-1;
        lastLook=null;approvedGeometry=null;analysis=null;scores.clear();auxiliary=null;
        finalBitmap.clear();clearThumbnail();finalCache.forgetSource();
        discardDerivedTables();
        drafts.maintain(()->releaseDraftBuffers(true));
        optionWorker.maintain(()->{
            releaseOptionBuffers(true);
            for(int i=0;i<4;i++)lab.set(i,null);
        });
        // Active jobs have their own Bitmap references. Let the runtime free
        // the old source after they finish instead of recycling it in use.
        return true;
    }
    // SurfaceTexture buffers are graphics memory, independent of Java arrays.
    // Release them on the platform thread and recreate empty texture entries.
    private void resetEditorSurfaces(){
        for(PreviewSurface old:proofSurfaces.values())closePreview(old);
        proofSurfaces.clear();
        for(int i=0;i<surfaces.length;i++){
            PreviewSurface old=surfaces[i];surfaces[i]=null;
            closePreview(old);
            if(textureRegistry!=null)try{surfaces[i]=new PreviewSurface(textureRegistry);}
            catch(RuntimeException unavailable){/* PNG fallback */}
        }
    }
    private static void closePreview(PreviewSurface surface){
        if(surface!=null)try{surface.close();}
        catch(RuntimeException unavailable){/* Engine may already be detached. */}
    }
    private synchronized void discardDerivedTables(){tables=null;}
    private volatile boolean constrained,memoryPressure,motionConstrained;
    private long nextBudgetCheck;
    private boolean refreshBudget(){
        android.os.PowerManager power=getSystemService(android.os.PowerManager.class);
        motionConstrained=memoryPressure||getSystemService(android.app.ActivityManager.class).isLowRamDevice()
            ||power.isPowerSaveMode()||power.getCurrentThermalStatus()>=android.os.PowerManager.THERMAL_STATUS_MODERATE;
        boolean low=motionConstrained||"Power saving".equals(prefs().getString("renderBudget","Balanced"));
        if(low!=constrained){
            constrained=low;RenderWorkers.budget(low);
            for(PreviewCache cache:previewCaches()){
                if(low){cache.memo.trim(false);cache.auto.clear();}else cache.memo.restoreBudget();
            }
        }
        nextBudgetCheck=android.os.SystemClock.elapsedRealtime()+5000;
        return low;
    }
    private PreviewCache[] previewCaches(){
        return new PreviewCache[]{finalCache,quickCache,mediumCache,smallCache,labCache,optionCache,tileCache,screenCache};
    }
    @Override public void onTrimMemory(int level){
        super.onTrimMemory(level);
        if(level==android.content.ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN){
            // A picker or app switch is not a low-memory signal.
            for(PreviewCache cache:new PreviewCache[]{tileCache,screenCache,optionCache})cache.memo.trim(false);
            return;
        }
        if(level>=android.content.ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW)
            trimPreviews(level>=android.content.ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL);
    }
    @Override public void onLowMemory(){
        super.onLowMemory();
        trimPreviews(true);
    }
    private void trimPreviews(boolean severe){
        scores.clear();memoryPressure=true;motionConstrained=true;constrained=true;RenderWorkers.budget(true);
        // Packed-raster caches are synchronized and can be trimmed immediately.
        for(PreviewCache cache:previewCaches())cache.memo.trim(severe);
        // Crop/working arrays must instead be released by their owning lane.
        if(!worker.isShutdown())worker.execute(()->{
            finalBitmap.clear();finalCache.discardBuffers();
            if(severe)discardDerivedTables();
        });
        drafts.maintain(()->releaseDraftBuffers(false));
        optionWorker.maintain(()->releaseOptionBuffers(false));
    }
    @Override protected void onResume(){
        super.onResume();
        // Results normally precede onResume. A missing result must never block Home.
        if(documentRequest!=0&&picker==null)recoverDocument(documentRequest,RESULT_CANCELED,null);
        RemoteListener.visible(true);
        RemoteListener.restore(this);
        memoryPressure=false;
        worker.execute(()->{
            for(PreviewCache cache:previewCaches())cache.memo.restoreBudget();
            constrained=false;RenderWorkers.budget(false);refreshBudget();
        });
    }
    private final ExecutorService exports=new ThreadPoolExecutor(0,1,20,TimeUnit.SECONDS,
        new ArrayBlockingQueue<Runnable>(1));
    private volatile boolean exportCancelled,exportActive,exportCommitting;
    private volatile int exportDone;
    @Override protected void onDestroy(){
        synchronized(this){
            exportCancelled=true;
            batchRetry.cancel();
        }
        exports.shutdown();
        if(librarySync!=null)librarySync.stopManual();
        savedThumbnails.close();
        revision++;displayEpoch++;optionEpoch++;optionWorker.cancelAll();drafts.cancelAll();
        optionWorker.maintain(()->releaseOptionBuffers(true));
        drafts.maintain(()->releaseDraftBuffers(true));
        optionWorker.close();drafts.close();
        worker.execute(()->{source=null;approved=null;finalBitmap.clear();clearThumbnail();finalCache.forgetSource();if(book!=null)book.close();});
        for(PreviewSurface s:proofSurfaces.values())s.close();
        proofSurfaces.clear();
        for(PreviewSurface s:surfaces)if(s!=null)s.close();
        super.onDestroy();
    }
}

