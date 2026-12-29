// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.*;
import org.json.*;

/** Windows-local saved views only. Never opens or changes an artwork. */
final class DesktopSmartCollections {
    private static final int LIMIT=100,MAX_BYTES=262144;
    private static final Set<String> ORDERS=Set.of("Recent","Oldest first","Name","Size","Date created",
        "Recently sent","Most sent","Highest rating","Colour label");
    private static final Set<String> RATINGS=Set.of("Unrated","1 star","2 stars","3 stars","4 stars","5 stars");
    private static final Set<String> LABELS=Set.of("No colour label","Red","Orange","Yellow","Green","Blue","Purple");
    private final File file;
    DesktopSmartCollections(File home){file=new File(home,"desktop-smart-collections.json");}
    private static boolean validId(String id){return id.matches("[0-9]{12,20}");}
    private static JSONObject checked(JSONObject input){
        String id=input.getString("id"),name=input.getString("name").trim(),order=input.getString("order");
        Object value=input.get("scope");
        if(!(value instanceof Integer||value instanceof Long))
            throw new IllegalArgumentException("Invalid collection scope");
        long scope=((Number)value).longValue();
        if(input.length()!=5||!validId(id)||name.isEmpty()||name.length()>80||scope<0||scope>2||
            !ORDERS.contains(order)||name.chars().anyMatch(c->c<32))
            throw new IllegalArgumentException("Invalid smart collection");
        JSONObject rules=input.getJSONObject("rules"),checked=new JSONObject();
        if(rules.length()>6)throw new IllegalArgumentException("Too many collection rules");
        for(String key:rules.keySet()){
            String rule=rules.getString(key);
            boolean valid=switch(key){
                case "Star rating"->RATINGS.contains(rule);
                case "Colour label"->LABELS.contains(rule);
                case "Favourites"->rule.equals("Favourites");
                case "Sent"->Set.of("Sent","Never sent").contains(rule);
                case "Album","Profile"->!rule.isBlank()&&rule.length()<=200&&rule.chars().noneMatch(c->c<32);
                default->false;
            };
            if(!valid)throw new IllegalArgumentException("Invalid smart collection rule");
            checked.put(key,rule);
        }
        return new JSONObject().put("id",id).put("name",name).put("scope",(int)scope).put("order",order).put("rules",checked);
    }
    private static JSONArray validate(JSONArray raw){
        if(raw.length()>LIMIT)throw new IllegalArgumentException("Too many smart collections");
        Set<String> ids=new HashSet<>(),names=new HashSet<>();
        JSONArray result=new JSONArray();
        for(int i=0;i<raw.length();i++){
            JSONObject view=checked(raw.getJSONObject(i));
            if(!ids.add(view.getString("id"))||!names.add(view.getString("name").toLowerCase(Locale.ROOT)))
                throw new IllegalArgumentException("Duplicate smart collection");
            result.put(view);
        }
        return result;
    }
    private JSONArray read()throws IOException{
        if(!file.exists())return new JSONArray();
        if(!file.isFile()||file.length()>MAX_BYTES)throw new IOException("Invalid smart collection file");
        return validate(new JSONArray(Files.readString(file.toPath())));
    }
    String load()throws IOException{return read().toString();}
    private String write(JSONArray candidate)throws IOException{
        JSONArray verified=validate(candidate);
        byte[] bytes=verified.toString().getBytes(StandardCharsets.UTF_8);
        if(bytes.length>MAX_BYTES)throw new IOException("Smart collection file too large");
        android.util.AtomicFile atomic=new android.util.AtomicFile(file);
        var out=atomic.startWrite();
        try{out.write(bytes);atomic.finishWrite(out);}
        catch(IOException|RuntimeException failure){atomic.failWrite(out);throw failure;}
        return verified.toString();
    }
    String save(String json)throws IOException{
        if(json.length()>MAX_BYTES)throw new IllegalArgumentException("Invalid smart collection");
        JSONObject view=checked(new JSONObject(json));
        JSONArray current=read(),next=new JSONArray();
        boolean replaced=false;
        for(int i=0;i<current.length();i++){
            JSONObject old=current.getJSONObject(i);
            if(old.getString("id").equals(view.getString("id"))){next.put(view);replaced=true;}
            else next.put(old);
        }
        if(!replaced)next.put(view);
        return write(next);
    }
    String remove(String id)throws IOException{
        if(!validId(id))throw new IllegalArgumentException("Invalid smart collection ID");
        JSONArray current=read(),next=new JSONArray();
        for(int i=0;i<current.length();i++){
            JSONObject view=current.getJSONObject(i);
            if(!view.getString("id").equals(id))next.put(view);
        }
        return write(next);
    }
    static void selfTest(File home)throws IOException{
        DesktopSmartCollections store=new DesktopSmartCollections(home);
        JSONObject one=new JSONObject().put("id","1234567890123456").put("name","Blue favorites")
            .put("scope",1).put("order","Highest rating").put("rules",new JSONObject().put("Colour label","Blue"));
        store.save(one.toString());
        JSONObject two=new JSONObject().put("id","1234567890123457").put("name","Studio")
            .put("scope",0).put("order","Recent").put("rules",new JSONObject().put("Album","Studio"));
        store.save(two.toString());
        String before=new DesktopSmartCollections(home).load();
        if(new JSONArray(before).length()!=2)throw new AssertionError("Smart collection round trip");
        try{store.save(two.put("name","blue favorites").toString());throw new AssertionError("Duplicate collection accepted");}
        catch(IllegalArgumentException expected){/* No update. */}
        if(!before.equals(store.load()))throw new AssertionError("Invalid collection changed file");
        one.put("rules",new JSONObject().put("Star rating","5 stars"));
        store.save(one.toString());
        JSONArray edited=new JSONArray(store.load());
        if(edited.length()!=2||!"5 stars".equals(edited.getJSONObject(0).getJSONObject("rules").getString("Star rating")))
            throw new AssertionError("Smart collection update");
        JSONArray remaining=new JSONArray(store.remove(one.getString("id")));
        if(remaining.length()!=1||!remaining.getJSONObject(0).getString("id").equals(two.getString("id")))
            throw new AssertionError("Remove view changed another view");
    }
}
