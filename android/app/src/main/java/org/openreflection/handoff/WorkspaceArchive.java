// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import android.content.SharedPreferences;
import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.nio.file.Files;
import org.json.JSONObject;

final class WorkspaceArchive {
    final File root,privateDir,cache;
    final SharedPreferences prefs;
    private File collageHome;
    WorkspaceArchive withCollages(File parent){collageHome=parent;return this;}
    WorkspaceArchive(File home,File data,File temp,SharedPreferences settings){
        root=home;collageHome=home;privateDir=data;cache=temp;prefs=settings;
    }
    static final String[] folders={"projects","favourites","sent"};
    static boolean valid(String p){
        return p.matches("collages/([0-9]{12,20}/(board[.]json|([0-9]|1[01])[.]png)|images/[a-f0-9]{64}[.]png)")||
            p.matches("projects/[0-9]{12,20}\\.(png|json|thumb)")||
            p.matches("(sent|favourites)/[a-f0-9-]+\\.e13(\\.meta)?")||
            p.equals("lut/"+PlusPack.NAME)||p.equals("settings/data.json");
    }
    static boolean allowed(String k){
        return k.matches("(other\\.|ringlet\\.)?panel\\..+|camera\\.(skipper|ringlet|other)|ink[0-9]+|frameFeedback\\.(skipper|ringlet)")||
            Arrays.asList("flutterPresets","frameWorkspaces","profileNotes","defaultProfile","hardware","projectTags",
                "libraryBrowse","measured","mix51","measurementCount","derivativeBasePreference","advanced","fast","keep",
                "appearance","languageCode","highContrast","confirmSend","calibrationOff","proEdit","reviewAuto","learnAuto",
                "autoPreference","autoLocks","autoSpeed","renderBudget","animationMode","startupAnimation","projectLimit","sentLimit").contains(k);
    }
    static void copy(InputStream in,OutputStream out,long max)throws IOException{
        byte[] buf=new byte[65536];int n;
        while((n=in.read(buf))!=-1){max-=n;if(max<0)throw new IOException("Archive size limit");out.write(buf,0,n);}
    }
    void add(ZipOutputStream out,File f,String name)throws Exception{
        if(!valid(name)||!f.isFile())return;
        out.putNextEntry(new ZipEntry(name));
        try(InputStream in=new FileInputStream(f)){copy(in,out,512L<<20);}
        out.closeEntry();
    }
    private static boolean linked(File file)throws IOException{
        // Parent paths may contain Windows short names. Check each component
        // against its resolved parent instead of comparing path spellings.
        if(Files.isSymbolicLink(file.toPath()))return true;
        if(!file.exists())return false;
        File parent=file.getAbsoluteFile().getParentFile().getCanonicalFile();
        return !file.getCanonicalFile().equals(new File(parent,file.getName()))||
            Files.readAttributes(file.toPath(),java.nio.file.attribute.BasicFileAttributes.class,
                java.nio.file.LinkOption.NOFOLLOW_LINKS).isOther();
    }
    private File safeCollage(String path)throws IOException{
        if(!path.startsWith("collages/")||!valid(path))throw new IOException("Invalid collage entry");
        File cursor=collageHome;
        for(String part:path.split("/")){
            cursor=new File(cursor,part);
            if(linked(cursor))
                throw new IOException("Unexpected collage link");
        }
        return cursor;
    }
    private static String digest(File file)throws Exception{
        java.security.MessageDigest hash=java.security.MessageDigest.getInstance("SHA-256");
        try(InputStream in=new FileInputStream(file)){
            byte[] buf=new byte[65536];int n;
            while((n=in.read(buf))!=-1)hash.update(buf,0,n);
        }
        StringBuilder hex=new StringBuilder();
        for(byte b:hash.digest())hex.append(String.format(Locale.ROOT,"%02x",b&255));
        return hex.toString();
    }
    private static List<String> references(String path,File board)throws Exception{
        if(!board.isFile()||board.length()>(16L<<20))throw new IOException("Missing collage");
        JSONObject data=new JSONObject(new String(Files.readAllBytes(board.toPath()),"UTF-8"));
        int v=data.getInt("version"),count=data.getInt("count");
        if(v<1||v>3||count<2||count>12||data.getJSONArray("photos").length()!=count||
           (v==3&&data.getJSONArray("images").length()!=count))throw new IOException("Invalid collage");
        List<String> refs=new ArrayList<>();
        for(int i=0;i<count;i++){
            String ref=v==3?"collages/images/"+data.getJSONArray("images").getString(i)+".png":
                path.substring(0,path.lastIndexOf('/')+1)+i+".png";
            if(!valid(ref)||v==3&&!ref.matches("collages/images/[a-f0-9]{64}[.]png"))throw new IOException("Invalid collage image");
            refs.add(ref);
        }
        return refs;
    }
    private static void checkImage(String ref,File image)throws Exception{
        if(image==null||!image.isFile()||image.length()==0||
            ref.startsWith("collages/images/")&&!ref.equals("collages/images/"+digest(image)+".png"))
            throw new IOException("Missing or damaged collage photo");
    }
    private void saveCollages(ZipOutputStream out)throws Exception{
        File folder=new File(collageHome,"collages");
        if(!folder.exists())return;
        if(linked(folder))throw new IOException("Linked collage folder");
        File[] dirs=folder.listFiles();
        if(dirs==null)throw new IOException("Cannot list collages");
        Set<String> written=new HashSet<>();
        for(File dir:dirs){
            if(!dir.getName().matches("[0-9]{12,20}"))continue;
            if(dir.isDirectory()&&Arrays.equals(dir.list(),new String[0]))continue;
            String path="collages/"+dir.getName()+"/board.json";
            File board=safeCollage(path);
            for(String ref:references(path,board))if(written.add(ref)){
                File image=safeCollage(ref);checkImage(ref,image);add(out,image,ref);
            }
            add(out,board,path);
        }
    }
    void save(OutputStream stream)throws Exception{save(stream,null);}
    void save(OutputStream stream,List<String> groups)throws Exception{
        try(ZipOutputStream out=new ZipOutputStream(new BufferedOutputStream(stream))){
            JSONObject data=new JSONObject();
            if(groups==null||groups.contains("settings"))for(Map.Entry<String,?> e:prefs.getAll().entrySet())if(allowed(e.getKey())&&
                (e.getValue() instanceof String||e.getValue() instanceof Integer||e.getValue() instanceof Boolean))
                data.put(e.getKey(),e.getValue());
            if((groups==null||groups.contains("settings"))&&prefs.contains("autoLocks"))data.put("autoLocks",new org.json.JSONArray(prefs.getStringSet("autoLocks",Collections.emptySet())));
            out.putNextEntry(new ZipEntry("settings/data.json"));
            out.write(data.toString().getBytes("UTF-8"));out.closeEntry();
            for(String dir:folders){
                if(groups!=null&&!groups.contains(dir))continue;
                File[] files=new File(root,dir).listFiles();
                if(files!=null)for(File f:files)add(out,f,dir+"/"+f.getName());
            }
            if(groups==null||groups.contains("collages"))saveCollages(out);
            if(groups==null||groups.contains("lut"))add(out,new File(privateDir,PlusPack.NAME),"lut/"+PlusPack.NAME);
            out.putNextEntry(new ZipEntry("OpenReflection-v1"));out.closeEntry();
        }
    }
    void restore(InputStream stream,List<String> groups)throws Exception{
        File stage=Files.createTempDirectory(cache.toPath(),"restore").toFile();
        Map<String,File> files=new LinkedHashMap<>();
        List<File> installed=new ArrayList<>();
        try(ZipInputStream in=new ZipInputStream(new BufferedInputStream(stream))){
            long left=4L<<30;
            while(true){
                ZipEntry entry=in.getNextEntry();
                if(entry==null)throw new IOException("Incomplete backup");
                String path=entry.getName();
                if(path.equals("OpenReflection-v1")){
                    if(in.read()!=-1||in.getNextEntry()!=null)throw new IOException("Invalid archive footer");
                    break;
                }
                if(!valid(path)||files.containsKey(path)||files.size()>=50000)throw new IOException("Invalid backup");
                File temp=new File(stage,"item"+files.size());files.put(path,temp);
                try(OutputStream out=new FileOutputStream(temp)){
                    copy(in,out,Math.min(left,path.endsWith(".json")?16L<<20:512L<<20));
                }
                left-=temp.length();
            }
            if(!files.containsKey("settings/data.json"))throw new IOException("Missing settings");
            Set<String> referenced=new HashSet<>();
            if(groups.contains("collages")){
                for(String path:files.keySet())if(path.endsWith("/board.json")){
                    for(String ref:references(path,files.get(path)))if(referenced.add(ref))checkImage(ref,files.get(ref));
                }
            }
            SharedPreferences.Editor edit=prefs.edit();
            Map<File,File> pending=new LinkedHashMap<>();
            for(Map.Entry<String,File> e:files.entrySet()){
                String path=e.getKey();File f=e.getValue();
                if(!groups.contains(path.split("/")[0]))continue;
                if(path.equals("settings/data.json")){
                    JSONObject data=new JSONObject(new String(Files.readAllBytes(f.toPath()),"UTF-8"));
                    Iterator<String> keys=data.keys();
                    while(keys.hasNext()){
                        String k=keys.next();if(!allowed(k))continue;
                        Object value=data.get(k);
                        if(k.equals("autoLocks")){
                            org.json.JSONArray locks=data.getJSONArray(k);
                            Set<String> restored=new HashSet<>();
                            for(int i=0;i<locks.length();i++)restored.add(locks.getString(i));
                            if(prefs.contains(k)&&!restored.equals(prefs.getAll().get(k)))throw new IOException("Conflicting Auto locks");
                            edit.putStringSet(k,restored);continue;
                        }
                        boolean flag=Arrays.asList("measured","mix51","advanced","fast","keep","highContrast","confirmSend","calibrationOff","proEdit","reviewAuto","learnAuto","startupAnimation").contains(k);
                        boolean number=k.startsWith("ink")||Arrays.asList("measurementCount","projectLimit","sentLimit").contains(k);
                        if(flag?!(value instanceof Boolean):number?!(value instanceof Integer):!(value instanceof String))throw new IOException("Invalid setting type");
                        if(k.equals("animationMode")&&!Arrays.asList("Off","Minimal","Adaptive","Full").contains(value))
                            throw new IOException("Invalid animation mode");
                        if(Arrays.asList("flutterPresets","frameWorkspaces","profileNotes","projectTags","libraryBrowse").contains(k))new JSONObject((String)value);
                        if(prefs.contains(k)&&!value.equals(prefs.getAll().get(k)))throw new IOException("Setting already exists: "+k);
                        if(value instanceof String)edit.putString(k,(String)value);
                        else if(value instanceof Integer)edit.putInt(k,(int)value);
                        else if(value instanceof Boolean)edit.putBoolean(k,(boolean)value);
                        else throw new IOException("Invalid setting");
                    }
                    continue;
                }
                if(path.startsWith("lut/")){
                    try(InputStream lut=new FileInputStream(f)){PlusPack.install(stage,lut);}
                    if(!new File(stage,PlusPack.NAME).delete())throw new IOException("LUT verification failed");
                }
                if(path.endsWith(".meta")){
                    if(!files.containsKey(path.substring(0,path.length()-5))||f.length()>(16L<<20))throw new IOException("Invalid photo metadata");
                    new JSONObject(new String(Files.readAllBytes(f.toPath()),"UTF-8"));
                }
                if(path.startsWith("projects/")){
                    String base=path.substring(0,path.lastIndexOf('.'));
                    for(String ext:new String[]{".png",".json"})if(!files.containsKey(base+ext))throw new IOException("Incomplete project");
                    if(path.endsWith(".json"))new JSONObject(new String(Files.readAllBytes(f.toPath()),"UTF-8")).getJSONObject("edit");
                }
                if(path.startsWith("collages/")){
                    if(!path.endsWith("/board.json")&&!referenced.contains(path))throw new IOException("Unreferenced collage photo");
                    File target=safeCollage(path);
                    if(path.startsWith("collages/images/")&&target.exists()){checkImage(path,target);continue;}
                    if(target.exists())throw new IOException("Collage already exists");
                    pending.put(f,target);continue;
                }
                File dest=path.startsWith("lut/")?new File(privateDir,PlusPack.NAME):new File(root,path);
                if(dest.exists()||new File(dest+".bak").exists())throw new IOException("Already exists: "+path);
                pending.put(f,dest);
            }
            for(boolean manifests:new boolean[]{false,true})for(Map.Entry<File,File> e:pending.entrySet()){
                if(e.getValue().getName().equals("board.json")!=manifests)continue;
                File dest=e.getValue();dest.getParentFile().mkdirs();
                Files.move(e.getKey().toPath(),dest.toPath());installed.add(dest);
            }
            if(!edit.commit())throw new IOException("Settings not saved");
        }catch(Exception err){for(File f:installed)f.delete();throw err;}
        finally{new File(stage,PlusPack.NAME).delete();for(File f:files.values())f.delete();stage.delete();}
    }
}
