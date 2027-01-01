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

import static org.openreflection.handoff.DesktopImageDecoder.*;
import static org.openreflection.handoff.DesktopFiles.*;
import static org.openreflection.handoff.DesktopProtocol.*;
import static org.openreflection.handoff.DesktopRenderService.*;

/** Persistent, private stdio worker. Phone tap listener is opt-in for one send. */
final class DesktopHost extends Context {
    final File home, cache;
    private final DesktopArtworkCache artwork;
    private final DesktopRenderService previews;
    private final DesktopLibraryService classifications;
    private final DesktopBatchService batch;
    final DesktopTransferService transfers;
    private static final List<Integer> MEMORY_MIB=List.of(16,32,64,128,256,512,1024,2048,4096);
    private final DesktopStorage storage;
    private final SharedPreferences preferences;
    final ExecutorService worker=Executors.newSingleThreadExecutor();
    // Interactive previews and all mutable editor operations stay ordered on
    // worker. Only disposable cache operations and read-only shelf work split off.
    final ExecutorService thumbnails=Executors.newSingleThreadExecutor();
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
    int cpuLimit(){return desktopCpuLimit;}
    int cpuEffective(){return desktopCpuEffective;}
    Bitmap currentSource(){return source;}
    int currentEpoch(){return sourceEpoch;}
    int cacheBudget(){return artwork.budget();}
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
    DesktopHost(File home)throws IOException{this(home,new File(home,"cache"),null);}
    DesktopHost(File home,File cache,DesktopStorage storage)throws IOException{
        this.home=home;this.cache=cache;this.storage=storage;
        File[] expired=cache.listFiles((dir,name)->name.matches("(collage-input-|pending-photo-)[0-9]+[.]png"));
        if(expired!=null)for(File file:expired)if(file.isFile()&&file.lastModified()<System.currentTimeMillis()-172800000L)file.delete();
        Files.createDirectories(cache.toPath());
        classifications=new DesktopLibraryService(home,this::library);
        batch=new DesktopBatchService(home);
        transfers=new DesktopTransferService(home,worker,this::prefs);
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
        previews=new DesktopRenderService(artwork,preferences,DesktopHost::savedProofPng);
        try{new LibrarySyncStore(home,prefs()).recover();}
        catch(Exception e){throw new IOException("Library sync recovery required",e);}
        desktopCpuLimit=readDesktopCpuLimit();
        refreshBudget();
        // The untouched desktop paper default is supplied by the shared
        // settings read. Only a user's explicit choice belongs in storage,
        // so an Android workspace may restore its own paper preference.
    }
    public SharedPreferences getSharedPreferences(String name,int mode){return preferences;}
    SharedPreferences prefs(){return CalibrationPreferences.read(this);}
    private File getFilesDir(){return home;}
    private File getCacheDir(){return cache;}
    private File getNoBackupFilesDir(){return home;}
    private int val(MethodCall m,String key){return ((Number)m.argument(key)).intValue();}
    private synchronized void discardDerivedTables(){tables=null;}
    // A separate Windows-local preference, not a portable workspace recipe.
    File desktopCpuFile(){return new File(home,"desktop-cpu-limit.txt");}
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

    private byte[] cachedSavedThumbnail(File file)throws Exception{return previews.cachedSavedThumbnail(file);}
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
    private boolean automaticSyncEnabled(){return transfers.automaticSyncEnabled();}
    private boolean automaticSync(boolean enabled)throws Exception{return transfers.automaticSync(enabled);}
    int diskBudget(){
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
    private String desktopTrash(String kind,String id)throws Exception{
        String token=library().trash(kind,id);
        if(token!=null){
            if("project".equals(kind))artwork.forget(new Projects(home).file(id,".png"));
            else artwork.forget(new File(dir("favorite".equals(kind)),id));
        }
        return token;
    }
    File importCheckpoint(String id)throws IOException{
        if(id==null||!id.matches("[0-9]{12,20}"))throw new IOException("Invalid project ID");
        return new File(cache,"pending-photo-"+id+".png");
    }
    // Package entry points for exercising the generated editor without changing
    // any shared Android visibility or maintaining a second editor implementation.
    Object invoke(MethodCall m)throws Exception{return action(m);}
    Object catalogue(){return catalog();}
    int[] geometry(){return resized();}
    LibraryStore libraryStore(){return library();}
    byte[] approvedPixels(){return approved.clone();}
    Set<Integer> photoIds(){return Set.copyOf(photos.keySet());}
    private Object desktopAction(MethodCall m)throws Exception{
        switch(m.method){
            case "librarySyncStatus":
            case "librarySyncAllowReimport":
            case "librarySyncHistory":
            case "librarySyncDismiss":
            case "librarySyncStop":
            case "librarySyncStart":
            case "tapAddresses":
            case "tapPaired":
            case "tapPair":
            case "tapShowCode":
            case "tapForget":
            case "tapStartPhone":
            case "tapStartFast":
            case "tapStart":
            case "tapStatus":
            case "tapStop":
                return transfers.action(m,()->target(false),editInfo);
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
            case "desktopLibraryClassification":return classifications.loadClassification().toString();
            case "saveDesktopLibraryClassification":{
                if(!(m.arguments instanceof String json))throw new IllegalArgumentException("Invalid rating request");
                return classifications.saveClassification(json);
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
                Bitmap proof=Bitmap.createBitmap(Studio.preview(raw,previews.thumbnailPalette()),Photo.W,Photo.H,Bitmap.Config.ARGB_8888);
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
            case "desktopBatchQueue":
            case "desktopBatchProgressSave":
            case "saveDesktopBatchQueue":
                return batch.action(m);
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
    List<Object> collagePhotos(File[] picked,boolean multiple)throws IOException{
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
    // 0 queued, 1 started, 2 cancellation requested. Only unstarted work
    // can be acknowledged immediately. A real commit always wins a late cancel.
    private final ConcurrentMap<Long,java.util.concurrent.atomic.AtomicInteger> requests=new ConcurrentHashMap<>();
    void accept(JSONObject request){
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
                if(request.optBoolean("reportStart",false))DesktopDiagnostics.started(artwork,id,name,queued);
                if(preview&&(ticket!=revision||option&&stale.getAsBoolean()||source==null)){reply(id,null,null);return;}
                if(preview)FrameTools.superseded.set(()->state.get()==2||ticket!=revision||option&&stale.getAsBoolean());
                if(batchCancelled!=null)FrameTools.superseded.set(()->state.get()==2||batchCancelled.get());
                // Resolve mutable editor state in command order. Only the independent
                // packed pixels and palette cross into the bounded PNG encoder.
                boolean libraryProof=name.equals("libraryProof");
                if(libraryProof||name.equals("desktopOutputProof")||name.equals("copyImage")){
                    byte[] packed=libraryProof?libraryRaw(m.arguments()):target(false).clone();
                    int[] inks=libraryProof?previews.paperSnapshot():Photo.palette.clone();
                    previews.encodeAsync(packed,inks,()->state.get()==2,(png,error)->{
                        try{reply(id,png,error,binary);}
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
    void shutdownWorker(){
        transfers.close();
        savedThumbnails.close();
        previews.close();
        thumbnails.shutdownNow();
        maintenance.shutdownNow();
        worker.shutdownNow();
        retainPhotos(List.of());
    }
    public static void main(String[] args)throws Exception{
        System.setOut(new PrintStream(System.out,true,StandardCharsets.UTF_8));
        if(args.length==1&&"--preview-transport-benchmark".equals(args[0])){
            DesktopHostTests.previewTransportBenchmark();return;
        }
        if(args.length==2&&"--self-test".equals(args[0])){
            var host=new DesktopHost(new File(args[1]));
            try{new DesktopHostTests(host).selfTest();}finally{host.shutdownWorker();}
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
            host.transfers.start();
            try(var reader=new BufferedInputStream(System.in)){
                JSONObject command;while((command=readRequest(reader))!=null)host.accept(command);
            }finally{host.shutdownWorker();}
            // Hold both workspace locks until the process actually exits.
            System.exit(0);
        }
    }
}
