// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;
import org.json.*;

import static org.openreflection.handoff.DesktopFiles.writeWorkspace;

/** Windows-only Library ratings and colour labels. */
final class DesktopLibraryService {
    private final File home;
    private final java.util.function.Supplier<LibraryStore> store;
    DesktopLibraryService(File home,java.util.function.Supplier<LibraryStore> store){
        this.home=home;this.store=store;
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
            new Projects(home).file(id,".png").isFile():store.get().image(kind.equals("favorite"),id).isFile();
    }
    private static int classificationRating(Object value){
        if(!(value instanceof Integer||value instanceof Long))
            throw new IllegalArgumentException("Invalid star rating");
        long rating=((Number)value).longValue();
        if(rating<0||rating>5)throw new IllegalArgumentException("Invalid star rating");
        return (int)rating;
    }
    private File classificationFile(){return new File(home,"desktop-library-classification.json");}
    JSONObject loadClassification()throws IOException{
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
    String saveClassification(String json)throws IOException{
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
}
