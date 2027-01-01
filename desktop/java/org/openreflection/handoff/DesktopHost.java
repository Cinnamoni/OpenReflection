// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.graphics.*;
import android.content.*;
import io.flutter.plugin.common.MethodCall;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.*;
import org.json.*;

/** Persistent, private stdio worker. Phone tap listener is opt-in for one send. */
final class DesktopHost extends Context {
    private static final int BATCH_QUEUE_BYTES=4*1024*1024;
    private final File home, cache;
    private final DesktopArtworkCache artwork;
    private static final List<Integer> MEMORY_MIB=List.of(16,32,64,128,256,512,1024,2048,4096);
    private final DesktopStorage storage;
    private final SharedPreferences preferences;
    private final ExecutorService worker=Executors.newSingleThreadExecutor();
    // Interactive previews and all mutable editor operations stay ordered on
    // worker. Only disposable cache operations and read-only shelf work split off.
    private final ExecutorService proofs=new ThreadPoolExecutor(1,1,0,TimeUnit.MILLISECONDS,
        new ArrayBlockingQueue<>(2),new ThreadPoolExecutor.CallerRunsPolicy());
    private final ExecutorService thumbnails=Executors.newSingleThreadExecutor();
    private final ExecutorService maintenance=Executors.newSingleThreadExecutor();
    private final java.util.concurrent.locks.ReentrantReadWriteLock workspaceGate=
        new java.util.concurrent.locks.ReentrantReadWriteLock(true);
    private final SavedThumbnailQueue savedThumbnails=new SavedThumbnailQueue(thumbnails);
    private final ConcurrentMap<String,java.util.concurrent.atomic.AtomicBoolean> batchRequests=new ConcurrentHashMap<>();
    private final PreviewScheduler optionWorker=new PreviewScheduler();
    private volatile int revision,displayEpoch,optionEpoch,autoEpoch,ideasEpoch;
    private int ready=-1;
    private volatile Bitmap source;
    private DerivedTableBank tables;
    private byte[] approved;
    private boolean paperProof,constrained,motionConstrained;
    private int proofLight,proofDistance;
    private long nextBudgetCheck;
    private int desktopCpuLimit,desktopCpuEffective;
    private Main.State lastLook;
    private String approvedGeometry;
    private int[] sampled,scanPixels;
    private int sampledPage=-1;
    private final Map<Integer,File> photos=new HashMap<>();
    // Normalised, private PNGs survive edits to the original file. Keep
    // at most two small crops in memory and no full imported bitmaps.
    private final Map<String,byte[]> cropCache=new LinkedHashMap<>(4,.75f,true){
        @Override protected boolean removeEldestEntry(Map.Entry<String,byte[]> entry){return size()>2;}
    };
    private void retainPhotos(Collection<?> keep){
        cropCache.clear();
        photos.entrySet().removeIf(e->{
            if(keep.contains(e.getKey()))return false;
            e.getValue().delete();return true;
        });
    }
    private byte[] readCrop(MethodCall m)throws IOException{
        int id=val(m,"id");
        File image=photos.get(id);
        if(image==null)throw new IOException("Select the photo again");
        try(var stream=javax.imageio.ImageIO.createImageInputStream(image)){
            if(stream==null)throw new IOException("Collage image unavailable");
            var reader=javax.imageio.ImageIO.getImageReadersByFormatName("png").next();
            try{
                reader.setInput(stream);
                int w=reader.getWidth(0),h=reader.getHeight(0);
                int l=Math.min(w-1,Math.max(0,(int)Math.round(w*((Number)m.argument("left")).doubleValue())));
                int t=Math.min(h-1,Math.max(0,(int)Math.round(h*((Number)m.argument("top")).doubleValue())));
                int r=Math.min(w,Math.max(l+1,(int)Math.round(w*((Number)m.argument("right")).doubleValue())));
                int b=Math.min(h,Math.max(t+1,(int)Math.round(h*((Number)m.argument("bottom")).doubleValue())));
                double scale=m.hasArgument("scale")?((Number)m.argument("scale")).doubleValue():1;
                scale=Math.min(1,scale*1.15);
                int tw=Math.max(1,(int)Math.round((r-l)*scale)),th=Math.max(1,(int)Math.round((b-t)*scale));
                String key=id+":"+l+":"+t+":"+r+":"+b+":"+tw+":"+th;
                byte[] hit=cropCache.get(key);
                if(hit!=null)return hit;
                var params=reader.getDefaultReadParam();
                params.setSourceRegion(new java.awt.Rectangle(l,t,r-l,b-t));
                int sample=Math.max(1,Math.min((r-l)/tw,(b-t)/th)/2);
                params.setSourceSubsampling(sample,sample,0,0);
                var decoded=reader.read(0,params);
                int x=decoded.getWidth(),y=decoded.getHeight();
                Bitmap region=Bitmap.createBitmap(decoded.getRGB(0,0,x,y,null,0,x),x,y,Bitmap.Config.ARGB_8888);
                byte[] out=bitmapPng(x==tw&&y==th?region:Bitmap.createScaledBitmap(region,tw,th,true));
                if(out.length<=2*1024*1024)cropCache.put(key,out);
                return out;
            }finally{reader.dispose();}
        }
    }
    private int nextPhoto;
    // Shared renderer automatically falls back to PNG in the absence of a texture.
    private static final class PreviewSurface {
        void draw(Bitmap b,int w,int h){throw new UnsupportedOperationException();}
        long id(){return -1;}
    }
    private DesktopHost(File home)throws IOException{this(home,new File(home,"cache"),null);}
    private DesktopHost(File home,File cache,DesktopStorage storage)throws IOException{
        this.home=home;this.cache=cache;this.storage=storage;
        File[] expired=cache.listFiles((dir,name)->name.matches("(collage-input-|pending-photo-)[0-9]+[.]png"));
        if(expired!=null)for(File file:expired)if(file.isFile()&&file.lastModified()<System.currentTimeMillis()-172800000L)file.delete();
        Files.createDirectories(cache.toPath());
        artwork=new DesktopArtworkCache(cache,home,diskBudget());
        if(storage!=null&&storage.freshDefaultHome){
            File visual=new File(home,"desktop-visual.json");
            if(Files.notExists(visual.toPath(),LinkOption.NOFOLLOW_LINKS)){
                JSONObject defaults=new JSONObject().put("style","Fluent System")
                    .put("density","Comfortable").put("systemAccent",false).put("mica",false);
                writeWorkspace(visual,defaults.toString().getBytes(StandardCharsets.UTF_8));
            }
        }
        preferences=new SharedPreferences(new File(home,"preferences.json"));
        try{new LibrarySyncStore(home,prefs()).recover();}
        catch(Exception e){throw new IOException("Library sync recovery required",e);}
        desktopCpuLimit=readDesktopCpuLimit();
        refreshBudget();
        // The untouched desktop paper default is supplied by the shared
        // settings read. Only a user's explicit choice belongs in storage,
        // so an Android workspace may restore its own paper preference.
    }
    public SharedPreferences getSharedPreferences(String name,int mode){return preferences;}
    private SharedPreferences prefs(){return CalibrationPreferences.read(this);}
    private File getFilesDir(){return home;}
    private File getCacheDir(){return cache;}
    private File getNoBackupFilesDir(){return home;}
    private int val(MethodCall m,String key){return ((Number)m.argument(key)).intValue();}
    private synchronized void discardDerivedTables(){tables=null;}
    // A separate Windows-local preference, not a portable workspace recipe.
    private File desktopCpuFile(){return new File(home,"desktop-cpu-limit.txt");}
    private int readDesktopCpuLimit(){
        File file=desktopCpuFile();
        if(!file.isFile()||file.length()>8)return 0;
        try{
            int value=Integer.parseInt(Files.readString(file.toPath()));
            return value>=0&&value<=4?value:0;
        }catch(IOException|NumberFormatException invalid){return 0;}
    }
    private Map<String,Object> desktopCpuStatus(){
        return Map.of("limit",desktopCpuLimit,"effective",desktopCpuEffective,
            "maximum",RenderWorkers.desktopMaximumThreads());
    }
    private boolean refreshBudget(){
        boolean low="Power saving".equals(prefs().getString("renderBudget","Balanced"));
        constrained=low;
        // A changed CPU preference must take effect even when low is unchanged.
        // All desktop render/score/batch requests share the serial host lane.
        desktopCpuEffective=RenderWorkers.desktopBudget(low,desktopCpuLimit);
        nextBudgetCheck=android.os.SystemClock.elapsedRealtime()+5000;
        return low;
    }
    // Caption rasterisation differs by platform; Java2D is used only for the label.
    private static void stamp(byte[] raw,int tile,String title){
        var image=new java.awt.image.BufferedImage(592,44,java.awt.image.BufferedImage.TYPE_INT_RGB);
        var g=image.createGraphics();
        try{
            g.setColor(java.awt.Color.WHITE);g.fillRect(0,0,592,44);
            g.setColor(java.awt.Color.BLACK);
            int size=27;do{g.setFont(new java.awt.Font("SansSerif",java.awt.Font.BOLD,size--));}while(g.getFontMetrics().stringWidth(title)>580&&size>6);
            g.drawString(title,(592-g.getFontMetrics().stringWidth(title))/2,32);
        }finally{g.dispose();}
        for(int y=0;y<44;y++)for(int x=0;x<592;x++)if(Quality.luma(image.getRGB(x,y))<128){
            int offset=(LabSheet.top(tile)+480+y)*600+(LabSheet.start(tile)+x)/2;
            raw[offset]&=(byte)((x&1)==0?15:240);
        }
    }

    // SHARED_EDITOR

    // Only accept paths selected by the foreground Windows runner. The JVM
    // never opens a dialog, including on missing or malformed path requests.
    private static File[] selectedPaths(MethodCall m,int min,int max)throws IOException{
        if(m.paths.size()<min||m.paths.size()>max)throw new IOException("Invalid file selection");
        File[] files=new File[m.paths.size()];
        for(int i=0;i<files.length;i++){
            files[i]=new File(m.paths.get(i));
            if(!files[i].isAbsolute())throw new IOException("Invalid file selection");
        }
        return files;
    }
    private static File selectedFile(MethodCall m)throws IOException{
        return selectedPaths(m,1,1)[0];
    }
    private static Bitmap load(File file)throws IOException{
        // Inspect dimensions before decoding; downsample very large inputs.
        try(var stream=javax.imageio.ImageIO.createImageInputStream(file)){
            return decodePhoto(stream,JpegOrientation.read(file));
        }
    }
    private static Bitmap decodePhoto(javax.imageio.stream.ImageInputStream stream,int orientation)throws IOException{
            return decodePhoto(stream,orientation,3200);
    }
    private static Bitmap decodePhoto(javax.imageio.stream.ImageInputStream stream,int orientation,int limit)throws IOException{
            if(stream==null)throw new IOException("Could not open photo");
            var readers=javax.imageio.ImageIO.getImageReaders(stream);
            if(!readers.hasNext())throw new IOException("Unsupported photo format");
            var reader=readers.next();
            try{
                reader.setInput(stream,true,true);
                int w=reader.getWidth(0),h=reader.getHeight(0);
                if(w<=0||h<=0)throw new IOException("Invalid image size");
                var params=reader.getDefaultReadParam();
                int skip=Math.max(1,Math.max(w,h)/limit);
                params.setSourceSubsampling(skip,skip,0,0);
                var decoded=reader.read(0,params);
                w=decoded.getWidth();h=decoded.getHeight();
                double scale=Math.min(1,(double)limit/Math.max(w,h));
                return JpegOrientation.apply(Bitmap.fromDecoded(decoded,Math.max(1,(int)(w*scale)),
                    Math.max(1,(int)(h*scale))),orientation);
            }finally{reader.dispose();}
    }
    private static byte[] bitmapPng(Bitmap b)throws IOException{
        var stream=new ByteArrayOutputStream();
        if(!b.compress(Bitmap.CompressFormat.PNG,100,stream))throw new IOException("Could not encode PNG");
        return stream.toByteArray();
    }
    private static void write(File dest,byte[] bytes)throws IOException{writeFile(dest,bytes,false);}
    private static void writeWorkspace(File dest,byte[] bytes)throws IOException{writeFile(dest,bytes,true);}
    private static void writeFile(File dest,byte[] bytes,boolean recovery)throws IOException{
        android.util.AtomicFile file=new android.util.AtomicFile(dest,recovery);
        var out=file.startWrite();
        try{out.write(bytes);file.finishWrite(out);}catch(IOException|RuntimeException e){file.failWrite(out);throw e;}
    }
    private static JSONObject checkedLayout(JSONObject input)throws Exception{
        JSONObject checked=new JSONObject();
        for(String key:List.of("navigationWidth","inspectorWidth")){
            double value=input.getDouble(key),min=key.equals("navigationWidth")?160:320,max=key.equals("navigationWidth")?260:480;
            if(!Double.isFinite(value)||value<min||value>max)throw new IllegalArgumentException("Invalid panel width");
            checked.put(key,value);
        }
        for(String key:List.of("navigationVisible","inspectorVisible","filmstripVisible"))
            checked.put(key,input.getBoolean(key));
        if(input.has("filmstripHeight")){
            Object height=input.get("filmstripHeight");
            if(!List.of(68,92,116).contains(height))throw new IllegalArgumentException("Invalid filmstrip size");
            checked.put("filmstripHeight",height);
        }
        if(input.has("groups")){
            JSONObject groups=input.getJSONObject("groups"),safe=new JSONObject();
            for(String key:List.of("Profile","Legacy","Frame","Looks","Color","Dither","Adjust","Advanced","Rendering","Simulation"))
                if(groups.has(key))safe.put(key,groups.getBoolean(key));
            checked.put("groups",safe);
        }
        return checked;
    }

    private void exportTo(File dest,byte[] raw,boolean extra)throws Exception{
        write(dest,png(raw,false));
        if(prefs().getBoolean("keep",true)){
            try{library().record(false,raw,new JSONObject(extra?extraInfo:editInfo).put("frame","file"));}
            catch(Exception problem){System.err.println("Could not save export history: "+problem);}
        }
    }
    private boolean export(boolean extra,File dest)throws Exception{
        byte[] raw=target(extra).clone();
        exportTo(dest,raw,extra);
        return true;
    }
    private static boolean validExportName(String name){
        if(name.length()>104||!name.matches("[a-zA-Z0-9][a-zA-Z0-9 _-]*\\.png"))return false;
        String stem=name.substring(0,name.length()-4);
        return !stem.endsWith(" ")&&!stem.matches("(?i)CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9]");
    }
    // Count wire nibbles rather than the simulated RGB proof. Photo.codes
    // supplies the shared black, white, yellow, red, blue, green order.
    private static int[] proofPigmentCounts(byte[] raw){
        if(raw.length!=Studio.SIZE)throw new IllegalArgumentException("Invalid proof size");
        int[] byCode=new int[16];
        for(byte packed:raw){byCode[(packed>>>4)&15]++;byCode[packed&15]++;}
        int[] counts=new int[Photo.codes.length];
        int total=0;
        for(int i=0;i<counts.length;i++){counts[i]=byCode[Photo.codes[i]];total+=counts[i];}
        if(total!=Photo.W*Photo.H)throw new IllegalStateException("Unknown pigment code");
        return counts;
    }

    // Decode the exact approved wire indices. This is inspection-only and
    // deliberately independent of the simulated display RGB palette.
    private static byte[] proofPigmentIndices(byte[] raw){
        if(raw.length!=Studio.SIZE)throw new IllegalArgumentException("Invalid proof size");
        int[] lookup=new int[16];
        Arrays.fill(lookup,-1);
        for(int i=0;i<Photo.codes.length;i++)lookup[Photo.codes[i]]=i;
        byte[] indices=new byte[Photo.W*Photo.H];
        for(int i=0;i<raw.length;i++){
            int a=lookup[(raw[i]>>>4)&15],b=lookup[raw[i]&15];
            if(a<0||b<0)throw new IllegalStateException("Unknown pigment code");
            indices[2*i]=(byte)a;indices[2*i+1]=(byte)b;
        }
        return indices;
    }

    private static final int CLASSIFICATION_LIMIT=20000;
    private static final int CLASSIFICATION_BYTES=4*1024*1024;
    private static final Set<String> CLASSIFICATION_LABELS=Set.of("","red","orange","yellow","green","blue","purple");
    private static boolean classificationIdentity(String key){
        return key.matches("project/[0-9]{12,20}")||
            key.matches("(favorite|sent)/[a-f0-9-]{1,200}\\.e13");
    }
    private boolean activeClassificationIdentity(String key){
        if(!classificationIdentity(key))return false;
        int slash=key.indexOf('/');
        String kind=key.substring(0,slash),id=key.substring(slash+1);
        return kind.equals("project")?new Projects(home).file(id,".json").isFile()&&
            new Projects(home).file(id,".png").isFile():library().image(kind.equals("favorite"),id).isFile();
    }
    private static int classificationRating(Object value){
        if(!(value instanceof Integer||value instanceof Long))
            throw new IllegalArgumentException("Invalid star rating");
        long rating=((Number)value).longValue();
        if(rating<0||rating>5)throw new IllegalArgumentException("Invalid star rating");
        return (int)rating;
    }
    private File classificationFile(){return new File(home,"desktop-library-classification.json");}
    private JSONObject loadClassification()throws IOException{
        File file=classificationFile();
        if(!file.exists())return new JSONObject();
        if(!file.isFile()||file.length()>CLASSIFICATION_BYTES)
            throw new IOException("Invalid library rating data");
        JSONObject data=new JSONObject(Files.readString(file.toPath()));
        if(data.length()>CLASSIFICATION_LIMIT)throw new IOException("Invalid library rating data");
        for(String key:data.keySet()){
            JSONObject row=data.getJSONObject(key);
            if(!classificationIdentity(key)||row.length()!=2||
                !CLASSIFICATION_LABELS.contains(row.getString("label")))
                throw new IOException("Invalid library rating data");
            classificationRating(row.get("rating"));
        }
        return data;
    }
    private String saveClassification(String json)throws IOException{
        if(json.length()>CLASSIFICATION_BYTES)throw new IllegalArgumentException("Invalid rating request");
        JSONObject input=new JSONObject(json);
        JSONArray ids=input.getJSONArray("ids");
        boolean rating=input.has("rating"),label=input.has("label");
        if(input.length()!=2||rating==label||ids.length()<1||ids.length()>CLASSIFICATION_LIMIT)
            throw new IllegalArgumentException("Invalid rating request");
        int stars=rating?classificationRating(input.get("rating")):0;
        String colour=label?input.getString("label"):"";
        if(!CLASSIFICATION_LABELS.contains(colour))throw new IllegalArgumentException("Invalid colour label");
        Set<String> keys=new LinkedHashSet<>();
        for(int i=0;i<ids.length();i++){
            String key=ids.getString(i);
            if(!activeClassificationIdentity(key)||!keys.add(key))
                throw new IllegalArgumentException("Invalid library identity");
        }
        // Validate the entire transaction before touching the separately
        // stored ratings. Corrupt existing data must never be overwritten.
        JSONObject data=loadClassification();
        for(String key:keys){
            JSONObject old=data.optJSONObject(key);
            int nextRating=rating?stars:old==null?0:old.getInt("rating");
            String nextLabel=label?colour:old==null?"":old.getString("label");
            if(nextRating==0&&nextLabel.isEmpty())data.remove(key);
            else data.put(key,new JSONObject().put("rating",nextRating).put("label",nextLabel));
        }
        byte[] bytes=data.toString().getBytes(StandardCharsets.UTF_8);
        if(data.length()>CLASSIFICATION_LIMIT||bytes.length>CLASSIFICATION_BYTES)
            throw new IOException("Library rating limit reached");
        writeWorkspace(classificationFile(),bytes);
        return data.toString();
    }

    private final WindowsTap windowsTap = new WindowsTap();
    private final ScheduledExecutorService syncClock=Executors.newSingleThreadScheduledExecutor();
    private boolean automaticSyncEnabled(){return prefs().getBoolean("autoLibrarySync",false);}
    private boolean automaticSync(boolean enable)throws Exception{
        if(enable&&!WindowsTap.paired())throw new IOException("Pair Android first");
        if(!prefs().edit().putBoolean("autoLibrarySync",enable).commit())throw new IOException("Cannot save sync setting");
        if(!enable)librarySync().stopAutomatic();
        else listenForSync();
        return true;
    }
    private void listenForSync(){
        if(!automaticSyncEnabled()||!WindowsTap.paired())return;
        try{
            List<String> addresses=Arrays.asList(WindowsTap.addresses().split(", "));
            String ip=prefs().getString("syncInterface","");
            if(ip.isEmpty()&&addresses.size()==1)ip=addresses.get(0);
            if(ip.isEmpty()||!addresses.contains(ip))return;
            librarySync().automatic(true,java.net.InetAddress.getByName(ip),WindowsTap.pairingCode(),null);
        }catch(Exception unavailable){/* Retry when the chosen interface returns. */}
    }
    private LibrarySyncSession librarySync;
    private LibrarySyncSession librarySync(){
        if(librarySync==null)librarySync=new LibrarySyncSession(worker,new LibrarySyncStore(home,prefs()));
        return librarySync;
    }
    private WindowsTap.Accepted acceptedTap(String snapshot){
        // The radio listener is not the studio worker. Serialize the accepted
        // raster with export, Library sync and retention mutations, and wait
        // for the result so WindowsTap can report a history failure correctly.
        return raw -> worker.submit(()->{
            if(prefs().getBoolean("keep",true))
                library().record(false,raw,new JSONObject(snapshot).put("frame","skipper"));
            return null;
        }).get();
    }
    private int diskBudget(){
        File file=new File(home,"desktop-disk-gib.txt");
        if(!file.isFile())return DesktopArtworkCache.DEFAULT;
        try{
            if(file.length()<=16){
                int gib=Integer.parseInt(Files.readString(file.toPath()));
                if(DesktopArtworkCache.BUDGETS.contains(gib))return gib;
            }
        }catch(IOException|NumberFormatException ignored){}
        return 0;
    }
    private int[] paperSnapshot(){
        synchronized(preferences){
            int[] inks=Arrays.copyOf(Studio.PAPER,CalibrationPreferences.count(preferences));
            for(int i=0;i<inks.length;i++)inks[i]=preferences.getInt("ink"+i,inks[i]);
            return inks;
        }
    }
    private byte[] cachedSavedThumbnail(File file)throws Exception{
        int[] inks=paperSnapshot();
        var slot=artwork.preview(file,"saved-v1/"+Arrays.toString(inks));
        byte[] png=slot==null?null:slot.load();
        if(png!=null)return png;
        png=savedProofPng(SavedPanelPreview.thumbnail(Studio.read(file),inks),SavedPanelPreview.WIDTH,SavedPanelPreview.HEIGHT);
        if(slot!=null)slot.write(png);
        return png;
    }
    private String desktopTrash(String kind,String id)throws Exception{
        String token=library().trash(kind,id);
        if(token!=null){
            if("project".equals(kind))artwork.forget(new Projects(home).file(id,".png"));
            else artwork.forget(new File(dir("favorite".equals(kind)),id));
        }
        return token;
    }
    // A unique checkpoint owns its compact overlay. An older overlay can
    // never be replayed against reordered jobs after a crash.
    private String checkpoint;
    private JSONObject changes=new JSONObject();
    private File journal(String key)throws IOException{
        if(!key.matches("[0-9a-f-]{36}"))throw new IOException("Invalid queue checkpoint");
        return new File(home,"batch-"+key+".json");
    }
    private String restoreQueue(String json)throws IOException{
        JSONObject queue=new JSONObject(json);
        String key=queue.optString("checkpoint","");
        if(key.isEmpty())return json;
        Path path=journal(key).toPath();
        checkpoint=key;changes=new JSONObject();
        if(Files.notExists(path,LinkOption.NOFOLLOW_LINKS))return json;
        if(!Files.isRegularFile(path,LinkOption.NOFOLLOW_LINKS)||Files.size(path)>BATCH_QUEUE_BYTES)
            throw new IOException("Unreadable queue changes");
        JSONObject delta=new JSONObject(Files.readString(path));
        changes=delta;
        JSONArray jobs=queue.getJSONArray("jobs");
        for(String index:delta.keySet()){
            JSONObject job=jobs.getJSONObject(Integer.parseInt(index)),change=delta.getJSONObject(index);
            for(String field:List.of("state","output","error"))job.put(field,change.getString(field));
        }
        return queue.toString();
    }
    private File importCheckpoint(String id)throws IOException{
        if(id==null||!id.matches("[0-9]{12,20}"))throw new IOException("Invalid project ID");
        return new File(cache,"pending-photo-"+id+".png");
    }
    private Object desktopAction(MethodCall m)throws Exception{
        switch(m.method){
            case "librarySyncStatus":return librarySync().status();
            case "librarySyncAllowReimport":
                new LibrarySyncStore(home,prefs()).allowReimport((String)m.arguments);return true;
            case "librarySyncHistory":return new LibrarySyncStore(home,prefs()).history();
            case "librarySyncDismiss":librarySync().stopManual();return true;
            case "librarySyncStop":librarySync().stop();return true;
            case "librarySyncStart":{
                String ip=(String)m.arguments;
                if(!Arrays.asList(WindowsTap.addresses().split(", ")).contains(ip)||ip.isEmpty())
                    throw new IOException("Choose a private Wi-Fi address");
                prefs().edit().putString("syncInterface",ip).apply();
                librarySync().start(true,java.net.InetAddress.getByName(ip),WindowsTap.pairingCode());return true;
            }
            case "tapAddresses": return WindowsTap.addresses();
            case "tapPaired": return WindowsTap.paired();
            case "tapPair": automaticSync(false);librarySync().stop();return windowsTap.pair();
            case "tapShowCode": return WindowsTap.pairingCode();
            case "tapForget": automaticSync(false);librarySync().stop();windowsTap.forget(); return true;
            case "tapStartPhone":
            case "tapStartFast":
            case "tapStart": {
                prefs().edit().putString("syncInterface",(String)m.arguments).apply();
                windowsTap.start(target(false), (String)m.arguments, "tapStartFast".equals(m.method),
                    prefs().getBoolean("adaptiveBle",false), acceptedTap(editInfo), "tapStartPhone".equals(m.method));
                return true;
            }
            case "tapStatus": return windowsTap.status();
            case "tapStop": windowsTap.stop(); return true;
            case "desktopStorageInfo":
                return storage==null?null:storage.info();
            case "desktopScheduleStorage":{
                if(storage==null)throw new IllegalStateException("Storage settings unavailable");
                storage.schedule(m.argument("mode"),m.argument("parent"));return true;
            }
            case "desktopCancelStorage":{
                if(storage==null)throw new IllegalStateException("Storage settings unavailable");
                storage.cancel();return true;
            }
            case "desktopLutSlice":{
                int id=val(m,"id"),axis=val(m,"axis"),level=val(m,"level");
                int slot=SpectraLooks.slot(id);
                if(axis<0||axis>2||level<0||level>255||id!=0&&
                    (id<18||id==32||id==33||id==34||id==36||id==37||id==38||slot<0))
                    throw new IllegalArgumentException("Invalid LUT slice");
                Panel table=id==0?null:bank(slot,false).panels[slot];
                if(id!=0&&table==null)throw new IllegalArgumentException("Colour table unavailable");
                // Adaptive is a spatial family; its single-colour mapping is
                // the base grid, not the result of scene-dependent selection.
                boolean adaptive=table!=null&&table.styles!=null;
                Panel map=adaptive?table.styles[0]:table;
                int[] target=new int[81];
                for(int y=0;y<9;y++)for(int x=0;x<9;x++){
                    int[] c=new int[3];c[axis]=level;c[(axis+1)%3]=(x*255+4)/8;c[(axis+2)%3]=(y*255+4)/8;
                    int rgb=0xff000000|c[0]<<16|c[1]<<8|c[2];
                    target[y*9+x]=(map==null?rgb:map.mapped(rgb))&0xffffff;
                }
                var out=new JSONObject().put("coordinates",map!=null&&map.spectraCoordinates())
                    .put("adaptive",adaptive).put("targets",new JSONArray(target));
                return out.toString();
            }
            case "desktopApplyMeasuredInks":{
                if(!(m.arguments instanceof int[] colors)||colors.length!=6)
                    throw new IllegalArgumentException("Enter six measured inks");
                for(int c:colors)if((c>>>24)!=255)throw new IllegalArgumentException("Invalid RGB measurement");
                installCalibration(colors.clone());return true;
            }
            case "desktopSmartCollections":return new DesktopSmartCollections(home).load();
            case "saveDesktopSmartCollection":{
                if(!(m.arguments instanceof String json))throw new IllegalArgumentException("Invalid smart collection");
                return new DesktopSmartCollections(home).save(json);
            }
            case "removeDesktopSmartCollection":{
                if(!(m.arguments instanceof String id))throw new IllegalArgumentException("Invalid smart collection");
                return new DesktopSmartCollections(home).remove(id);
            }
            case "desktopLibraryClassification":return loadClassification().toString();
            case "saveDesktopLibraryClassification":{
                if(!(m.arguments instanceof String json))throw new IllegalArgumentException("Invalid rating request");
                return saveClassification(json);
            }
            case "desktopFiles":{
                File file=new File(home,"desktop-files.json");
                return file.isFile()&&file.length()<=131072?Files.readString(file.toPath()):null;
            }
            case "saveDesktopFiles":{
                if(!(m.arguments instanceof String json)||json.length()>131072)
                    throw new IllegalArgumentException("Invalid desktop file preferences");
                JSONObject input=new JSONObject(json);
                String folder=input.getString("folder"),template=input.getString("template");
                if(folder.length()>32767||(!folder.isEmpty()&&!new File(folder).isAbsolute())||
                    !validExportName(template.replace("[date]","2026-01-01").replace("[time]","12-00-00")+".png"))
                    throw new IllegalArgumentException("Invalid desktop file preferences");
                writeWorkspace(new File(home,"desktop-files.json"),new JSONObject().put("folder",folder)
                    .put("template",template).toString().getBytes(StandardCharsets.UTF_8));
                return true;
            }
            case "exportUnique":{
                File folder=selectedFile(m);
                if(!folder.isDirectory()||!(m.arguments instanceof String name)||!validExportName(name))
                    throw new IOException("Invalid export destination");
                // CREATE_NEW reserves a unique filename before the existing
                // atomic export writer can replace it. Never overwrite another photo.
                byte[] raw=target(false).clone();
                String stem=name.substring(0,name.length()-4);
                for(int i=1;i<=10000;i++){
                    Path path=folder.toPath().resolve(stem+(i==1?"":"-"+i)+".png");
                    try{Files.createFile(path);}catch(FileAlreadyExistsException exists){continue;}
                    try{exportTo(path.toFile(),raw,false);return path.toString();}
                    catch(Exception problem){Files.deleteIfExists(path);throw problem;}
                }
                throw new IOException("Too many matching exports");
            }
            case "desktopNotifications":{
                File file=new File(home,"desktop-notifications.json");
                if(!file.isFile()||file.length()>5)return false;
                return "true".equals(Files.readString(file.toPath()));
            }
            case "saveDesktopNotifications":{
                if(!(m.arguments instanceof Boolean enabled))
                    throw new IllegalArgumentException("Invalid notification preference");
                writeWorkspace(new File(home,"desktop-notifications.json"),enabled.toString().getBytes(StandardCharsets.UTF_8));
                return true;
            }
            case "saveDesktopCpuBudget":{
                if(!(m.arguments instanceof Integer value)||value<0||value>4)
                    throw new IllegalArgumentException("Invalid desktop CPU limit");
                // Commit before applying; a failed write retains the old cap.
                writeWorkspace(desktopCpuFile(),Integer.toString(value).getBytes(StandardCharsets.UTF_8));
                desktopCpuLimit=value;refreshBudget();return desktopCpuStatus();
            }
            case "clearDesktopDiskCache":artwork.clear();return true;
            case "saveDesktopDiskGiB":{
                if(!(m.arguments instanceof Integer value)||!DesktopArtworkCache.BUDGETS.contains(value))
                    throw new IllegalArgumentException("Invalid disk cache size");
                int previous=artwork.budget();
                artwork.resize(value);
                try{writeWorkspace(new File(home,"desktop-disk-gib.txt"),Integer.toString(value).getBytes(StandardCharsets.UTF_8));}
                catch(IOException e){artwork.resize(previous);throw e;}
                return true;
            }
            case "desktopCacheMiB":{
                File file=new File(home,"desktop-cache-budget.txt");
                if(!file.exists())return 512;
                if(!file.isFile()||file.length()>16)return 32;
                try{
                    int value=Integer.parseInt(Files.readString(file.toPath()));
                    return MEMORY_MIB.contains(value)?value:32;
                }catch(IOException|NumberFormatException invalid){return 32;}
            }
            case "saveDesktopCacheMiB":{
                if(!(m.arguments instanceof Integer value)||!MEMORY_MIB.contains(value))
                    throw new IllegalArgumentException("Invalid desktop cache budget");
                writeWorkspace(new File(home,"desktop-cache-budget.txt"),Integer.toString(value).getBytes(StandardCharsets.UTF_8));
                return true;
            }
            case "desktopVisual":{
                File file=new File(home,"desktop-visual.json");
                return file.isFile()&&file.length()<=1024?Files.readString(file.toPath()):null;
            }
            case "saveDesktopVisual":{
                if(!(m.arguments instanceof String json)||json.length()>1024)
                    throw new IllegalArgumentException("Invalid desktop appearance");
                JSONObject input=new JSONObject(json);
                String style=input.getString("style"),density=input.getString("density");
                if(!List.of("Shared","Fluent Light","Fluent Dark","Fluent System").contains(style)
                    ||!List.of("Comfortable","Compact").contains(density))
                    throw new IllegalArgumentException("Invalid desktop appearance");
                JSONObject checked=new JSONObject().put("style",style).put("density",density)
                    .put("systemAccent",input.getBoolean("systemAccent"));
                // Legacy clients omit mica. Keep their payload unchanged and
                // reject malformed values before replacing the saved file.
                if(input.has("mica")){
                    if(!(input.get("mica") instanceof Boolean mica))
                        throw new IllegalArgumentException("Invalid desktop Mica preference");
                    checked.put("mica",mica);
                }
                writeWorkspace(new File(home,"desktop-visual.json"),checked.toString().getBytes(StandardCharsets.UTF_8));
                return true;
            }
            case "desktopToolbar":{
                File file=new File(home,"desktop-toolbar.json");
                return file.isFile()&&file.length()<=1024?Files.readString(file.toPath()):null;
            }
            case "saveDesktopToolbar":{
                if(!(m.arguments instanceof String json)||json.length()>1024)
                    throw new IllegalArgumentException("Invalid desktop toolbar preference");
                JSONObject input=new JSONObject(json);
                if(!(input.get("visible") instanceof Boolean))
                    throw new IllegalArgumentException("Invalid toolbar visibility");
                JSONArray order=input.getJSONArray("order");
                if(order.length()>6)throw new IllegalArgumentException("Too many toolbar entries");
                Set<String> unique=new HashSet<>();
                for(int i=0;i<order.length();i++){
                    Object value=order.get(i);
                    if(!(value instanceof String id)||!id.matches("[A-Za-z][A-Za-z0-9-]{0,63}")
                        ||id.equals("palette")||id.equals("favouriteCommands")||!unique.add(id))
                        throw new IllegalArgumentException("Invalid toolbar command ID");
                }
                JSONObject checked=new JSONObject().put("visible",input.getBoolean("visible")).put("order",order);
                writeWorkspace(new File(home,"desktop-toolbar.json"),checked.toString().getBytes(StandardCharsets.UTF_8));
                return true;
            }
            case "desktopFavouriteCommands":{
                File file=new File(home,"desktop-favourite-commands.json");
                return file.isFile()&&file.length()<=1024?Files.readString(file.toPath()):null;
            }
            case "saveDesktopFavouriteCommands":{
                if(!(m.arguments instanceof String json)||json.length()>1024)
                    throw new IllegalArgumentException("Invalid favourite desktop commands");
                JSONArray input=new JSONArray(json);
                if(input.length()>6)throw new IllegalArgumentException("Too many favourite commands");
                Set<String> unique=new HashSet<>();
                for(int i=0;i<input.length();i++){
                    Object value=input.get(i);
                    if(!(value instanceof String id)||!id.matches("[A-Za-z][A-Za-z0-9-]{0,63}")
                        ||id.equals("palette")||id.equals("favouriteCommands")||!unique.add(id))
                        throw new IllegalArgumentException("Invalid favourite command ID");
                }
                writeWorkspace(new File(home,"desktop-favourite-commands.json"),input.toString().getBytes(StandardCharsets.UTF_8));
                return true;
            }
            case "desktopShortcuts":{
                File file=new File(home,"desktop-shortcuts.json");
                return file.isFile()&&file.length()<=8192?Files.readString(file.toPath()):null;
            }
            case "saveDesktopShortcuts":{
                if(!(m.arguments instanceof String json)||json.length()>8192)
                    throw new IllegalArgumentException("Invalid desktop shortcuts");
                JSONObject input=new JSONObject(json);
                if(input.length()>128)throw new IllegalArgumentException("Too many shortcut bindings");
                for(String id:input.keySet()){
                    Object value=input.get(id);
                    if(!id.matches("[A-Za-z][A-Za-z0-9-]{0,63}")||id.equals("palette")
                        ||!(value instanceof String binding)||!binding.matches("Off|(?:(?:Ctrl|Alt)(?:[+]Shift)?[+])?(?:[A-Z0-9]|F(?:[1-9]|1[012])|Enter|Comma)"))
                        throw new IllegalArgumentException("Invalid desktop shortcut binding");
                }
                writeWorkspace(new File(home,"desktop-shortcuts.json"),input.toString().getBytes(StandardCharsets.UTF_8));
                return true;
            }
            case "desktopRecentCommands":{
                File file=new File(home,"desktop-recent-commands.json");
                return file.isFile()&&file.length()<=1024?Files.readString(file.toPath()):null;
            }
            case "saveDesktopRecentCommands":{
                if(!(m.arguments instanceof String json)||json.length()>1024)
                    throw new IllegalArgumentException("Invalid recent desktop commands");
                JSONArray input=new JSONArray(json);
                if(input.length()>8)throw new IllegalArgumentException("Too many recent commands");
                Set<String> unique=new HashSet<>();
                for(int i=0;i<input.length();i++){
                    Object value=input.get(i);
                    if(!(value instanceof String id)||!id.matches("[A-Za-z][A-Za-z0-9-]{0,63}")
                        ||id.equals("palette")||!unique.add(id))
                        throw new IllegalArgumentException("Invalid recent command ID");
                }
                writeWorkspace(new File(home,"desktop-recent-commands.json"),input.toString().getBytes(StandardCharsets.UTF_8));
                return true;
            }
            case "desktopLayout":{
                File file=new File(home,"desktop-layout.json");
                return file.isFile()&&file.length()<=1024?Files.readString(file.toPath()):null;
            }
            case "saveDesktopLayout":{
                if(!(m.arguments instanceof String json)||json.length()>1024)
                    throw new IllegalArgumentException("Invalid desktop layout");
                JSONObject input=new JSONObject(json);
                JSONObject checked=checkedLayout(input);
                if(input.has("custom"))checked.put("custom",checkedLayout(input.getJSONObject("custom")));
                writeWorkspace(new File(home,"desktop-layout.json"),checked.toString().getBytes(StandardCharsets.UTF_8));
                return true;
            }
            case "checkpointImport":{
                if(source==null||((Number)m.argument("epoch")).intValue()!=sourceEpoch)
                    throw new IOException("Photo changed during recovery save");
                File file=importCheckpoint(m.argument("id"));
                write(file,bitmapPng(source));return true;
            }
            case "recoverImport":{
                File file=importCheckpoint((String)m.arguments);
                if(!file.isFile())throw new IOException("No saved photo or temporary copy");
                Bitmap image=BitmapFactory.decodeFile(file.getAbsolutePath());
                if(image==null)throw new IOException("Unreadable temporary copy");
                replaceSource(image);return true;
            }
            case "pick":{
                replaceSource(load(selectedFile(m)));return true;
            }
            case "desktopThumbnailSource":{
                // Read only. Neither replaceSource nor showSaved is safe in a grid.
                Object input=m.hasArgument("source")?m.argument("source"):m.arguments;
                int edge=m.argument("edge") instanceof Number n?Math.max(64,Math.min(1024,n.intValue())):640;
                if(input instanceof String project){
                    File file=new Projects(home).file(project,".png");
                    if(file.length()>48L*1024*1024)throw new IOException("Project image too large");
                    try(var stream=javax.imageio.ImageIO.createImageInputStream(file)){
                        return bitmapPng(decodePhoto(stream,1,edge));
                    }
                }
                byte[] raw=Studio.read(item(new MethodCall("thumb",input)));
                Bitmap proof=Bitmap.createBitmap(Studio.preview(raw,paperSnapshot()),Photo.W,Photo.H,Bitmap.Config.ARGB_8888);
                double scale=Math.min(1,edge/(double)Math.max(Photo.W,Photo.H));
                return bitmapPng(Bitmap.createScaledBitmap(proof,Math.max(1,(int)(Photo.W*scale)),Math.max(1,(int)(Photo.H*scale)),true));
            }
            case "homeOriginal":{
                File file=new Projects(home).file((String)m.arguments,".png");
                var slot=artwork.preview(file,"original-640-v1");
                byte[] hit=slot==null?null:slot.load();
                if(hit!=null)return hit;
                try(var stream=javax.imageio.ImageIO.createImageInputStream(file)){
                    byte[] png=bitmapPng(decodePhoto(stream,1,640));
                    if(slot!=null)slot.write(png);
                    return png;
                }
            }
            case "pickClipboard":{
                if(!(m.arguments instanceof byte[] data)||data.length==0||data.length>64*1024*1024)
                    throw new IOException("Invalid clipboard photo");
                try(var stream=new javax.imageio.stream.MemoryCacheImageInputStream(new ByteArrayInputStream(data))){
                    replaceSource(decodePhoto(stream,1));
                }
                return true;
            }
            case "copyImage":return png(target(false),false);
            case "source":{
                if(source==null)return null;
                double factor=Math.min(1,1600.0/Math.max(source.getWidth(),source.getHeight()));
                Bitmap thumb=Bitmap.createScaledBitmap(source,Math.max(1,(int)(source.getWidth()*factor)),Math.max(1,(int)(source.getHeight()*factor)),true);
                return Arrays.asList(-1,source.getWidth(),source.getHeight(),sourceEpoch,bitmapPng(thumb));
            }
            case "releaseSource":return releaseEditorSource(((Number)m.arguments).intValue());
            case "claimLaunchAnimation":return prefs().getBoolean("startupAnimation",true);
            case "sharedImportCount":case "finishSharedImport":return null;
            case "optionShelf":prefs().edit().putString("optionShelf",(String)m.arguments).apply();return null;
            // Match the approved full-resolution crop, not the small source
            // thumbnail. Clone the resize cache before masking the mat: it
            // is also used by reports, analysis and subsequent renders.
            case "desktopOutputProof":return png(target(false),false);
            case "desktopAdjustedCrop":{
                if(lastLook==null||source==null||ready!=revision)return null;
                int[] pixels=Main.preparedPixels(lastLook.copy(),source,resized().clone(),bank(0,true).panels);
                return savedProofPng(pixels,Photo.W,Photo.H);
            }
            case "desktopOriginalCrop":{
                if(lastLook==null||source==null||ready!=revision)return null;
                int[] pixels=resized().clone();
                int mat=lastLook.mat;
                if(mat>0)for(int y=0;y<Photo.H;y++){
                    int start=y*Photo.W,end=start+Photo.W;
                    if(y<mat||y>=Photo.H-mat)Arrays.fill(pixels,start,end,Color.WHITE);
                    else{
                        Arrays.fill(pixels,start,start+mat,Color.WHITE);
                        Arrays.fill(pixels,end-mat,end,Color.WHITE);
                    }
                }
                return savedProofPng(pixels,Photo.W,Photo.H);
            }
            case "desktopPigmentCounts":return proofPigmentCounts(target(false));
            case "desktopPigmentIndices":return proofPigmentIndices(target(false));
            case "snapshot":{
                byte[] bytes=target(false);
                if(!paperProof)return png(bytes,false);
                int[] simulated=Studio.preview(bytes,paper());
                LocalEdits.simulate(simulated,1200,proofLight,proofDistance,ringlet());
                return savedProofPng(simulated,1200,1600);
            }
            case "projectPreviewThumbnail":return encodeThumbnail(((Number)m.arguments).longValue());
            case "refreshProof":return refreshProof(revision,displayEpoch,val(m,"paper")==1,val(m,"light"),val(m,"distanceSim"),Boolean.TRUE.equals(m.argument("deferThumbnail")));
            case "render":return render(m,revision,1200,source);
            case "draft":{
                int requested=val(m,"previewWidth");
                return render(m,revision,requested==120?120:requested==300?300:600,source);
            }
            case "scorePreviewBatch":{
                int requested=val(m,"previewWidth");
                int width=requested==1200?1200:requested==600?600:requested==150?150:300;
                List<Map<String,Object>> entries=m.argument("candidates");
                if(entries==null||entries.isEmpty()||entries.size()>16||width==1200&&entries.size()>2)throw new IllegalArgumentException("Invalid scoring batch");
                List<Object> result=new ArrayList<>();
                for(Map<String,Object> entry:entries){
                    FrameTools.checkpoint(0);
                    var args=new HashMap<>(entry);args.put("previewWidth",width);args.put("autoMetrics",true);
                    if(width==1200)args.put("autoNative",true);
                    result.add(computePreview(new MethodCall("scorePreview",args),revision,width,source,true,null));
                }
                return result;
            }
            case "optionPreview":case "scorePreview":case "inkProof":case "shadowProof":{
                int requested=m.hasArgument("previewWidth")?val(m,"previewWidth"):300;
                int width=m.method.equals("inkProof")?1200:m.method.equals("shadowProof")?600:m.method.equals("scorePreview")?
                     requested==1200&&Boolean.TRUE.equals(m.argument("autoNative"))?1200:requested==600?600:requested==150?150:300:requested==600?600:120;
                return computePreview(m,revision,width,source,true,null);
            }
            case "smartImage":{
                Main.State v=lastLook;
                if(v==null||source==null||ready!=revision)throw new IllegalStateException("Wait for the photo preview.");
                float w=v.width(source)*v.scale/2,h=v.height(source)*v.scale/2;
                return SmartImage.suggest(resized(),Math.max(v.mat,Math.round(v.x-w)),Math.max(v.mat,Math.round(v.y-h)),Math.min(1200-v.mat,Math.round(v.x+w)),Math.min(1600-v.mat,Math.round(v.y+h)),prefs().getBoolean("advanced",false));
            }
            case "sampleHue":{
                Main.State v=lastLook;
                if(v==null||ready!=revision)return -1;
                int x=val(m,"x"),y=val(m,"y");
                if(x<v.mat||y<v.mat||x>=1200-v.mat||y>=1600-v.mat)return -1;
                int c=resized()[y*1200+x];
                return HueMixer.band(Colour.tune(Render.adjust(Pixel.filter(Studio.correct(c,v.wr,v.wg,v.wb,v.lightCurve),v.filter),v.sat,v.contrast,v.bright),v.bands));
            }
            case "export":case "sharePhoto":return export(Boolean.TRUE.equals(m.arguments),selectedFile(m));
            case "libraryExport":{
                List<Map<String,Object>> rows=m.arguments();
                if(rows.isEmpty())return false;
                File file=selectedFile(m);
                if(rows.size()==1)write(file,png(libraryRaw(rows.get(0)),false));
                else zip(file,rows);
                return true;
            }
            case "desktopBatchQueue":{
                Path file=home.toPath().resolve("desktop-batch-queue.json");
                // Only a genuinely absent queue is new. An unreadable or
                // oversized existing file must lock the workspace instead
                // of allowing its queued jobs to be replaced as empty.
                if(Files.notExists(file,LinkOption.NOFOLLOW_LINKS))return null;
                if(!Files.isRegularFile(file,LinkOption.NOFOLLOW_LINKS))
                    throw new IOException("Batch queue is unreadable. Existing file retained.");
                try(var in=Files.newInputStream(file)){
                    byte[] bytes=in.readNBytes(BATCH_QUEUE_BYTES+1);
                    if(bytes.length>BATCH_QUEUE_BYTES)
                        throw new IOException("Batch queue is too large. Existing file retained.");
                    return restoreQueue(StandardCharsets.UTF_8.newDecoder().decode(java.nio.ByteBuffer.wrap(bytes)).toString());
                }
            }
            case "desktopBatchProgressSave":{
                int index=((Number)m.argument("index")).intValue();
                if(checkpoint==null||index<0||index>=256)throw new IOException("Missing queue checkpoint");
                JSONObject row=new JSONObject();
                for(String field:List.of("state","output","error"))row.put(field,(String)m.argument(field));
                changes.put(Integer.toString(index),row);
                byte[] data=changes.toString().getBytes(StandardCharsets.UTF_8);
                if(data.length>BATCH_QUEUE_BYTES)throw new IOException("Batch changes too large");
                writeWorkspace(journal(checkpoint),data);
                return true;
            }
            case "saveDesktopBatchQueue":{
                if(!(m.arguments instanceof String json)||json.length()>BATCH_QUEUE_BYTES)
                    throw new IllegalArgumentException("Invalid batch queue");
                JSONObject input=new JSONObject(json);
                if(input.getInt("version")!=1||input.getJSONArray("jobs").length()>256||
                    input.has("presets")&&input.getJSONArray("presets").length()>16)
                    throw new IllegalArgumentException("Invalid batch queue");
                input.remove("checkpoint");
                String next=input.getJSONArray("jobs").length()==0?null:UUID.randomUUID().toString();
                if(next!=null)input.put("checkpoint",next);
                byte[] bytes=input.toString().getBytes(StandardCharsets.UTF_8);
                if(bytes.length>BATCH_QUEUE_BYTES)
                    throw new IllegalArgumentException("Batch queue is too large. Existing file retained.");
                writeWorkspace(new File(home,"desktop-batch-queue.json"),bytes);
                String previous=checkpoint;
                checkpoint=next;changes=new JSONObject();
                if(previous!=null)try{Files.deleteIfExists(journal(previous).toPath());}catch(IOException ignored){}
                return true;
            }
            case "renderBatchItem":{
                File[] paths=selectedPaths(m,2,2);
                File folder=paths[1];
                if(!folder.isDirectory()||!paths[0].isFile())
                    throw new IOException("Source or output folder unavailable");
                Object requestedStem=m.argument("batchStem");
                if(requestedStem!=null&&(!(requestedStem instanceof String name)||!validExportName(name+".png")))
                    throw new IllegalArgumentException("Invalid batch output name");
                // Use the exact batch render path, never the editor's source,
                // geometry cache or approved output. Frame independently.
                MethodCall recipe=new MethodCall("batchZip",m.hasArgument("batchRecipe")?m.argument("batchRecipe"):m.arguments);
                FrameTools.checkpoint(0);
                byte[] raw=(byte[])computePreview(recipe,revision,1200,load(paths[0]),true,null);
                FrameTools.checkpoint(0);
                byte[] bytes=png(raw,false);
                FrameTools.checkpoint(0);
                String stem=paths[0].getName().replaceFirst("[.][^.]*$","")
                    .replaceAll("[^A-Za-z0-9_-]","-");
                if(stem.isEmpty()||!Character.isLetterOrDigit(stem.charAt(0)))stem="Photo-"+stem;
                if(stem.length()>75)stem=stem.substring(0,75);
                stem=requestedStem==null?stem+"-OpenReflection":(String)requestedStem;
                for(int i=1;i<=10000;i++){
                    String name=stem+(i==1?"":"-"+i)+".png";
                    Path path=folder.toPath().resolve(name);
                    // Cancellation before commit leaves no file; after reservation
                    // the atomic write completes and the real path is acknowledged.
                    FrameTools.checkpoint(0);
                    try{Files.createFile(path);}catch(FileAlreadyExistsException exists){continue;}
                    try{write(path.toFile(),bytes);return path.toString();}
                    catch(Exception problem){Files.deleteIfExists(path);throw problem;}
                }
                throw new IOException("Too many matching exports");
            }
            case "batchZip":{
                File[] paths=selectedPaths(m,2,13);
                File[] inputs=Arrays.copyOf(paths,paths.length-1);
                File file=paths[paths.length-1];
                var temp=Files.createTempFile(file.toPath().getParent(),"openreflection-",".zip");
                try{
                    try(var out=new java.util.zip.ZipOutputStream(Files.newOutputStream(temp))){
                        int n=0;for(File input:inputs){byte[] raw=(byte[])computePreview(m,revision,1200,load(input),true,null);
                            out.putNextEntry(new java.util.zip.ZipEntry(String.format(Locale.ROOT,"Photo-%03d.png",++n)));out.write(png(raw,false));out.closeEntry();}
                    }
                    Files.move(temp,file.toPath(),StandardCopyOption.REPLACE_EXISTING,StandardCopyOption.ATOMIC_MOVE);
                }finally{Files.deleteIfExists(temp);}
                return inputs.length;
            }
            case "workspaceSave":{
                File file=selectedFile(m);
                DesktopStorage.validateArchivePaths(home.toPath(),null,true);
                var temp=Files.createTempFile(file.toPath().getParent(),"workspace-",".zip");
                try{
                    try(var stream=Files.newOutputStream(temp)){new WorkspaceArchive(home,home,cache,prefs()).withCollages(storage==null?home:storage.collageParent()).save(stream,m.arguments());}
                    Files.move(temp,file.toPath(),StandardCopyOption.REPLACE_EXISTING,StandardCopyOption.ATOMIC_MOVE);
                }finally{Files.deleteIfExists(temp);}
                return true;
            }
            case "workspaceRestore":{
                File file=selectedFile(m);
                DesktopStorage.validateArchivePaths(home.toPath(),m.arguments(),false);
                try(var in=Files.newInputStream(file.toPath())){new WorkspaceArchive(home,home,cache,prefs()).withCollages(storage==null?home:storage.collageParent()).restore(in,m.arguments());}
                privatePlus=PlusPack.load(home);resetTables();return true;
            }
            case "exportCalibrationLut":{
                byte[] bytes=CameraLut.encode(calibrationProfile((String)m.arguments));
                File file=selectedFile(m);
                write(file,bytes);return true;
            }
            case "importLook":{
                File f=selectedFile(m);
                // Bound the actual read, not only its initial file size. An
                // externally launched document may change between checks.
                try(var input=Files.newInputStream(f.toPath())){
                    byte[] bytes=input.readNBytes(32769);
                    if(bytes.length>32768)throw new IllegalArgumentException("Look is too large");
                    return StandardCharsets.UTF_8.newDecoder().decode(java.nio.ByteBuffer.wrap(bytes)).toString();
                }
            }
            case "exportDiagnostics":{
                File dest=selectedFile(m);
                if(!dest.getName().toLowerCase(Locale.ROOT).endsWith(".txt")||
                        !(m.arguments instanceof String report)||report.length()>32768)
                    throw new IOException("Expected a diagnostic text file");
                write(dest,report.getBytes(StandardCharsets.UTF_8));return true;
            }
            case "exportLook":{
                File f=selectedFile(m);
                write(f,((String)m.arguments).getBytes(StandardCharsets.UTF_8));return true;
            }
            case "importPlus":{
                File f=selectedFile(m);
                try(var input=Files.newInputStream(f.toPath())){return changePlus(input,false);}
            }
            case "photos":{
                boolean multiple=Boolean.TRUE.equals(m.arguments);
                return collagePhotos(selectedPaths(m,1,multiple?12:1),multiple);
            }
            case "collageKeep":retainPhotos((List<?>)m.arguments);return true;
            case "collageCrop":return readCrop(m);
            case "design":{
                byte[] data=m.arguments();Bitmap b=BitmapFactory.decodeByteArray(data,0,data.length);
                if(b==null||b.getWidth()!=1200||b.getHeight()!=1600)throw new IllegalArgumentException("Invalid collage");
                replaceSource(b);return true;
            }
            default:throw new UnsupportedOperationException("Not available on Windows: "+m.method);
        }
    }
    // The boolean specifies the picker mode, not a reset of the collage.
    // Flutter owns the draft and sends collageKeep only after it accepts
    // all new previews. Retain existing IDs through replacement and batch
    // failures, exactly like Android's collagePhotos implementation.
    private List<Object> collagePhotos(File[] picked,boolean multiple)throws IOException{
        if(picked==null||picked.length==0)return null;
        if(!multiple&&picked.length!=1)throw new IllegalArgumentException("Choose one photo");
        if(picked.length>12)throw new IllegalArgumentException("Choose up to 12 photos");
        List<Object> result=new ArrayList<>();
        Map<Integer,File> prepared=new HashMap<>();
        try{
        for(File path:picked){
            Bitmap b=load(path);int id=++nextPhoto;
            double ratio=Math.min(1,640.0/Math.max(b.getWidth(),b.getHeight()));
            Bitmap small=Bitmap.createScaledBitmap(b,Math.max(1,(int)(b.getWidth()*ratio)),
                Math.max(1,(int)(b.getHeight()*ratio)),true);
            result.add(Map.of("id",id,"w",b.getWidth(),"h",b.getHeight(),"png",bitmapPng(small)));
            File staged=File.createTempFile("collage-input-",".png",cache);
            prepared.put(id,staged);
            try(var stream=new BufferedOutputStream(new FileOutputStream(staged))){
                if(!b.compress(Bitmap.CompressFormat.PNG,100,stream))throw new IOException("Cannot cache photo");
            }
        }
        photos.putAll(prepared);
        return result;
        }catch(IOException|RuntimeException|Error failure){
            for(File file:prepared.values())file.delete();
            throw failure;
        }
    }
    private void zip(File file,List<Map<String,Object>> rows)throws Exception{
        var temp=Files.createTempFile(file.toPath().getParent(),"openreflection-",".zip");
        try{
            try(var out=new java.util.zip.ZipOutputStream(Files.newOutputStream(temp))){
                int n=0;for(var row:rows){out.putNextEntry(new java.util.zip.ZipEntry(String.format(Locale.ROOT,"Photo-%03d.png",++n)));out.write(png(libraryRaw(row),false));out.closeEntry();}
            }
            Files.move(temp,file.toPath(),StandardCopyOption.REPLACE_EXISTING,StandardCopyOption.ATOMIC_MOVE);
        }finally{Files.deleteIfExists(temp);}
    }
    // Rendezvous verifies the actual independent range partition count, not
    // merely the settings readback. Nested work is serial and joins normally.
    private static void verifyCpuRanges(int threads)throws Exception{
        verifyCpuRanges(threads,1920000);
        verifyCpuRanges(Math.min(threads,4),480000);
    }
    private static void verifyCpuRanges(int threads,long work)throws Exception{
        var entered=new CountDownLatch(threads);
        var seen=ConcurrentHashMap.<Thread>newKeySet();
        int[] visited=new int[16];
        RenderWorkers.ranges(16,work,(start,end)->{
            seen.add(Thread.currentThread());
            entered.countDown();
            try{
                if(!entered.await(10,TimeUnit.SECONDS))throw new AssertionError("CPU range workers did not enter");
            }catch(InterruptedException interrupted){
                Thread.currentThread().interrupt();throw new CancellationException();
            }
            for(int i=start;i<end;i++)visited[i]++;
            RenderWorkers.ranges(2,240000,(nestedStart,nestedEnd)->{
                if(nestedStart!=0||nestedEnd!=2)throw new AssertionError("Nested range oversubscribed");
            });
        });
        if(seen.size()!=threads||Arrays.stream(visited).anyMatch(n->n!=1))
            throw new AssertionError("CPU range concurrency or partition coverage");
    }

    private static void testDesktopRenderStages(){
        // Odd band heights and dark coloured areas crossing every seam.
        int w=1200,h=811;
        int[] source=new int[w*h];
        Random random=new Random(189);
        for(int i=0;i<source.length;i++)source[i]=0xff281418+(random.nextInt()&0x1f1f1f);
        RenderWorkers.desktopBudget(false,1);
        boolean[] expected=SkipperHybrid.shadowInterior(source,w);
        int[] lifted=source.clone();
        SkipperShadowLift.apply(source,lifted,w,100,expected);
        RenderWorkers.desktopBudget(false,0);
        boolean[] actual=SkipperHybrid.shadowInterior(source,w);
        int[] parallel=source.clone();
        SkipperShadowLift.apply(source,parallel,w,100,actual);
        if(!Arrays.equals(actual,expected)||!Arrays.equals(lifted,parallel))
            throw new AssertionError("Desktop shadow band seam");

        int[] pixels={0x00123456,0x7faabbcc,0xff001122,0xffffffff,0x01ff007f,0};
        Bitmap bitmap=Bitmap.createBitmap(pixels,3,2,Bitmap.Config.ARGB_8888);
        int[] copy=new int[6];
        bitmap.getPixels(copy,0,3,0,0,3,2);
        if(!Arrays.equals(copy,pixels))throw new AssertionError("Straight ARGB transfer");
        bitmap.setPixels(pixels,1,3,0,0,2,2);
        bitmap.getPixels(copy,0,2,0,0,2,2);
        if(copy[0]!=pixels[1]||copy[1]!=pixels[2]||copy[2]!=pixels[4]||copy[3]!=pixels[5])
            throw new AssertionError("Strided ARGB transfer");
        bitmap.recycle();
    }

    private void testDesktopCpuPreferences()throws Exception{
        var mode=prefs().getString("renderBudget","Balanced");
        if(desktopCpuLimit!=0||desktopCpuEffective!=RenderWorkers.desktopMaximumThreads())
            throw new AssertionError("Initial CPU auto budget");
        try{
            for(int value:new int[]{1,2,3,4,0}){
                var status=(Map<?,?>)action(new MethodCall("saveDesktopCpuBudget",value));
                int maximum=RenderWorkers.desktopMaximumThreads();
                int expected=value==0?maximum:Math.min(value,maximum);
                if(!Integer.valueOf(value).equals(status.get("limit"))||
                   !Integer.valueOf(expected).equals(status.get("effective")))
                    throw new AssertionError("CPU preference or hardware bound");
                var settings=(Map<?,?>)action(new MethodCall("settings",null));
                if(!status.equals(settings.get("desktopCpuBudget")))
                    throw new AssertionError("CPU settings readback");
                verifyCpuRanges(expected);
            }
            action(new MethodCall("saveDesktopCpuBudget",3));
            for(Object invalid:List.of(-1,5,100,2.5,"2")){
                try{
                    action(new MethodCall("saveDesktopCpuBudget",invalid));
                    throw new AssertionError("Invalid CPU limit accepted");
                }catch(IllegalArgumentException expected){/* preserve cap */}
            }
            if(desktopCpuLimit!=3||!Files.readString(desktopCpuFile().toPath()).equals("3"))
                throw new AssertionError("Invalid CPU limit replaced preference");
            action(new MethodCall("setRenderBudget","Power saving"));
            if(desktopCpuEffective!=Math.min(2,RenderWorkers.desktopMaximumThreads()))
                throw new AssertionError("Power saving CPU cap");
            verifyCpuRanges(desktopCpuEffective);
            action(new MethodCall("saveDesktopCpuBudget",1));
            verifyCpuRanges(1);
            action(new MethodCall("setRenderBudget","Performance"));
            verifyCpuRanges(1);
            action(new MethodCall("saveDesktopCpuBudget",3));
            var fresh=new DesktopHost(home);
            try{
                if(fresh.desktopCpuLimit!=3||fresh.desktopCpuEffective!=Math.min(3,RenderWorkers.desktopMaximumThreads()))
                    throw new AssertionError("Startup CPU preference");
                verifyCpuRanges(fresh.desktopCpuEffective);
            }finally{fresh.worker.shutdownNow();}
            write(desktopCpuFile(),"broken".getBytes(StandardCharsets.UTF_8));
            var malformed=new DesktopHost(home);
            try{
                if(malformed.desktopCpuLimit!=0||malformed.desktopCpuEffective!=RenderWorkers.desktopMaximumThreads())
                    throw new AssertionError("Malformed CPU preference fallback");
            }finally{malformed.worker.shutdownNow();}
            FrameTools.superseded.set(()->true);
            try{
                RenderWorkers.ranges(16,240000,(start,end)->{throw new AssertionError("Cancelled CPU range ran");});
                throw new AssertionError("Cancelled CPU range completed");
            }catch(CancellationException expected){/* no work started */}
            finally{FrameTools.superseded.remove();}
            verifyCpuRanges(RenderWorkers.desktopMaximumThreads());
        }finally{
            action(new MethodCall("saveDesktopCpuBudget",0));
            action(new MethodCall("setRenderBudget",mode));
        }
    }

    private static void archiveLinkSelfTest(Path base)throws Exception{
        Path fixture=Files.createTempDirectory(base,"workspace-archive-link-"),
            outside=Files.createDirectory(fixture.resolve("outside")),root=fixture.resolve("workspace");
        var host=new DesktopHost(root.toFile());
        Path link=root.resolve("projects"),archive=fixture.resolve("fixture.zip"),export=fixture.resolve("export.zip");
        // All paths are disposable, including the deliberately linked target.
        // A directory junction supplies the Windows fixture if symlinks need
        // developer-mode privileges on the hosted runner.
        try{
            Files.createSymbolicLink(link,outside.toAbsolutePath());
        }catch(IOException|UnsupportedOperationException unavailable){
            if(!System.getProperty("os.name","").startsWith("Windows"))throw unavailable;
            Process junction=new ProcessBuilder("cmd.exe","/c","mklink","/J",link.toString(),outside.toString())
                .redirectErrorStream(true).start();
            junction.getInputStream().readAllBytes();
            if(junction.waitFor()!=0)throw new IOException("Could not create archive test junction",unavailable);
        }
        try{
            Path existing=outside.resolve("1234567890123.png"),incoming=outside.resolve("1234567890124.png");
            byte[] sentinel={12,34,56};
            Files.write(existing,sentinel);Files.write(export,sentinel);
            try(var zip=new java.util.zip.ZipOutputStream(Files.newOutputStream(archive))){
                for(String name:List.of("settings/data.json","projects/1234567890124.png",
                                        "projects/1234567890124.json","OpenReflection-v1")){
                    zip.putNextEntry(new java.util.zip.ZipEntry(name));
                    if(name.equals("settings/data.json"))zip.write("{}".getBytes(StandardCharsets.UTF_8));
                    else if(name.endsWith(".json"))zip.write("{\"edit\":{}}".getBytes(StandardCharsets.UTF_8));
                    else if(name.endsWith(".png"))zip.write(bitmapPng(Bitmap.createBitmap(2,2,Bitmap.Config.ARGB_8888)));
                    zip.closeEntry();
                }
            }
            if(!Files.isSameFile(link, outside))throw new AssertionError("Archive test link not connected");
            try{
                host.action(new MethodCall("workspaceRestore",List.of("projects"),List.of(archive.toString())));
                throw new AssertionError("Archive restore followed a linked project folder");
            }catch(IOException expected){}
            if(Files.exists(incoming)||!Arrays.equals(sentinel,Files.readAllBytes(existing)))
                throw new AssertionError("Rejected archive restore modified outside workspace");
            try{
                host.action(new MethodCall("workspaceSave",null,List.of(export.toString())));
                throw new AssertionError("Archive backup followed a linked project folder");
            }catch(IOException expected){}
            if(!Arrays.equals(sentinel,Files.readAllBytes(export)))
                throw new AssertionError("Rejected archive backup replaced prior file");
            // A media link unrelated to the explicitly selected restore group
            // must not prevent restoring settings alone.
            if(!Boolean.TRUE.equals(host.action(new MethodCall("workspaceRestore",List.of("settings"),List.of(archive.toString())))))
                throw new AssertionError("Independent settings-only restore blocked");
        }finally{Files.delete(link);host.shutdownWorker();}
        System.out.println("Windows workspace archive: linked media backup/restore rejected, settings-only restore preserved");
    }

    private static void acceptedTapHistorySelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"tap-history-");
        var host=new DesktopHost(root.toFile());
        var entered=new CountDownLatch(1);
        var release=new CountDownLatch(1);
        Thread tapThread=null;
        try{
            host.prefs().edit().putInt("sentLimit",1).commit();
            byte[] exported=Studio.chart(),accepted=exported.clone();
            accepted[0]=(byte)(Photo.codes[1]*17);
            if(Arrays.equals(exported,accepted))throw new AssertionError("Distinct tap fixture");
            var earlier=host.worker.submit(()->{
                entered.countDown();
                if(!release.await(10,TimeUnit.SECONDS))throw new AssertionError("History gate timeout");
                host.library().record(false,exported,new JSONObject().put("frame","file"));
                return null;
            });
            if(!entered.await(10,TimeUnit.SECONDS))throw new AssertionError("History worker did not reach gate");
            var callback=new FutureTask<Void>(()->{
                host.acceptedTap("{\"project\":\"123456789012\"}").record(accepted);
                return null;
            });
            tapThread=new Thread(callback,"TapHistorySelfTest");
            tapThread.start();
            long deadline=System.nanoTime()+TimeUnit.SECONDS.toNanos(10);
            while(!callback.isDone()&&tapThread.getState()!=Thread.State.WAITING&&System.nanoTime()<deadline)
                Thread.sleep(1);
            if(callback.isDone()||tapThread.getState()!=Thread.State.WAITING||host.library().list(false).length!=0)
                throw new AssertionError("Accepted tap bypassed the occupied studio worker");
            release.countDown();
            earlier.get(10,TimeUnit.SECONDS);
            callback.get(10,TimeUnit.SECONDS);
            File[] sent=host.library().list(false);
            if(sent.length!=1||!Arrays.equals(accepted,Studio.read(sent[0])))
                throw new AssertionError("Accepted tap must retain the latest immutable artwork");
            JSONObject metadata=LibraryStore.read(LibraryStore.meta(sent[0]));
            if(!"skipper".equals(metadata.optString("frame"))||!"123456789012".equals(metadata.optString("project")))
                throw new AssertionError("Accepted tap lost its captured edit identity");
            host.prefs().edit().putBoolean("keep",false).commit();
            host.acceptedTap("{}").record(exported);
            if(host.library().list(false).length!=1||!Arrays.equals(accepted,Studio.read(sent[0])))
                throw new AssertionError("Disabled Sent history must not record the next tap");
            System.out.println("Windows tap history: accepted frame recorded after queued library work; history limit and opt-out preserved");
        }finally{
            release.countDown();
            if(tapThread!=null)tapThread.join(10000);
            host.worker.submit(()->{}).get(10,TimeUnit.SECONDS);
            host.shutdownWorker();
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }

    private static void damagedHistorySelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"damaged-history-");
        try{
            var store=new LibraryStore(root.toFile(),new SharedPreferences(root.resolve("preferences.json").toFile()));
            byte[] first=Studio.chart(), second=first.clone();
            second[0]=(byte)(Photo.codes[1]*17);
            if(Arrays.equals(first,second))throw new AssertionError("Distinct history fixtures");
            String original=store.record(false,first,new JSONObject());
            File older=store.image(false,original),sidecar=LibraryStore.meta(older);
            byte[] damaged="{broken metadata".getBytes(StandardCharsets.UTF_8);
            Files.write(sidecar.toPath(),damaged);
            String same=store.record(false,first,new JSONObject());
            String different=store.record(false,second,new JSONObject());
            if(store.list(false).length!=3||
                !Arrays.equals(first,Studio.read(older))||
                !Arrays.equals(first,Studio.read(store.image(false,same)))||
                !Arrays.equals(second,Studio.read(store.image(false,different)))||
                !Arrays.equals(damaged,Files.readAllBytes(sidecar.toPath())))
                throw new AssertionError("Damaged history prevented independent delivery records");
            if(!LibraryStore.read(LibraryStore.meta(store.image(false,same))).has("hash")||
                !LibraryStore.read(LibraryStore.meta(store.image(false,different))).has("hash"))
                throw new AssertionError("New history metadata was not saved");
            System.out.println("Windows history: damaged metadata does not prevent subsequent records; exact pixels and damaged sidecar preserved");
            // A favorite's content-addressed filename can still match even
            // when its packed pixels fail the CRC check. The approved raw
            // image remains sufficient for a new independent Sent record.
            byte[] third=first.clone();third[0]=(byte)(Photo.codes[2]*17);
            if(Arrays.equals(third,first)||Arrays.equals(third,second))throw new AssertionError("Distinct favorite fixture");
            String favoriteId=store.record(true,third,new JSONObject());
            File favorite=store.image(true,favoriteId),favoriteMeta=LibraryStore.meta(favorite);
            byte[] originalMeta=Files.readAllBytes(favoriteMeta.toPath());
            byte[] corruptPixels=Files.readAllBytes(favorite.toPath());corruptPixels[0]^=1;
            Files.write(favorite.toPath(),corruptPixels);
            String fresh=store.record(false,third,new JSONObject());
            String repeat=store.record(false,third,new JSONObject());
            if(store.list(false).length!=5||!Arrays.equals(third,Studio.read(store.image(false,fresh)))||
                !Arrays.equals(third,Studio.read(store.image(false,repeat)))||
                !Arrays.equals(corruptPixels,Files.readAllBytes(favorite.toPath()))||
                !Arrays.equals(originalMeta,Files.readAllBytes(favoriteMeta.toPath())))
                throw new AssertionError("Damaged matching favorite prevented new history or was overwritten");
            System.out.println("Windows history: damaged matching favorite cannot block new and repeated deliveries; original favorite preserved");
        }finally{
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }
    private static void damagedFavoriteRecoverySelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"damaged-favorite-");
        try{
            var store=new LibraryStore(root.toFile(),new SharedPreferences(root.resolve("preferences.json").toFile()));
            String project="1234567890123456";
            new Projects(root.toFile()).save(project,Bitmap.createBitmap(2,2,Bitmap.Config.ARGB_8888),"{}",null);
            byte[] first=Studio.chart(),second=first.clone();
            second[0]=(byte)(Photo.codes[1]*17);
            JSONObject details=new JSONObject().put("project",project);
            String a=store.record(true,first,details),b=store.record(true,second,details);
            File damagedFile=store.image(true,b),sidecar=LibraryStore.meta(damagedFile);
            byte[] original=Files.readAllBytes(sidecar.toPath()),damaged="{broken metadata".getBytes(StandardCharsets.UTF_8);
            Files.write(sidecar.toPath(),damaged);
            // An unknown association must never remove protection from a project.
            String aToken=store.trash("favorite",a);
            if(store.image(true,a).exists()||!store.tags().getJSONObject(project).optBoolean("star"))
                throw new AssertionError("Damaged peer caused incorrect favorite trash or removed project protection");
            store.restore(aToken,false);
            if(!Arrays.equals(first,Studio.read(store.image(true,a))))throw new AssertionError("Valid favorite restore");
            String bToken=store.trash("favorite",b);
            if(damagedFile.exists()||sidecar.exists())throw new AssertionError("Damaged favorite remained active");
            store.restore(bToken,false);
            if(!Arrays.equals(second,Studio.read(damagedFile))||
                !Arrays.equals(damaged,Files.readAllBytes(sidecar.toPath()))||
                store.deleted(false).length()!=0||!store.tags().getJSONObject(project).optBoolean("star"))
                throw new AssertionError("Damaged favorite recovery lost data or protection");
            Files.write(sidecar.toPath(),original);
            store.trash("favorite",a);store.trash("favorite",b);
            if(store.tags().getJSONObject(project).optBoolean("star"))
                throw new AssertionError("Last known favorite no longer clears project protection");
            System.out.println("Windows favorite recovery: damaged metadata survives trash and restore; uncertain project protection retained");
        }finally{
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }
    private static void malformedPhotoIndexSelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"malformed-photo-index-");
        try{
            var store=new LibraryStore(root.toFile(),new SharedPreferences(root.resolve("preferences.json").toFile()));
            byte[] raw=Studio.chart();
            String valid=store.record(false,raw,new JSONObject().put("frame","file").put("album","Test"));
            var damaged=new LinkedHashMap<String,byte[]>();
            for(int variant=0;variant<7;variant++){
                String id=store.record(false,raw,new JSONObject());
                File sidecar=LibraryStore.meta(store.image(false,id));
                JSONObject info=LibraryStore.read(sidecar);
                switch(variant){
                    case 0:info.put("date","unknown");break;
                    case 1:info.put("date",8640000000000001L);break;
                    case 2:info.remove("date");break;
                    case 3:info.put("date",1.25);break;
                    case 4:info.put("frame",8);break;
                    case 5:info.put("hash",new JSONArray().put("not a hash"));break;
                    case 6:info.put("album",new JSONObject().put("invalid",true));break;
                }
                byte[] data=info.toString().getBytes(StandardCharsets.UTF_8);
                Files.write(sidecar.toPath(),data);damaged.put(id,data);
            }
            JSONArray rows=new JSONObject(store.index()).getJSONArray("photos");
            if(rows.length()!=8)throw new AssertionError("Malformed sidecar hid active artwork");
            for(int i=0;i<rows.length();i++){
                JSONObject row=rows.getJSONObject(i);
                String id=row.getString("id");
                Object date=row.get("date");
                if(!(date instanceof Integer||date instanceof Long)||row.getLong("date")<0||
                    row.getLong("date")>8640000000000000L)throw new AssertionError("Invalid Library index date");
                File image=store.image(false,id);
                if(!Arrays.equals(raw,Studio.read(image)))throw new AssertionError("Index altered packed artwork");
                if(damaged.containsKey(id)){
                    if(row.has("hash")||row.has("album")||row.has("frame")||
                        row.getLong("date")!=image.lastModified()||
                        !Arrays.equals(damaged.get(id),Files.readAllBytes(LibraryStore.meta(image).toPath())))
                        throw new AssertionError("Malformed sidecar leaked into index or was rewritten");
                }else if(!id.equals(valid)||!"file".equals(row.getString("frame"))||
                    !"Test".equals(row.getString("album"))||!row.has("hash"))
                    throw new AssertionError("Valid photo metadata changed");
            }
            // An invalid project field is unknown, and must not throw after
            // a favourite has already moved into or out of recovery.
            String favorite=store.record(true,raw,new JSONObject());
            File sidecar=LibraryStore.meta(store.image(true,favorite));
            byte[] invalidProject=LibraryStore.read(sidecar).put("project",12345).toString().getBytes(StandardCharsets.UTF_8);
            Files.write(sidecar.toPath(),invalidProject);
            String token=store.trash("favorite",favorite);
            store.restore(token,false);
            if(!Arrays.equals(invalidProject,Files.readAllBytes(sidecar.toPath()))||
                !Arrays.equals(raw,Studio.read(store.image(true,favorite))))
                throw new AssertionError("Malformed project association was not recovered intact");
            System.out.println("Windows Library: malformed typed metadata retained without hiding valid photos or interrupting recovery");
        }finally{
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }
    private static void damagedTrashManifestSelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"damaged-trash-");
        try{
            var store=new LibraryStore(root.toFile(),new SharedPreferences(root.resolve("preferences.json").toFile()));
            byte[] raw=Studio.chart();
            String badId=store.record(false,raw,new JSONObject()),bad=store.trash("sent",badId);
            String badOldId=store.record(false,raw,new JSONObject()),badOld=store.trash("sent",badOldId);
            String validId=store.record(false,raw,new JSONObject()),valid=store.trash("sent",validId);
            String expiredId=store.record(false,raw,new JSONObject()),expired=store.trash("sent",expiredId);
            String active=store.record(false,raw,new JSONObject());
            Path bin=root.resolve("recently-deleted"),badManifest=bin.resolve(bad).resolve("manifest"),
                oldManifest=bin.resolve(badOld).resolve("manifest"),expiredManifest=bin.resolve(expired).resolve("manifest");
            byte[] malformed="{broken manifest".getBytes(StandardCharsets.UTF_8);
            Files.write(badManifest,malformed);
            long old=System.currentTimeMillis()-8L*86400000;
            // Syntactically valid but missing the record kind: its apparent
            // age must never authorize automatic permanent deletion.
            byte[] invalidOld=new JSONObject().put("id",badOldId).put("date",old).toString().getBytes(StandardCharsets.UTF_8);
            Files.write(oldManifest,invalidOld);
            LibraryStore.write(expiredManifest.toFile(),LibraryStore.read(expiredManifest.toFile()).put("date",old));
            JSONObject indexed=new JSONObject(store.index());
            JSONArray trash=indexed.getJSONArray("trash"),photos=indexed.getJSONArray("photos");
            if(trash.length()!=1||!valid.equals(trash.getJSONObject(0).getString("token"))||
                photos.length()!=1||!active.equals(photos.getJSONObject(0).getString("id"))||
                Files.exists(bin.resolve(expired))||!Arrays.equals(malformed,Files.readAllBytes(badManifest))||
                !Arrays.equals(invalidOld,Files.readAllBytes(oldManifest))||
                !Arrays.equals(raw,Studio.read(bin.resolve(bad).resolve(badId).toFile()))||
                !Arrays.equals(raw,Studio.read(bin.resolve(badOld).resolve(badOldId).toFile())))
                throw new AssertionError("Damaged trash manifest blocked Library or lost recovery data");
            store.restore(valid,false);
            if(!Arrays.equals(raw,Studio.read(store.image(false,validId)))||store.deleted(false).length()!=0)
                throw new AssertionError("Valid restore after damaged trash index");
            System.out.println("Windows trash: malformed manifests retained, valid Library/restore and expiry preserved");
        }finally{
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }
    private void testStartupPreferences()throws Exception{
        Path source=Files.createTempDirectory(home.toPath(),"startup-settings-");
        var host=new DesktopHost(source.toFile());
        try{
            var fresh=(Map<?,?>)host.action(new MethodCall("settings",null));
            if(!DerivedTableBank.REFINED.equals(fresh.get("derivativeBasePreference"))||
                !DerivedTableBank.REFINED.equals(fresh.get("derivativeBase"))||
                !Boolean.TRUE.equals(fresh.get("startupAnimation"))||
                !Boolean.TRUE.equals(host.action(new MethodCall("claimLaunchAnimation",null))))
                throw new AssertionError("Default derivative and startup preferences");
            if(!Boolean.TRUE.equals(host.action(new MethodCall("setDerivativeBase",DerivedTableBank.AUTOMATIC)))||
                !Boolean.TRUE.equals(host.action(new MethodCall("setting",Map.of("key","startupAnimation","value",false)))))
                throw new AssertionError("Preference save");
            var reopened=new DesktopHost(source.toFile());
            try{
                var saved=(Map<?,?>)reopened.action(new MethodCall("settings",null));
                if(!DerivedTableBank.AUTOMATIC.equals(saved.get("derivativeBasePreference"))||
                    !Skipper.NAME.equals(saved.get("derivativeBase"))||
                    !Boolean.FALSE.equals(saved.get("startupAnimation"))||
                    !Boolean.FALSE.equals(reopened.action(new MethodCall("claimLaunchAnimation",null)))||
                    !fresh.get("animationMode").equals(saved.get("animationMode")))
                    throw new AssertionError("Explicit choices retained after restart");
                var archive=new ByteArrayOutputStream();
                new WorkspaceArchive(reopened.home,reopened.home,reopened.cache,reopened.prefs()).save(archive);
                var restored=new DesktopHost(Files.createTempDirectory(home.toPath(),"startup-restore-").toFile());
                try{
                    new WorkspaceArchive(restored.home,restored.home,restored.cache,restored.prefs())
                        .restore(new ByteArrayInputStream(archive.toByteArray()),List.of("settings"));
                    if(!Boolean.FALSE.equals(restored.action(new MethodCall("claimLaunchAnimation",null))))
                        throw new AssertionError("Startup preference archive round trip");
                }finally{restored.shutdownWorker();}
                if(!Boolean.TRUE.equals(reopened.action(new MethodCall("setting",Map.of("key","startupAnimation","value",true))))||
                    !Boolean.TRUE.equals(reopened.action(new MethodCall("claimLaunchAnimation",null))))
                    throw new AssertionError("Startup animation re-enabled");
            }finally{reopened.shutdownWorker();}
        }finally{host.shutdownWorker();}
    }
    private void testFastBluetoothPreference()throws Exception{
        Path root=Files.createTempDirectory(home.toPath(),"fast-bluetooth-settings-");
        var host=new DesktopHost(root.toFile());
        try{
            var fresh=(Map<?,?>)host.action(new MethodCall("settings",null));
            if(!Boolean.FALSE.equals(fresh.get("adaptiveBle")) ||
                !Boolean.TRUE.equals(host.action(new MethodCall("setting",Map.of("key","adaptiveBle","value",true)))))
                throw new AssertionError("Adaptive pacing must be opt-in");
            if(!Boolean.FALSE.equals(fresh.get("fast"))||host.prefs().contains("fast"))
                throw new AssertionError("Fast Bluetooth must default to reliable writes");
            if(!Boolean.TRUE.equals(host.action(new MethodCall("setting",Map.of("key","fast","value",true)))))
                throw new AssertionError("Fast Bluetooth preference save");
            var reopened=new DesktopHost(root.toFile());
            try{
                if(!Boolean.TRUE.equals(((Map<?,?>)reopened.action(new MethodCall("settings",null))).get("fast")))
                    throw new AssertionError("Fast Bluetooth enable did not survive restart");
                if(!Boolean.TRUE.equals(((Map<?,?>)reopened.action(new MethodCall("settings",null))).get("adaptiveBle")))
                    throw new AssertionError("Adaptive pacing did not survive restart");
                if(!Boolean.TRUE.equals(reopened.action(new MethodCall("setting",Map.of("key","fast","value",false)))))
                    throw new AssertionError("Fast Bluetooth preference disable");
            }finally{reopened.shutdownWorker();}
            var disabled=new DesktopHost(root.toFile());
            try{
                if(!Boolean.FALSE.equals(((Map<?,?>)disabled.action(new MethodCall("settings",null))).get("fast")))
                    throw new AssertionError("Reliable mode did not survive restart");
            }finally{disabled.shutdownWorker();}
        }finally{host.shutdownWorker();}
    }
    private void selfTest()throws Exception{
        testStartupPreferences();
        testFastBluetoothPreference();
        malformedPhotoIndexSelfTest(home.toPath());
        damagedTrashManifestSelfTest(home.toPath());
        damagedFavoriteRecoverySelfTest(home.toPath());
        acceptedTapHistorySelfTest(home.toPath());
        damagedHistorySelfTest(home.toPath());
        android.util.WorkspaceJournal.selfTest(home.toPath());
        WindowsTap.selfTest();
        LibrarySyncCheck.run();
        DesktopStorage.selfTest(home.toPath());
        archiveLinkSelfTest(home.toPath());
        Path seed=Files.createTempDirectory(home.toPath(),"appearance-");
        Path root=seed.resolve("OpenReflection");
        for(int pass=0;pass<3;pass++){
            try(var store=DesktopStorage.open(root,seed)){
                var host=new DesktopHost(store.home.toFile(),store.cache.toFile(),store);
                try{
                    String data=(String)host.action(new MethodCall("desktopVisual",null));
                    if(pass==2){
                        if(data!=null)throw new AssertionError("Existing workspace must retain shared appearance");
                    }else if(!"Fluent System".equals(new JSONObject(data).getString("style"))){
                        throw new AssertionError("New workspace must persist Fluent System");
                    }
                }finally{host.shutdownWorker();}
            }
            if(pass==1)Files.delete(root.resolve("desktop-visual.json"));
        }
        testDesktopCpuPreferences();
        testDesktopRenderStages();
        DesktopPreviewReply.selfTest(DesktopHost::encode);
        verifyPreviewReplyWire();
        verifyCollageArchive();
        var framed=new ByteArrayInputStream(("{\"method\":\"design\",\"binaryInput\":3}\nA\nB{\"id\":2}\n").getBytes(StandardCharsets.UTF_8));
        if(!Arrays.equals((byte[])decode(readRequest(framed).get("args")),new byte[]{65,10,66})||
            readRequest(framed).getInt("id")!=2||readRequest(framed)!=null)
            throw new AssertionError("Binary command framing");
        DesktopArtworkCache.selfTest();
        for(int type:new int[]{java.awt.image.BufferedImage.TYPE_3BYTE_BGR,java.awt.image.BufferedImage.TYPE_4BYTE_ABGR}){
            var test=new java.awt.image.BufferedImage(127,91,type);
            var random=new Random(22);
            for(int y=0;y<91;y++)for(int x=0;x<127;x++)test.setRGB(x,y,random.nextInt());
            var original=Bitmap.createBitmap(test.getRGB(0,0,127,91,null,0,127),127,91,Bitmap.Config.ARGB_8888);
            for(int size:new int[]{55,127}){
                int height=size==55?43:91;
                if(!Arrays.equals(bitmapPng(Bitmap.createScaledBitmap(original,size,height,true)),
                    bitmapPng(Bitmap.fromDecoded(test,size,height))))throw new AssertionError("Decode pixel parity");
            }
        }
        for(int gib:new int[]{8,64,128,0,32}){
            if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopDiskGiB",gib)))||
                diskBudget()!=gib||artwork.budget()!=gib)throw new AssertionError("Disk budget round trip");
        }
        try{action(new MethodCall("saveDesktopDiskGiB",129));throw new AssertionError("Disk budget accepted");}
        catch(IllegalArgumentException expected){}
        action(new MethodCall("clearDesktopDiskCache",null));
        if(!Integer.valueOf(512).equals(action(new MethodCall("desktopCacheMiB",null))))
            throw new AssertionError("Default desktop cache budget");
        for(int mib:new int[]{256,512,1024,2048,4096,16,32,64,128}){
            if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopCacheMiB",mib)))||
                !Integer.valueOf(mib).equals(action(new MethodCall("desktopCacheMiB",null))))
                throw new AssertionError("Desktop cache budget round trip");
        }
        for(Object invalid:List.of(-1,0,129,32.5,"64")){
            try{
                action(new MethodCall("saveDesktopCacheMiB",invalid));
                throw new AssertionError("Invalid cache budget accepted");
            }catch(IllegalArgumentException expected){/* Preserve valid value. */}
        }
        if(!Integer.valueOf(128).equals(action(new MethodCall("desktopCacheMiB",null))))
            throw new AssertionError("Invalid cache budget replaced preference");
        write(new File(home,"desktop-cache-budget.txt"),"broken".getBytes(StandardCharsets.UTF_8));
        if(!Integer.valueOf(32).equals(action(new MethodCall("desktopCacheMiB",null))))
            throw new AssertionError("Malformed desktop cache budget");
        var visual=new JSONObject().put("style","Fluent System").put("density","Compact").put("systemAccent",true);
        if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopVisual",visual.toString())))
            ||!new JSONObject((String)action(new MethodCall("desktopVisual",null))).similar(visual))
            throw new AssertionError("Desktop appearance round trip");
        for(boolean enabled:new boolean[]{true,false}){
            visual.put("mica",enabled);
            if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopVisual",visual.toString())))||
                !new JSONObject((String)action(new MethodCall("desktopVisual",null))).similar(visual))
                throw new AssertionError("Desktop Mica round trip: "+enabled);
        }
        try{
            var invalidVisual=new JSONObject(visual.toString()).put("mica","true");
            action(new MethodCall("saveDesktopVisual",invalidVisual.toString()));
            throw new AssertionError("Invalid Mica setting accepted");
        }catch(IllegalArgumentException expected){/* Preserve the last valid appearance. */}
        if(!new JSONObject((String)action(new MethodCall("desktopVisual",null))).similar(visual))
            throw new AssertionError("Invalid Mica setting replaced appearance");
        var layout=new JSONObject().put("navigationWidth",220).put("inspectorWidth",400)
            .put("navigationVisible",true).put("inspectorVisible",false).put("filmstripVisible",true);
        layout.put("custom",new JSONObject(layout.toString()));
        layout.put("groups",new JSONObject().put("Profile",false).put("Advanced",true));
        if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopLayout",layout.toString()))))
            throw new AssertionError("Desktop layout save");
        String saved=(String)action(new MethodCall("desktopLayout",null));
        if(!new JSONObject(saved).similar(layout))throw new AssertionError("Desktop layout restore");
        try{
            action(new MethodCall("saveDesktopLayout",layout.put("navigationWidth",1).toString()));
            throw new AssertionError("Invalid desktop layout accepted");
        }catch(IllegalArgumentException expected){/* Preserve last valid layout. */}
        if(!saved.equals(action(new MethodCall("desktopLayout",null))))throw new AssertionError("Invalid layout replaced preferences");
        layout.put("navigationWidth",220).put("filmstripHeight",116);
        action(new MethodCall("saveDesktopLayout",layout.toString()));
        try{
            action(new MethodCall("saveDesktopLayout",layout.put("filmstripHeight",999).toString()));
            throw new AssertionError("Invalid strip height accepted");
        }catch(IllegalArgumentException expected){}
        if(new JSONObject((String)action(new MethodCall("desktopLayout",null))).getInt("filmstripHeight")!=116)
            throw new AssertionError("Invalid strip height replaced the saved size");
        var toolbar=new JSONObject().put("visible",false).put("order",new JSONArray(List.of("grid","open")));
        if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopToolbar",toolbar.toString()))))
            throw new AssertionError("Toolbar preferences save");
        var toolbarHost=new DesktopHost(home);
        try{
            if(!toolbar.similar(new JSONObject((String)toolbarHost.action(new MethodCall("desktopToolbar",null)))))
                throw new AssertionError("Toolbar preferences restart");
            try{
                toolbarHost.action(new MethodCall("saveDesktopToolbar",new JSONObject().put("visible",true)
                    .put("order",new JSONArray(List.of("open","open"))).toString()));
                throw new AssertionError("Duplicate toolbar entries accepted");
            }catch(IllegalArgumentException expected){/* Preserve valid preferences. */}
            if(!toolbar.similar(new JSONObject((String)toolbarHost.action(new MethodCall("desktopToolbar",null)))))
                throw new AssertionError("Invalid toolbar replaced preferences");
        }finally{toolbarHost.worker.shutdownNow();}
        var favourites=new JSONArray(List.of("open","grid","auto"));
        if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopFavouriteCommands",favourites.toString()))))
            throw new AssertionError("Favourite command save");
        var favouriteHost=new DesktopHost(home);
        try{
            if(!favourites.similar(new JSONArray((String)favouriteHost.action(new MethodCall("desktopFavouriteCommands",null)))))
                throw new AssertionError("Favourite commands restart");
            for(var invalid:List.of(new JSONArray(List.of("open","open")),new JSONArray(List.of("favouriteCommands")))){
                try{
                    favouriteHost.action(new MethodCall("saveDesktopFavouriteCommands",invalid.toString()));
                    throw new AssertionError("Invalid favourite commands accepted");
                }catch(IllegalArgumentException expected){/* Preserve existing favourites. */}
            }
            if(!favourites.similar(new JSONArray((String)favouriteHost.action(new MethodCall("desktopFavouriteCommands",null)))))
                throw new AssertionError("Invalid favourite commands replaced preferences");
        }finally{favouriteHost.worker.shutdownNow();}
        var shortcutBindings=new JSONObject().put("open","Ctrl+Shift+O").put("help","Off");
        if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopShortcuts",shortcutBindings.toString()))))
            throw new AssertionError("Desktop shortcut save");
        var shortcutHost=new DesktopHost(home);
        try{
            if(!shortcutBindings.similar(new JSONObject((String)shortcutHost.action(new MethodCall("desktopShortcuts",null)))))
                throw new AssertionError("Desktop shortcut restart");
            try{
                shortcutHost.action(new MethodCall("saveDesktopShortcuts",new JSONObject().put("palette","Off").toString()));
                throw new AssertionError("Reserved palette shortcut accepted");
            }catch(IllegalArgumentException expected){/* Preserve existing bindings. */}
            if(!shortcutBindings.similar(new JSONObject((String)shortcutHost.action(new MethodCall("desktopShortcuts",null)))))
                throw new AssertionError("Invalid shortcut replaced preferences");
        }finally{shortcutHost.worker.shutdownNow();}
        // History is local UI state, read again by a newly created host.
        var recent=new JSONArray(List.of("open","section-Looks","copy"));
        if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopRecentCommands",recent.toString()))))
            throw new AssertionError("Recent command save");
        var reopened=new DesktopHost(home);
        try{
            if(!recent.similar(new JSONArray((String)reopened.action(new MethodCall("desktopRecentCommands",null)))))
                throw new AssertionError("Recent command restart");
            for(String invalid:List.of("[\"open\",\"open\"]","[\"palette\"]","[42]","[\"a\",\"b\",\"c\",\"d\",\"e\",\"f\",\"g\",\"h\",\"i\"]")){
                try{
                    reopened.action(new MethodCall("saveDesktopRecentCommands",invalid));
                    throw new AssertionError("Invalid recent commands accepted");
                }catch(IllegalArgumentException expected){/* Preserve last valid history. */}
            }
            if(!recent.similar(new JSONArray((String)reopened.action(new MethodCall("desktopRecentCommands",null)))))
                throw new AssertionError("Invalid history replaced preferences");
            var archive=new ByteArrayOutputStream();
            new WorkspaceArchive(home,home,cache,prefs()).save(archive);
            try(var zip=new java.util.zip.ZipInputStream(new ByteArrayInputStream(archive.toByteArray()))){
                for(var entry=zip.getNextEntry();entry!=null;entry=zip.getNextEntry())
                    if((entry.getName().contains("desktop-recent-commands")||entry.getName().contains("desktop-shortcuts")||entry.getName().contains("desktop-favourite-commands")||entry.getName().contains("desktop-toolbar")||entry.getName().contains("desktop-cpu-limit")))throw new AssertionError("Local history in archive");
            }
        }finally{reopened.worker.shutdownNow();}
        var slice=new JSONObject((String)action(new MethodCall("desktopLutSlice",Map.of("id",0,"axis",2,"level",127))));
        if(slice.getJSONArray("targets").length()!=81||slice.getJSONArray("targets").getInt(0)!=127||
            slice.getJSONArray("targets").getInt(80)!=0xffff7f||slice.getBoolean("coordinates"))
            throw new AssertionError("LUT identity slice");
        try{
            action(new MethodCall("desktopApplyMeasuredInks",new int[6]));
            throw new AssertionError("Invalid measurement accepted");
        }catch(IllegalArgumentException expected){/* Preserve calibration. */}
        action(new MethodCall("desktopApplyMeasuredInks",Arrays.copyOf(Studio.PAPER,6)));
        if(!prefs().getBoolean("measured",false))throw new AssertionError("Manual calibration not installed");
        action(new MethodCall("apply",false));
        // Explorer document launches use these same bounded native readers.
        File lookFile=new File(home,"look-é-写真.orlook");
        String lookDocument="{\"format\":\"orlook-1\",\"name\":\"Fjell 写真\"}";
        write(lookFile,lookDocument.getBytes(StandardCharsets.UTF_8));
        if(!lookDocument.equals(action(new MethodCall("importLook",null,List.of(lookFile.getAbsolutePath())))))
            throw new AssertionError("Selected look bytes");
        write(lookFile,new byte[32769]);
        try{
            action(new MethodCall("importLook",null,List.of(lookFile.getAbsolutePath())));
            throw new AssertionError("Oversize look accepted");
        }catch(IllegalArgumentException expected){/* Bounded read. */}
        Files.delete(lookFile.toPath());
        File lutFile=new File(home,"table-é-写真.orlut");
        byte[] lutBytes=CameraLut.encode(Arrays.copyOf(Studio.PAPER,6));
        write(lutFile,lutBytes);
        if(!Boolean.TRUE.equals(action(new MethodCall("importPlus",null,List.of(lutFile.getAbsolutePath())))))
            throw new AssertionError("Selected LUT import");
        write(lutFile,Arrays.copyOf(lutBytes,lutBytes.length-1));
        try{
            action(new MethodCall("importPlus",null,List.of(lutFile.getAbsolutePath())));
            throw new AssertionError("Invalid LUT accepted");
        }catch(IOException expected){/* Keep the approved private LUT. */}
        if(!Arrays.equals(lutBytes,Files.readAllBytes(new File(home,PlusPack.NAME).toPath())))
            throw new AssertionError("Failed LUT import changed installed bytes");
        action(new MethodCall("removePlus",null));
        Files.delete(lutFile.toPath());
        Map<?,?> catalog=(Map<?,?>)catalog();
        List<?> profiles=(List<?>)catalog.get("Profile");
        if(!profiles.contains("Skipper Vivid")||!"Skipper".equals(((List<?>)catalog.get("Color")).get(40)))throw new AssertionError("Catalogue");
        int[] p=new int[160*120];
        for(int y=0;y<120;y++)for(int x=0;x<160;x++)p[y*160+x]=0xff000000|(x*255/159)<<16|(y*255/119)<<8|((x+y)*255/278);
        var fixture=Bitmap.createBitmap(p,160,120,Bitmap.Config.ARGB_8888);
        Bitmap oriented=JpegOrientation.apply(fixture,6);
        int[] corner=new int[1];oriented.getPixels(corner,0,1,119,0,1,1);
        if(oriented.getWidth()!=120||oriented.getHeight()!=160||corner[0]!=p[0])throw new AssertionError("EXIF rotation");
        var input=new File(home,"photo-é-写真.png");write(input,bitmapPng(fixture));
        if(!Boolean.TRUE.equals(action(new MethodCall("pick",null,List.of(input.getAbsolutePath()))))||source==null)
            throw new AssertionError("Selected photo import");
        if(!Boolean.TRUE.equals(action(new MethodCall("pickClipboard",bitmapPng(fixture))))||
            source.getWidth()!=160||source.getHeight()!=120)
            throw new AssertionError("Clipboard photo import");
        Bitmap imported=source;
        try{
            action(new MethodCall("pickClipboard",new byte[]{1,2,3}));
            throw new AssertionError("Invalid clipboard photo accepted");
        }catch(IOException expected){/* Preserve existing source. */}
        if(source!=imported)throw new AssertionError("Failed clipboard import changed source");
        try{
            action(new MethodCall("pick",null));
            throw new AssertionError("Missing picker paths did not fail");
        }catch(IOException expected){/* A headless worker must not open another dialog. */}
        try{
            action(new MethodCall("pick",null,List.of(new File(home,"missing.png").getAbsolutePath())));
            throw new AssertionError("Missing photo was imported");
        }catch(IOException expected){/* Existing photo must survive failed import. */}
        if(source!=imported)throw new AssertionError("Failed import changed existing source");
        Map<String,Object> recipe=new HashMap<>();
        for(String key:new String[]{"Profile","Dither","Texture","Filter","light","distanceSim","rotation","flip","fill","x","y","paper","Brightness","Sharpness","Clarity","Border","Exposure","S-curve","Lab range","Text protection","PC-98"})recipe.put(key,0);
        for(String key:Colour.bands)recipe.put(key,0);
        recipe.put("Profile",profiles.indexOf("Skipper Refined"));recipe.put("Color",42);recipe.put("zoom",1);recipe.put("Saturation",105);recipe.put("Contrast",102);recipe.put("Strength",100);
        recipe.put("Texture mix",55);recipe.put("Pattern size",16);recipe.put("Lanczos3",1);recipe.put("Edges",-1);recipe.put("Pixel size",4);
        // Exercise the exact geometry used by comparison, including the mat.
        recipe.put("rotation",90);recipe.put("flip",1);recipe.put("fill",1);
        recipe.put("x",-30);recipe.put("y",20);recipe.put("zoom",1.2);recipe.put("Border",10);
        Map<?,?> rendered=(Map<?,?>)action(new MethodCall("render",recipe));
        if(rendered==null||((byte[])rendered.get("bytes")).length<100||approved.length!=Studio.SIZE)throw new AssertionError("Rendered preview");
        byte[] raw=approved.clone();
        // Force a fresh native render at each limit, not a cache hit. Keep
        // this same source/recipe and compare the actual approved wire bytes.
        // Log timings for this desktop CI JVM as diagnostics, not thresholds.
        String recoveryId="1234567890123456";
        action(new MethodCall("checkpointImport",Map.of("epoch",sourceEpoch,"id",recoveryId)));
        action(new MethodCall("recoverImport",recoveryId));
        if(source.getWidth()!=160||source.getHeight()!=120)throw new AssertionError("Import recovery");
        Files.deleteIfExists(importCheckpoint(recoveryId).toPath());
        for(int cpu:new int[]{1,2,4,0}){
            action(new MethodCall("saveDesktopCpuBudget",cpu));
            action(new MethodCall("pickClipboard",bitmapPng(fixture)));
            long started=System.nanoTime();
            rendered=(Map<?,?>)action(new MethodCall("render",recipe));
            long milliseconds=(System.nanoTime()-started)/1000000;
            if(rendered==null||!Arrays.equals(raw,approved))
                throw new AssertionError("CPU cap changed approved packed raster");
            System.out.println("Desktop CPU proof cap "+desktopCpuEffective+" (requested "+cpu+"): "+milliseconds+" ms; exact packed parity");
        }
        int[] counts=(int[])action(new MethodCall("desktopPigmentCounts",null));
        int[] referenceCounts=new int[6];
        for(int colour:Studio.preview(raw,Photo.palette))
            for(int i=0;i<Photo.palette.length;i++)if(colour==Photo.palette[i])referenceCounts[i]++;
        if(!Arrays.equals(counts,referenceCounts)||Arrays.stream(counts).sum()!=Photo.W*Photo.H||
            !Arrays.equals(approved,raw))throw new AssertionError("Approved pigment counts");
        byte[] known=new byte[Studio.SIZE];
        for(int i=0;i<known.length;i++)known[i]=(byte)(i%3==0?0x01:i%3==1?0x23:0x56);
        for(int n:proofPigmentCounts(known))if(n!=320000)throw new AssertionError("Wire nibble order");
        byte[] indices=proofPigmentIndices(known);
        for(int i=0;i<indices.length;i++)if(indices[i]!=i%6)throw new AssertionError("Pigment index order");
        byte[] inspected=(byte[])action(new MethodCall("desktopPigmentIndices",null));
        int[] inspectedCounts=new int[6];
        for(byte index:inspected)inspectedCounts[index]++;
        if(!Arrays.equals(inspectedCounts,counts)||!Arrays.equals(approved,raw))
            throw new AssertionError("Approved pigment visibility snapshot");
        inspected[0]=(byte)((inspected[0]+1)%6);
        if(!Arrays.equals(approved,raw))throw new AssertionError("Pigment indices alias approved raster");
        known[0]=(byte)0x04;
        try{proofPigmentIndices(known);throw new AssertionError("Unknown pigment index accepted");}
        catch(IllegalStateException expected){/* reject unknown wire symbols */}
        try{proofPigmentCounts(known);throw new AssertionError("Unknown pigment accepted");}
        catch(IllegalStateException expected){/* reject unknown wire symbols */}

        // Crop inspection must be a full-size pre-adjustment proof and
        // must not mutate either the approved pigment raster or resize cache.
        int[] geometry=resized().clone();
        for(String operation:List.of("desktopAdjustedCrop","desktopOutputProof")){
            byte[] proof=(byte[])action(new MethodCall(operation,null));
            Bitmap check=BitmapFactory.decodeByteArray(proof,0,proof.length);
            if(check==null||check.getWidth()!=Photo.W||check.getHeight()!=Photo.H)
                throw new AssertionError(operation+" dimensions");
            check.recycle();
        }
        byte[] originalPng=(byte[])action(new MethodCall("desktopOriginalCrop",null));
        Bitmap originalCrop=BitmapFactory.decodeByteArray(originalPng,0,originalPng.length);
        if(originalCrop==null||originalCrop.getWidth()!=Photo.W||originalCrop.getHeight()!=Photo.H)
            throw new AssertionError("Original comparison dimensions");
        int[] originalPixels=new int[Photo.W*Photo.H];
        originalCrop.getPixels(originalPixels,0,Photo.W,0,0,Photo.W,Photo.H);
        for(int y=0;y<Photo.H;y++)for(int x=0;x<Photo.W;x++){
            int i=y*Photo.W+x;
            boolean mat=x<20||x>=Photo.W-20||y<20||y>=Photo.H-20;
            if(originalPixels[i]!=(mat?Color.WHITE:geometry[i]))
                throw new AssertionError("Original comparison crop parity");
        }
        if(!Arrays.equals(resized(),geometry)||!Arrays.equals(approved,raw))
            throw new AssertionError("Original comparison mutated approved pixels");
        originalCrop.recycle();
        var dest=new File(home,"export-é-写真.png");
        if(!Boolean.TRUE.equals(action(new MethodCall("export",false,List.of(dest.getAbsolutePath())))))
            throw new AssertionError("Selected file export");
        Bitmap output=BitmapFactory.decodeFile(dest.getPath());
        if(output==null||output.getWidth()!=1200||output.getHeight()!=1600)throw new AssertionError("Export dimensions");
        int[] actual=new int[Photo.W*Photo.H];output.getPixels(actual,0,Photo.W,0,0,Photo.W,Photo.H);
        if(!Arrays.equals(actual,Studio.preview(raw,Photo.palette)))throw new AssertionError("Export pixel parity");
        if(!Arrays.equals((byte[])action(new MethodCall("copyImage",null)),Files.readAllBytes(dest.toPath())))
            throw new AssertionError("Clipboard PNG parity");
        if(library().list(false).length!=1)throw new AssertionError("Export history");
        // A queued batch entry must use the existing batch renderer, with
        // unique outputs and no change to the editor's approved raster.
        Map<String,Object> batchRecipe=new HashMap<>(recipe);
        batchRecipe.put("rotation",0);batchRecipe.put("flip",0);batchRecipe.put("zoom",1);
        batchRecipe.put("x",0);batchRecipe.put("y",0);
        File zip=new File(home,"queue-parity.zip");
        action(new MethodCall("batchZip",batchRecipe,List.of(input.getAbsolutePath(),zip.getAbsolutePath())));
        Map<String,Object> batchArguments=Map.of("batchRecipe",batchRecipe,"batchRequestId","smoke-request");
        String queued=(String)action(new MethodCall("renderBatchItem",batchArguments,List.of(input.getAbsolutePath(),home.getAbsolutePath())));
        String another=(String)action(new MethodCall("renderBatchItem",batchRecipe,List.of(input.getAbsolutePath(),home.getAbsolutePath())));
        try(var archive=new java.util.zip.ZipFile(zip)){
            byte[] expected=archive.getInputStream(archive.getEntry("Photo-001.png")).readAllBytes();
            if(queued.equals(another)||!Arrays.equals(expected,Files.readAllBytes(Path.of(queued)))||
                !Arrays.equals(expected,Files.readAllBytes(Path.of(another)))||!Arrays.equals(raw,approved))
                throw new AssertionError("Batch item parity or collision handling");
        }
        // A caller-supplied output stem cannot traverse directories or
        // overwrite a pre-existing file or the source, and keeps exact pixels.
        var namedArguments=new HashMap<>(batchArguments);
        byte[] inputBefore=Files.readAllBytes(input.toPath());
        File collisionName=new File(home,"queued-custom.png");
        write(collisionName,new byte[]{42});
        namedArguments.put("batchStem","queued-custom");
        String named=(String)action(new MethodCall("renderBatchItem",namedArguments,List.of(input.getAbsolutePath(),home.getAbsolutePath())));
        if(!named.endsWith("queued-custom-2.png")||
            !Arrays.equals(Files.readAllBytes(collisionName.toPath()),new byte[]{42})||
            !Arrays.equals(inputBefore,Files.readAllBytes(input.toPath()))||
            !Arrays.equals(Files.readAllBytes(Path.of(queued)),Files.readAllBytes(Path.of(named)))||
            !Arrays.equals(raw,approved))throw new AssertionError("Named batch output parity or collision");
        for(String invalid:List.of("../unsafe","CON","trailing ","folder/name")){
            namedArguments.put("batchStem",invalid);
            try{
                action(new MethodCall("renderBatchItem",namedArguments,List.of(input.getAbsolutePath(),home.getAbsolutePath())));
                throw new AssertionError("Unsafe batch output name accepted");
            }catch(IllegalArgumentException expected){/* Reject before rendering. */}
        }
        // A cancellation inside the exact renderer must not reserve or
        // publish an output, mutate the editor, or poison subsequent renders.
        Path cancelledFolder=Files.createTempDirectory(home.toPath(),"cancelled-batch-");
        var checkpoints=new java.util.concurrent.atomic.AtomicInteger();
        FrameTools.superseded.set(()->checkpoints.incrementAndGet()>2);
        try{
            action(new MethodCall("renderBatchItem",batchArguments,List.of(input.getAbsolutePath(),cancelledFolder.toString())));
            throw new AssertionError("Cancelled batch item completed");
        }catch(CancellationException expected){/* No file committed. */}
        finally{FrameTools.superseded.remove();}
        try(var files=Files.list(cancelledFolder)){
            if(files.findAny().isPresent()||!Arrays.equals(raw,approved))
                throw new AssertionError("Cancelled batch wrote output or mutated editor");
        }
        Files.delete(cancelledFolder);
        String testQueue=new JSONObject().put("version",1).put("jobs",new JSONArray().put(new JSONObject().put("state","Queued"))).toString();
        action(new MethodCall("saveDesktopBatchQueue",testQueue));
        action(new MethodCall("desktopBatchProgressSave",Map.of("index",0,"state","Rendering","output","","error","")));
        if(!new JSONObject((String)action(new MethodCall("desktopBatchQueue",null))).getJSONArray("jobs").getJSONObject(0).getString("state").equals("Rendering"))
            throw new AssertionError("Batch checkpoint recovery");
        String queue=new JSONObject().put("version",1).put("jobs",new JSONArray()).toString();
        if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopBatchQueue",queue)))||
            !new JSONObject(queue).similar(new JSONObject((String)action(new MethodCall("desktopBatchQueue",null)))))
            throw new AssertionError("Batch queue persistence");
        // Non-ASCII path bytes can exceed the durable queue limit even
        // when the JSON character count is well below it. An oversized
        // existing queue is not an empty queue and must never be discarded.
        Path queuePath=home.toPath().resolve("desktop-batch-queue.json");
        byte[] savedQueue=Files.readAllBytes(queuePath);
        var longPaths=new JSONArray();
        String longPhoto="C:/Photos/"+"漢".repeat(10000)+".png";
        for(int i=0;i<150;i++)longPaths.put(new JSONObject().put("source",longPhoto)
            .put("folder","C:/Output").put("catalog","test").put("recipe",new JSONObject().put("Profile",1))
            .put("state","Queued").put("output","").put("error",""));
        String largeQueue=new JSONObject().put("version",1).put("jobs",longPaths).toString();
        byte[] largeBytes=largeQueue.getBytes(StandardCharsets.UTF_8);
        if(largeQueue.length()>=4194304||largeBytes.length<=4194304)
            throw new AssertionError("Invalid oversized queue fixture");
        boolean readRejected=false,writeRejected=false,preserved=false;
        try{
            Files.write(queuePath,largeBytes);
            try{action(new MethodCall("desktopBatchQueue",null));}
            catch(IOException expected){readRejected=true;}
            preserved=Arrays.equals(largeBytes,Files.readAllBytes(queuePath));
            Files.write(queuePath,savedQueue);
            try{action(new MethodCall("saveDesktopBatchQueue",largeQueue));}
            catch(IllegalArgumentException expected){writeRejected=true;}
            preserved&=Arrays.equals(savedQueue,Files.readAllBytes(queuePath));
        }finally{Files.write(queuePath,savedQueue);}
        if(!readRejected||!writeRejected||!preserved)
            throw new AssertionError("Batch queue byte limit or preservation: read="+readRejected+
                ", write="+writeRejected+", preserved="+preserved);
        try{
            Files.delete(queuePath);
            if(action(new MethodCall("desktopBatchQueue",null))!=null)
                throw new AssertionError("Absent batch queue is not new");
            Files.createDirectory(queuePath);
            try{
                action(new MethodCall("desktopBatchQueue",null));
                throw new AssertionError("Non-file batch queue treated as empty");
            }catch(IOException expected){/* The workspace must remain locked. */}
        }finally{
            if(Files.isDirectory(queuePath))Files.delete(queuePath);
            Files.write(queuePath,savedQueue);
        }
        System.out.println("Windows batch queue: oversized UTF-8 read/write rejected; previous queue retained");


        boolean keep=prefs().getBoolean("keep",true);
        prefs().edit().putBoolean("keep",false).apply();
        try{
            String name="unique.png";
            File collision=new File(home,name);write(collision,new byte[]{42});
            String unique=(String)action(new MethodCall("exportUnique",name,List.of(home.getAbsolutePath())));
            if(!unique.endsWith("unique-2.png")||!Arrays.equals(Files.readAllBytes(collision.toPath()),new byte[]{42})||
                !Arrays.equals(Files.readAllBytes(Path.of(unique)),Files.readAllBytes(dest.toPath())))
                throw new AssertionError("Collision-safe direct export");
        }finally{prefs().edit().putBoolean("keep",keep).apply();}
        var filePrefs=new JSONObject().put("folder",home.getAbsolutePath()).put("template","OpenReflection-[date]-[time]");
        if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopFiles",filePrefs.toString())))||
            !filePrefs.similar(new JSONObject((String)action(new MethodCall("desktopFiles",null)))))
            throw new AssertionError("Desktop file preferences round trip");
        try{
            action(new MethodCall("saveDesktopFiles",filePrefs.put("template","../unsafe").toString()));
            throw new AssertionError("Unsafe export template accepted");
        }catch(IllegalArgumentException expected){/* Leave settings intact. */}
        Map<String,Object> score=new HashMap<>(recipe);
        score.put("previewWidth",150);score.put("autoMetrics",true);
        if(!(action(new MethodCall("scorePreview",score)) instanceof List))throw new AssertionError("Auto score");
        var state=new JSONObject().put("edit",new JSONObject(recipe)).toString();
        var id="1234567890123456";
        if(!Boolean.TRUE.equals(action(new MethodCall("saveProject",Map.of("id",id,"epoch",sourceEpoch,"state",state,"thumb",rendered.get("thumb"))))))throw new AssertionError("Save project");
        action(new MethodCall("openProject",id));
        rendered=(Map<?,?>)action(new MethodCall("render",recipe));
        if(rendered==null||!Arrays.equals(approved,raw))throw new AssertionError("Reopen parity");
        action(new MethodCall("star",false));if(library().list(true).length!=1)throw new AssertionError("Favourite");
        // A damaged metadata sidecar must not hide the entire Library.
        File favoriteFile=library().list(true)[0], sidecar=LibraryStore.meta(favoriteFile);
        byte[] originalMetadata=Files.readAllBytes(sidecar.toPath());
        byte[] damagedMetadata="{broken metadata".getBytes(java.nio.charset.StandardCharsets.UTF_8);
        try{
            Files.write(sidecar.toPath(),damagedMetadata);
            JSONArray photos=new JSONObject((String)action(new MethodCall("libraryIndex",null))).getJSONArray("photos");
            boolean favoriteVisible=false,sentVisible=false;
            for(int i=0;i<photos.length();i++){
                JSONObject row=photos.getJSONObject(i);
                if(row.getString("kind").equals("favorite")&&row.getString("id").equals(favoriteFile.getName())){
                    favoriteVisible=true;
                    if(row.getLong("size")!=favoriteFile.length()||row.getLong("date")!=favoriteFile.lastModified())
                        throw new AssertionError("Invalid fallback metadata");
                }
                if(row.getString("kind").equals("sent"))sentVisible=true;
            }
            if(!favoriteVisible||!sentVisible||
                !Arrays.equals(damagedMetadata,Files.readAllBytes(sidecar.toPath())))
                throw new AssertionError("Damaged sidecar hid Library images or was overwritten");
        }finally{Files.write(sidecar.toPath(),originalMetadata);}
        byte[] originalPreview=(byte[])action(new MethodCall("homeOriginal",id));
        Bitmap previewCheck=BitmapFactory.decodeByteArray(originalPreview,0,originalPreview.length);
        if(previewCheck==null||Math.max(previewCheck.getWidth(),previewCheck.getHeight())>640)
            throw new AssertionError("Invalid Home source preview");
        verifyDesktopThumbnailAdmission(id);
        for(boolean enabled:new boolean[]{true,false}){
            if(!Boolean.TRUE.equals(action(new MethodCall("saveDesktopNotifications",enabled)))||
                !Boolean.valueOf(enabled).equals(action(new MethodCall("desktopNotifications",null))))
                throw new AssertionError("Desktop notification preference round trip");
        }
        try{
            action(new MethodCall("saveDesktopNotifications","true"));
            throw new AssertionError("Non-boolean notification preference accepted");
        }catch(IllegalArgumentException expected){/* Preserve last valid value. */}
        if(!Boolean.FALSE.equals(action(new MethodCall("desktopNotifications",null))))
            throw new AssertionError("Invalid notification preference changed opt-out");
        classificationSelfTest(id);
        DesktopSmartCollections.selfTest(home);
        workspaceMigrationSelfTest(id,state);
        collageSourceSelfTest();
        System.out.println("Windows backend smoke: catalogue, decode, render, exact PNG, Auto, projects, favourites, workspace migration and collage replacement passed");
    }
    // Hold the thumbnail worker and prove that editor requests still complete.
    private void verifyDesktopThumbnailAdmission(String project)throws Exception{
        String favorite=library().list(true)[0].getName();
        Map<String,Object> saved=Map.of("name",favorite,"stars",true);
        byte[] sourcePng=(byte[])action(new MethodCall("desktopThumbnailSource",Map.of("source",project,"edge",128)));
        byte[] proofPng=(byte[])action(new MethodCall("desktopThumbnailSource",saved));
        var recovered=BitmapFactory.decodeByteArray(sourcePng,0,sourcePng.length);
        if(recovered==null||Math.max(recovered.getWidth(),recovered.getHeight())>128||
                BitmapFactory.decodeByteArray(proofPng,0,proofPng.length)==null)
            throw new AssertionError("Desktop thumbnail recovery");
        byte[] projectPng=(byte[])action(new MethodCall("projectThumb",project));
        byte[] savedPng=(byte[])action(new MethodCall("thumb",saved));
        if(projectPng==null||savedPng==null||projectPng.length==0||savedPng.length==0)
            throw new AssertionError("Thumbnail fixture unavailable");
        int count=12;
        var ready=new CountDownLatch(1);var release=new CountDownLatch(1);var replies=new CountDownLatch(count+1);
        var bytes=new ByteArrayOutputStream();PrintStream original=System.out;
        thumbnails.execute(()->{
            ready.countDown();
            try{if(!release.await(15,TimeUnit.SECONDS))throw new AssertionError("Thumbnail gate timeout");}
            catch(InterruptedException e){Thread.currentThread().interrupt();}
        });
        try(var capture=new PrintStream(new OutputStream(){
            @Override public void write(int b){bytes.write(b);if(b=='\n')replies.countDown();}
            @Override public void write(byte[] b,int off,int len){bytes.write(b,off,len);for(int i=off;i<off+len;i++)if(b[i]=='\n')replies.countDown();}
        },true,StandardCharsets.UTF_8)){
            if(!ready.await(15,TimeUnit.SECONDS))throw new AssertionError("Worker did not reach gate");
            System.setOut(capture);
            for(int i=0;i<count;i++)accept(new JSONObject().put("id",100+i)
                .put("method",i%2==0?"projectThumb":"thumb").put("args",i%2==0?project:new JSONObject(saved)));
            accept(new JSONObject().put("id",999).put("method","settings"));
            worker.submit(()->{}).get(10,TimeUnit.SECONDS);
            if(replies.getCount()!=count)throw new AssertionError("Editor blocked by thumbnails");
            release.countDown();
            if(!replies.await(30,TimeUnit.SECONDS))throw new AssertionError("Missing thumbnail replies");
            worker.submit(()->{}).get(10,TimeUnit.SECONDS);
        }finally{release.countDown();System.setOut(original);}
        List<String> lines=bytes.toString(StandardCharsets.UTF_8).lines().toList();
        if(lines.size()!=count+1)throw new AssertionError("Unexpected thumbnail replies");
        int interactive=-1,next=100;
        for(int i=0;i<lines.size();i++){
            JSONObject row=new JSONObject(lines.get(i));int id=row.getInt("id");
            if(row.has("error"))throw new AssertionError("Thumbnail batch error");
            if(id==999){interactive=i;continue;}
            if(id!=next++)throw new AssertionError("Thumbnail ordering changed");
            byte[] png=Base64.getDecoder().decode(row.getJSONObject("result").getString("__or_bytes"));
            if(!Arrays.equals(png,id%2==0?projectPng:savedPng))throw new AssertionError("Thumbnail bytes changed");
        }
        if(interactive!=0)throw new AssertionError("Interactive request waited behind "+interactive+" thumbnails instead of zero");
        if(next!=100+count)throw new AssertionError("Missing thumbnail completions");
        System.out.println("Desktop thumbnail admission: interactive request waited behind "+interactive+" of "+count+" thumbnails; PNG parity passed");
    }
    private void classificationSelfTest(String id)throws Exception{
        String project="project/"+id,favorite="favorite/"+library().list(true)[0].getName();
        String before=library().tags().toString();
        JSONObject request=new JSONObject().put("ids",new JSONArray(List.of(project))).put("rating",5);
        action(new MethodCall("saveDesktopLibraryClassification",request.toString()));
        request=new JSONObject().put("ids",new JSONArray(List.of(project,favorite))).put("label","blue");
        action(new MethodCall("saveDesktopLibraryClassification",request.toString()));
        // Re-read the atomic file with a fresh worker object; separate
        // Library identities do not inherit each other's ratings.
        var reopened=new DesktopHost(home);
        try{
            JSONObject data=new JSONObject((String)reopened.action(new MethodCall("desktopLibraryClassification",null)));
            if(data.getJSONObject(project).getInt("rating")!=5||
                data.getJSONObject(favorite).getInt("rating")!=0||
                !"blue".equals(data.getJSONObject(favorite).getString("label")))
                throw new AssertionError("Library classification round trip");
        }finally{reopened.worker.shutdownNow();}
        String saved=(String)action(new MethodCall("desktopLibraryClassification",null));
        try{
            request=new JSONObject().put("ids",new JSONArray(List.of(project,"project/999999999999"))).put("rating",2);
            action(new MethodCall("saveDesktopLibraryClassification",request.toString()));
            throw new AssertionError("Invalid library identity accepted");
        }catch(IllegalArgumentException expected){/* All or nothing. */}
        if(!saved.equals(action(new MethodCall("desktopLibraryClassification",null))))
            throw new AssertionError("Classification transaction partially applied");
        request=new JSONObject().put("ids",new JSONArray(List.of(project))).put("rating",0);
        action(new MethodCall("saveDesktopLibraryClassification",request.toString()));
        request=new JSONObject().put("ids",new JSONArray(List.of(favorite))).put("label","");
        JSONObject cleared=new JSONObject((String)action(new MethodCall("saveDesktopLibraryClassification",request.toString())));
        if(cleared.has(favorite)||cleared.getJSONObject(project).getInt("rating")!=0||
            !"blue".equals(cleared.getJSONObject(project).getString("label"))||
            !before.equals(library().tags().toString())||library().list(true).length!=1)
            throw new AssertionError("Classification changed library data");
    }

    private int collageId(Object row){return ((Number)((Map<?,?>)row).get("id")).intValue();}
    private byte[] collageCropSelfTest(int id)throws Exception{
        return (byte[])action(new MethodCall("collageCrop",Map.of(
            "id",id,"left",0.125,"top",0.25,"right",0.875,"bottom",0.75)));
    }
    private void collageSourceSelfTest()throws Exception{
        // Local scratch PNG inputs; no file chooser or user photo is needed.
        File[] files=new File[3];
        for(int i=0;i<files.length;i++){
            int[] pixels=new int[80*120];Arrays.fill(pixels,Photo.palette[i+1]);
            files[i]=new File(home,"collage-fixture-"+i+".png");
            write(files[i],bitmapPng(Bitmap.createBitmap(pixels,80,120,Bitmap.Config.ARGB_8888)));
        }
        List<Object> first=collagePhotos(new File[]{files[0],files[1]},true);
        int a=collageId(first.get(0)),b=collageId(first.get(1));
        action(new MethodCall("collageKeep",List.of(a,b)));
        byte[] cropA=collageCropSelfTest(a),cropB=collageCropSelfTest(b);
        byte[] smaller=(byte[])action(new MethodCall("collageCrop",Map.of(
            "id",a,"scale",0.25,"left",0.0,"top",0.0,"right",1.0,"bottom",1.0)));
        Bitmap scaled=BitmapFactory.decodeByteArray(smaller,0,smaller.length);
        if(scaled.getWidth()!=23||scaled.getHeight()!=35)throw new AssertionError("Scaled crop");
        if(Arrays.equals(cropA,cropB))throw new AssertionError("Distinct collage fixtures");
        if(collagePhotos(null,false)!=null||collagePhotos(new File[0],true)!=null||
            !photos.keySet().equals(Set.of(a,b)))throw new AssertionError("Cancelled collage selection");
        try{
            collagePhotos(new File[]{files[0],files[1]},false);
            throw new AssertionError("Single replacement accepted multiple inputs");
        }catch(IllegalArgumentException expected){
            if(!"Choose one photo".equals(expected.getMessage()))throw expected;
        }
        try{
            collagePhotos(new File[]{files[2],new File(home,"collage-missing.png")},true);
            throw new AssertionError("Invalid collage batch was accepted");
        }catch(IOException expected){/* No partially prepared ID may survive. */}
        if(!photos.keySet().equals(Set.of(a,b))||
            !Arrays.equals(cropA,collageCropSelfTest(a))||
            !Arrays.equals(cropB,collageCropSelfTest(b)))throw new AssertionError("Failed selection changed the existing collage");
        int replacement=collageId(collagePhotos(new File[]{files[2]},false).get(0));
        if(!photos.keySet().equals(Set.of(a,b,replacement))||
            !Arrays.equals(cropB,collageCropSelfTest(b)))throw new AssertionError("Replacement discarded unchanged photo");
        byte[] replaced=collageCropSelfTest(replacement);
        Bitmap cropped=BitmapFactory.decodeByteArray(replaced,0,replaced.length);
        if(cropped==null||cropped.getWidth()!=60||cropped.getHeight()!=60||
            Arrays.equals(cropB,replaced))throw new AssertionError("Replacement crop");
        action(new MethodCall("collageKeep",List.of(b,replacement)));
        if(!photos.keySet().equals(Set.of(b,replacement))||
            !Arrays.equals(cropB,collageCropSelfTest(b))||
            !Arrays.equals(replaced,collageCropSelfTest(replacement)))throw new AssertionError("Collage prune lost active source");
        // Adding one more photo is valid in the multiple-selection mode.
        int added=collageId(collagePhotos(new File[]{files[0]},true).get(0));
        action(new MethodCall("collageKeep",List.of(b,replacement,added)));
        if(!photos.keySet().equals(Set.of(b,replacement,added))||
            !Arrays.equals(cropA,collageCropSelfTest(added)))throw new AssertionError("Collage add");
        // Replace all is a normal multiple selection, then the Dart draft
        // explicitly releases all former IDs via collageKeep.
        List<Object> next=collagePhotos(new File[]{files[0],files[1]},true);
        int d=collageId(next.get(0)),e=collageId(next.get(1));
        if(!photos.keySet().containsAll(Set.of(b,replacement,added,d,e)))throw new AssertionError("Premature collage replacement");
        action(new MethodCall("collageKeep",List.of(d,e)));
        if(!photos.keySet().equals(Set.of(d,e))||
            !Arrays.equals(cropA,collageCropSelfTest(d))||
            !Arrays.equals(cropB,collageCropSelfTest(e)))throw new AssertionError("Replace-all crop parity");
        action(new MethodCall("collageKeep",List.of()));
        if(!photos.isEmpty())throw new AssertionError("Collage release");
    }
    // Use the shared application archive writer, not a hand-built ZIP,
    // with a real saved project and explicit source paper choices.
    private void workspaceMigrationSelfTest(String id,String state)throws Exception{
        List<String> groups=List.of("settings","projects","favourites","sent","lut");
        for(String model:List.of("ringlet","other")){
            if(!Boolean.TRUE.equals(action(new MethodCall("setHardware",model))))throw new AssertionError("Source paper selection");
            var bytes=new ByteArrayOutputStream();
            new WorkspaceArchive(home,home,cache,prefs()).save(bytes);
            byte[] archive=bytes.toByteArray();
            var fresh=new DesktopHost(new File(home,"migration-"+model));
            boolean initiallyStored;
            try{
                Map<?,?> settings=(Map<?,?>)fresh.action(new MethodCall("settings",null));
                if(!"skipper".equals(settings.get("hardware")))throw new AssertionError("Fresh Windows paper default");
                initiallyStored=fresh.prefs().contains("hardware");
                new WorkspaceArchive(fresh.home,fresh.home,fresh.cache,fresh.prefs()).restore(new ByteArrayInputStream(archive),groups);
                if(initiallyStored)throw new AssertionError("Unchosen desktop default was persisted");
                if(!model.equals(((Map<?,?>)fresh.action(new MethodCall("settings",null))).get("hardware")))throw new AssertionError("Restored paper selection");
                if(fresh.library().list(true).length!=1||fresh.library().list(false).length!=1)throw new AssertionError("Restored saved photos");
            }finally{fresh.worker.shutdownNow();}
            var restarted=new DesktopHost(fresh.home);
            try{
                if(!model.equals(((Map<?,?>)restarted.action(new MethodCall("settings",null))).get("hardware")))throw new AssertionError("Restored paper selection after restart");
                if(!state.equals(restarted.action(new MethodCall("openProject",id)))||restarted.source==null)throw new AssertionError("Restored project after restart");
            }finally{restarted.worker.shutdownNow();}
            var explicit=new DesktopHost(new File(home,"migration-explicit-"+model));
            try{
                if(!Boolean.TRUE.equals(explicit.action(new MethodCall("setHardware","skipper"))))throw new AssertionError("Explicit destination paper choice");
                try{
                    new WorkspaceArchive(explicit.home,explicit.home,explicit.cache,explicit.prefs()).restore(new ByteArrayInputStream(archive),groups);
                    throw new AssertionError("Explicit destination choice was overwritten");
                }catch(IOException conflict){
                    if(!conflict.getMessage().equals("Setting already exists: hardware"))throw conflict;
                }
                if(!"skipper".equals(explicit.prefs().getString("hardware",""))||new File(explicit.home,"projects/"+id+".png").exists())throw new AssertionError("Conflicting restore modified destination");
                // A user can deliberately restore just the media groups
                // without overwriting their configured paper preference.
                new WorkspaceArchive(explicit.home,explicit.home,explicit.cache,explicit.prefs()).restore(
                    new ByteArrayInputStream(archive),List.of("projects","favourites","sent"));
                if(!"skipper".equals(explicit.prefs().getString("hardware",""))||
                    !state.equals(explicit.action(new MethodCall("openProject",id))))throw new AssertionError("Media-only restore");
            }finally{explicit.worker.shutdownNow();}
            var collision=new DesktopHost(new File(home,"migration-collision-"+model));
            try{
                var existing=new File(collision.home,"projects/"+id+".json");
                Files.createDirectories(existing.getParentFile().toPath());
                byte[] original="existing project".getBytes(StandardCharsets.UTF_8);
                Files.write(existing.toPath(),original);
                try{
                    new WorkspaceArchive(collision.home,collision.home,collision.cache,collision.prefs()).restore(new ByteArrayInputStream(archive),groups);
                    throw new AssertionError("Existing project was overwritten");
                }catch(IOException conflict){
                    if(!conflict.getMessage().equals("Already exists: projects/"+id+".json"))throw conflict;
                }
                if(!Arrays.equals(original,Files.readAllBytes(existing.toPath()))||new File(collision.home,"projects/"+id+".png").exists()||collision.prefs().contains("hardware"))throw new AssertionError("File collision changed workspace");
            }finally{collision.worker.shutdownNow();}
        }
    }
    private static Object decode(Object v){
        if(v==null||v==JSONObject.NULL)return null;
        if(v instanceof JSONObject){
            JSONObject object=(JSONObject)v;
            if(object.has("__or_bytes"))return Base64.getDecoder().decode(object.getString("__or_bytes"));
            if(object.has("__or_ints")){JSONArray a=object.getJSONArray("__or_ints");int[] p=new int[a.length()];for(int i=0;i<p.length;i++)p[i]=a.getInt(i);return p;}
            Map<String,Object> result=new HashMap<>();for(String k:object.keySet())result.put(k,decode(object.get(k)));return result;
        }
        if(v instanceof JSONArray){JSONArray a=(JSONArray)v;List<Object> result=new ArrayList<>();for(int i=0;i<a.length();i++)result.add(decode(a.get(i)));return result;}
        return v;
    }
    static Object encode(Object v){
        if(v==null)return JSONObject.NULL;
        if(v instanceof byte[])return new JSONObject().put("__or_bytes",Base64.getEncoder().encodeToString((byte[])v));
        if(v instanceof int[])return new JSONObject().put("__or_ints",new JSONArray((int[])v));
        if(v instanceof Map){var obj=new JSONObject();((Map<?,?>)v).forEach((k,value)->obj.put(k.toString(),encode(value)));return obj;}
        if(v instanceof Collection){var array=new JSONArray();for(Object item:(Collection<?>)v)array.put(encode(item));return array;}
        if(v.getClass().isArray()){var array=new JSONArray();for(int i=0;i<java.lang.reflect.Array.getLength(v);i++)array.put(encode(java.lang.reflect.Array.get(v,i)));return array;}
        return v;
    }
    private static synchronized void reply(long id,Object result,Throwable error){
        reply(id,result,error,false);
    }
    private static synchronized void reply(long id,Object result,Throwable error,boolean binary){
        if(error==null){
            if(binary){
                try{if(DesktopPreviewReply.tryWriteBinary(System.out,id,result instanceof byte[] bytes?Map.of("bytes",bytes,"rawImage",true):result,DesktopHost::encode))return;}
                catch(IOException failed){throw new UncheckedIOException(failed);}
            }
            try{if(DesktopPreviewReply.tryWrite(System.out,id,result,DesktopHost::encode))return;}
            catch(IOException failed){throw new UncheckedIOException(failed);}
        }
        JSONObject response=new JSONObject().put("id",id);
        if(error==null)response.put("result",encode(result));
        else response.put("error",error.getMessage()==null?error.toString():error.getMessage());
        System.out.println(response);System.out.flush();
    }
    // Exercise the real synchronized stdout writer during the isolated
    // backend self-test, before starting any renderer requests.
    private void verifyCollageArchive()throws Exception{
        File from=Files.createTempDirectory(cache.toPath(),"archive-in").toFile();
        File to=Files.createTempDirectory(cache.toPath(),"archive-out").toFile();
        byte[] data={1,2,3};
        String key="039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81";
        Path image=from.toPath().resolve("collages/images/"+key+".png");
        Files.createDirectories(image.getParent());Files.write(image,data);
        String path="collages/123456789012/board.json";
        Path board=from.toPath().resolve(path);
        Files.createDirectories(board.getParent());
        Files.writeString(board,new JSONObject().put("version",3).put("count",2)
            .put("photos",new JSONArray().put(new JSONObject()).put(new JSONObject()))
            .put("images",new JSONArray().put(key).put(key)).toString());
        var zip=new ByteArrayOutputStream();
        var archive=new WorkspaceArchive(from,from,cache,prefs());
        archive.save(zip,List.of("collages"));
        new WorkspaceArchive(to,to,cache,prefs()).restore(new ByteArrayInputStream(zip.toByteArray()),List.of("collages"));
        if(!Files.exists(to.toPath().resolve(path)))throw new AssertionError("Collage restore");
        Files.delete(image);
        try{archive.save(new ByteArrayOutputStream());throw new AssertionError("Incomplete collage accepted");}
        catch(IOException expected){}
    }
    private static void verifyPreviewReplyWire(){
        byte[] png=new byte[DesktopPreviewReply.MIN_BYTES+1];new Random(151).nextBytes(png);
        var captured=new ByteArrayOutputStream();PrintStream original=System.out;
        try(var local=new PrintStream(captured,true,StandardCharsets.UTF_8)){
            System.setOut(local);
            CompletableFuture.allOf(
                CompletableFuture.runAsync(()->reply(1,Map.of("bytes",png,"width",1200,"label","雪"),null)),
                CompletableFuture.runAsync(()->reply(2,png,null)),
                CompletableFuture.runAsync(()->reply(3,null,new IOException("Synthetic error"))),
                CompletableFuture.runAsync(()->reply(4,new byte[0],null))
            ).join();
        }finally{System.setOut(original);}
        var rows=captured.toString(StandardCharsets.UTF_8).lines().toList();
        if(rows.size()!=4)throw new AssertionError("Preview reply line count");
        Set<Long> ids=new HashSet<>();
        for(String line:rows){
            JSONObject row=new JSONObject(line);long id=row.getLong("id");
            if(!ids.add(id))throw new AssertionError("Duplicate preview reply");
            if(id==3){if(!"Synthetic error".equals(row.getString("error")))throw new AssertionError("Error reply");continue;}
            JSONObject bytes=row.getJSONObject("result");
            if(id==1){if(bytes.getInt("width")!=1200||!"雪".equals(bytes.getString("label")))throw new AssertionError("Preview metadata");bytes=bytes.getJSONObject("bytes");}
            if(!Arrays.equals(id==4?new byte[0]:png,Base64.getDecoder().decode(bytes.getString("__or_bytes"))))throw new AssertionError("Preview wire bytes");
        }
        if(!ids.equals(Set.of(1L,2L,3L,4L)))throw new AssertionError("Preview reply IDs");
        captured.reset();
        try(var local=new PrintStream(captured,true,StandardCharsets.UTF_8)){
            System.setOut(local);
            reply(5,Map.of("bytes",png,"width",1200,"label","雪"),null,true);
            reply(6,Map.of("bytes",new byte[]{1,2,3}),null,true);
        }finally{System.setOut(original);}
        byte[] mixed=captured.toByteArray();int newline=0;
        while(newline<mixed.length&&mixed[newline]!=10)newline++;
        JSONObject binary=new JSONObject(new String(mixed,0,newline,StandardCharsets.UTF_8));
        if(binary.getLong("id")!=5||binary.getInt("binaryPreview")!=png.length||
            binary.getJSONObject("result").getInt("width")!=1200||
            binary.getJSONObject("result").has("bytes")||
            !Arrays.equals(png,Arrays.copyOfRange(mixed,newline+1,newline+1+png.length)))
            throw new AssertionError("Binary preview wire parity");
        JSONObject fallback=new JSONObject(new String(mixed,newline+1+png.length,
            mixed.length-newline-1-png.length,StandardCharsets.UTF_8));
        if(fallback.getLong("id")!=6||!Arrays.equals(new byte[]{1,2,3},Base64.getDecoder().decode(
            fallback.getJSONObject("result").getJSONObject("bytes").getString("__or_bytes"))))
            throw new AssertionError("Small preview legacy fallback");
    }
    private static JSONObject readRequest(InputStream in)throws IOException{
        ByteArrayOutputStream line=new ByteArrayOutputStream();
        for(int b;(b=in.read())!='\n';){
            if(b<0){if(line.size()==0)return null;throw new EOFException("Incomplete command");}
            if(line.size()>=128*1024*1024)throw new IOException("Oversized command");
            line.write(b);
        }
        JSONObject request=new JSONObject(line.toString(StandardCharsets.UTF_8));
        if(request.has("binaryInput")){
            int n=request.getInt("binaryInput");
            if(n<=0||n>64*1024*1024||request.has("args")||
                !Set.of("design","pickClipboard").contains(request.getString("method")))
                throw new IOException("Invalid image input");
            byte[] bytes=in.readNBytes(n);
            if(bytes.length!=n)throw new EOFException("Incomplete image");
            request.put("args",(Object)bytes);
        }
        return request;
    }
    private static synchronized void event(long id,String key,Object value){
        System.out.println(new JSONObject().put("id",id).put(key,value));
        System.out.flush();
    }
    // 0 queued, 1 started, 2 cancellation requested. Only unstarted work
    // can be acknowledged immediately. A real commit always wins a late cancel.
    private final ConcurrentMap<Long,java.util.concurrent.atomic.AtomicInteger> requests=new ConcurrentHashMap<>();
    private void started(long id,String name,long queued){
        var runtime=Runtime.getRuntime();
        var data=new JSONObject().put("id",id).put("started",name)
            .put("queueMs",TimeUnit.NANOSECONDS.toMillis(System.nanoTime()-queued))
            .put("heapMiB",(runtime.totalMemory()-runtime.freeMemory())>>20)
            .put("cacheHits",artwork.hits.sum()).put("cacheReads",artwork.reads.sum());
        synchronized(DesktopHost.class){System.out.println(data);System.out.flush();}
    }
    private void accept(JSONObject request){
        long id=request.getLong("id");
        String name=request.getString("method");
        if(name.equals("rendererPing")){event(id,"alive",true);return;}
        if(name.equals("cancelRequest")){
            var state=requests.get(id);
            if(state!=null&&state.getAndSet(2)==0)
                reply(id,null,new IOException("Queued request timed out"));
            return;
        }
        // Opt-in per known preview request. Older clients receive the exact
        // existing stream and older hosts can ignore the new request field.
        boolean binary=Boolean.TRUE.equals(request.opt("binaryPreview"))&&
            Set.of("render","draft","refreshProof","optionPreview","shadowProof","inkProof","collageCrop","libraryProof","copyImage","snapshot","homeOriginal","projectThumb","thumb","desktopThumbnailSource").contains(name);
        List<String> paths=new ArrayList<>();
        JSONArray selected=request.optJSONArray("paths");
        if(selected!=null)for(int i=0;i<selected.length();i++)paths.add(selected.getString(i));
        MethodCall m=new MethodCall(name,decode(request.opt("args")),paths);
        if(name.equals("invalidate")){revision++;displayEpoch++;optionEpoch++;autoEpoch++;ideasEpoch++;reply(id,null,null);return;}
        if(name.equals("cancelIdeas")){ideasEpoch++;reply(id,null,null);return;}
        if(name.equals("closeProofTextures")){reply(id,null,null);return;}
        if(name.equals("closeOptions")){
            optionEpoch++;
            if(Boolean.TRUE.equals(m.arguments))autoEpoch++;
            reply(id,null,null);return;
        }
        if(name.equals("cancelBatchItem")){
            var active=m.arguments instanceof String requestId?batchRequests.get(requestId):null;
            if(active!=null)active.set(true);
            reply(id,active!=null,null);return;
        }
        Object requestIdArg=name.equals("renderBatchItem")?m.argument("batchRequestId"):null;
        if(requestIdArg!=null&&(!(requestIdArg instanceof String requestId)||requestId.isEmpty()||requestId.length()>128)){
            reply(id,null,new IllegalArgumentException("Invalid batch request ID"));return;
        }
        String batchRequestId=(String)requestIdArg;
        var batchCancelled=batchRequestId==null?null:new java.util.concurrent.atomic.AtomicBoolean();
        if(batchRequestId!=null&&batchRequests.putIfAbsent(batchRequestId,batchCancelled)!=null){
            reply(id,null,new IllegalArgumentException("Duplicate batch request ID"));return;
        }
        boolean auto=name.equals("scorePreviewBatch")||name.equals("scorePreview")&&Boolean.TRUE.equals(m.argument("autoMetrics"));
        boolean idea="ideas".equals(m.argument("previewChannel"));
        int ticket=revision,options=auto?autoEpoch:idea?ideasEpoch:optionEpoch;
        java.util.function.BooleanSupplier stale=()->ticket!=revision||options!=(auto?autoEpoch:idea?ideasEpoch:optionEpoch);
        boolean preview=Arrays.asList("render","draft","scorePreview","scorePreviewBatch","optionPreview","shadowProof","inkProof","refreshProof").contains(name);
        boolean option=preview&&!Arrays.asList("render","draft","refreshProof").contains(name);
        boolean cacheTask=name.equals("clearDesktopDiskCache")||name.equals("saveDesktopDiskGiB");
        long queued=System.nanoTime();
        var state=new java.util.concurrent.atomic.AtomicInteger();
        requests.put(id,state);
        Runnable task=()->{
            boolean delegated=false;
            try{
                if(!state.compareAndSet(0,1))return;
                if(request.optBoolean("reportStart",false))started(id,name,queued);
                if(preview&&(ticket!=revision||option&&stale.getAsBoolean()||source==null)){reply(id,null,null);return;}
                if(preview)FrameTools.superseded.set(()->state.get()==2||ticket!=revision||option&&stale.getAsBoolean());
                if(batchCancelled!=null)FrameTools.superseded.set(()->state.get()==2||batchCancelled.get());
                // Resolve mutable editor state in command order. Only the independent
                // packed pixels and palette cross into the bounded PNG encoder.
                boolean libraryProof=name.equals("libraryProof");
                if(libraryProof||name.equals("desktopOutputProof")||name.equals("copyImage")){
                    byte[] packed=libraryProof?libraryRaw(m.arguments()):target(false).clone();
                    int[] inks=libraryProof?paperSnapshot():Photo.palette.clone();
                    proofs.execute(()->{
                        try{
                            if(state.get()==2){reply(id,null,null);return;}
                            byte[] png=savedProofPng(Studio.preview(packed,inks),Photo.W,Photo.H);
                            reply(id,png,null,binary);
                        }catch(Exception|OutOfMemoryError e){reply(id,null,e);}
                        finally{requests.remove(id,state);}
                    });
                    delegated=true;
                    return;
                }
                Object result;
                var gate=(name.equals("workspaceRestore")||name.equals("workspaceSave"))?
                    (java.util.concurrent.locks.Lock)workspaceGate.writeLock():workspaceGate.readLock();
                gate.lock();
                try{
                    if(cacheTask)artwork.progress.set(done->event(id,"cacheBuckets",done));
                    result=name.equals("catalog")?catalog():action(m);
                }finally{
                    if(cacheTask)artwork.progress.remove();
                    gate.unlock();
                }
                if(name.equals("saveProject")&&Boolean.TRUE.equals(result)){
                    try{Files.deleteIfExists(importCheckpoint(m.argument("id")).toPath());}
                    catch(IOException ignored){/* The saved project takes precedence. */}
                }
                reply(id,preview&&(ticket!=revision||option&&stale.getAsBoolean())?null:result,null,binary);
            }catch(CancellationException cancelled){reply(id,null,null);}
            catch(Exception|OutOfMemoryError e){reply(id,null,e);}
            finally{if(!delegated)requests.remove(id,state);FrameTools.superseded.remove();if(batchRequestId!=null)batchRequests.remove(batchRequestId,batchCancelled);}
        };
        // Bound simultaneous decodes and preserve shelf order independently of editor work.
        if(name.equals("thumb")||name.equals("projectThumb")||name.equals("homeOriginal")||name.equals("desktopThumbnailSource"))
            savedThumbnails.offer(task,()->{requests.remove(id);reply(id,null,new IOException("Thumbnail queue closed"));});
        else if(cacheTask)maintenance.execute(task);
        else worker.execute(task);
    }
    private void shutdownWorker(){syncClock.shutdownNow();if(librarySync!=null)librarySync.stop();windowsTap.shutdown();savedThumbnails.close();proofs.shutdownNow();thumbnails.shutdownNow();maintenance.shutdownNow();worker.shutdownNow();retainPhotos(List.of());}
    // Standalone developer benchmark: actual reply encoder, no real workspace
    // or image access. Only synthetic six-ink PNGs, cached before timing.
    private static void previewTransportBenchmark()throws Exception{
        List<Map<String,Object>> fixtures=new ArrayList<>();
        for(int size:new int[]{300,1200,1200}){
            int height=size*4/3;
            var image=new java.awt.image.BufferedImage(size,height,java.awt.image.BufferedImage.TYPE_INT_RGB);
            var random=new Random(151+fixtures.size());
            for(int y=0;y<height;y++)for(int x=0;x<size;x++){
                int ink=(x/20+y/50)%6;
                if(random.nextInt(3)==0||fixtures.size()==2&&random.nextBoolean())ink=random.nextInt(6);
                image.setRGB(x,y,Photo.palette[ink]);
            }
            var buffer=new ByteArrayOutputStream();
            if(!javax.imageio.ImageIO.write(image,"PNG",buffer))throw new IOException("PNG encoder unavailable");
            fixtures.add(Map.of("bytes",buffer.toByteArray(),"width",size,"height",height,"label","雪"));
        }
        var management=java.lang.management.ManagementFactory.getThreadMXBean();
        java.lang.reflect.Method allocated=null;
        try{
            Class<?> bean=Class.forName("com.sun.management.ThreadMXBean");
            if(bean.isInstance(management)&&Boolean.TRUE.equals(bean.getMethod("isThreadAllocatedMemorySupported").invoke(management))){
                bean.getMethod("setThreadAllocatedMemoryEnabled",boolean.class).invoke(management,true);
                allocated=bean.getMethod("getThreadAllocatedBytes",long.class);
            }
        }catch(ReflectiveOperationException|RuntimeException unavailable){/* Optional measurement. */}
        long thread=Thread.currentThread().getId();
        try(var reader=new BufferedReader(new InputStreamReader(System.in,StandardCharsets.UTF_8))){
            String line;while((line=reader.readLine())!=null){
                JSONObject request=new JSONObject(line);
                if(request.optBoolean("quit"))break;
                long id=request.getLong("id");
                Map<String,Object> payload=fixtures.get(request.getInt("fixture"));
                boolean binary=request.getBoolean("binary");
                long before=allocated==null?-1:(Long)allocated.invoke(management,thread);
                reply(id,payload,null,binary);
                long after=allocated==null?-1:(Long)allocated.invoke(management,thread);
                // Metadata on separate drained diagnostic pipe, never protocol.
                System.err.println("previewAllocation "+id+" "+(before<0?-1:after-before));
            }
        }
    }
    public static void main(String[] args)throws Exception{
        System.setOut(new PrintStream(System.out,true,StandardCharsets.UTF_8));
        if(args.length==1&&"--preview-transport-benchmark".equals(args[0])){
            previewTransportBenchmark();return;
        }
        if(args.length==2&&"--self-test".equals(args[0])){
            var host=new DesktopHost(new File(args[1]));
            try{host.selfTest();}finally{host.shutdownWorker();}
            System.exit(0);
        }
        DesktopStorage locations=null;
        if(args.length==3&&"--desktop-storage".equals(args[0]))
            locations=DesktopStorage.open(Path.of(args[1]),Path.of(args[2]));
        else if(args.length!=1)throw new IllegalArgumentException("Expected data directory");
        try(DesktopStorage opened=locations){
            if(opened!=null)android.util.AtomicFile.setWorkspace(opened.home);
            var host=opened==null?new DesktopHost(new File(args[0])):
                new DesktopHost(opened.home.toFile(),opened.cache.toFile(),opened);
            host.syncClock.scheduleWithFixedDelay(()->host.worker.execute(host::listenForSync),0,10,TimeUnit.SECONDS);
            try(var reader=new BufferedInputStream(System.in)){
                JSONObject command;while((command=readRequest(reader))!=null)host.accept(command);
            }finally{host.shutdownWorker();}
            // Hold both workspace locks until the process actually exits.
            System.exit(0);
        }
    }
}
