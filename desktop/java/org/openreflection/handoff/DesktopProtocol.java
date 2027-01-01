// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import org.json.*;

/** Framing, typed JSON values and synchronized writes on the renderer pipe. */
final class DesktopProtocol {
    static Object decode(Object v){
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
    static synchronized void reply(long id,Object result,Throwable error){
        reply(id,result,error,false);
    }
    static synchronized void reply(long id,Object result,Throwable error,boolean binary){
        if(error==null){
            if(binary){
                try{if(DesktopPreviewReply.tryWriteBinary(System.out,id,result instanceof byte[] bytes?Map.of("bytes",bytes,"rawImage",true):result,DesktopProtocol::encode))return;}
                catch(IOException failed){throw new UncheckedIOException(failed);}
            }
            try{if(DesktopPreviewReply.tryWrite(System.out,id,result,DesktopProtocol::encode))return;}
            catch(IOException failed){throw new UncheckedIOException(failed);}
        }
        JSONObject response=new JSONObject().put("id",id);
        if(error==null)response.put("result",encode(result));
        else response.put("error",error.getMessage()==null?error.toString():error.getMessage());
        System.out.println(response);System.out.flush();
    }
    static JSONObject readRequest(InputStream in)throws IOException{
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
    static void event(long id,String key,Object value){
        event(new JSONObject().put("id",id).put(key,value));
    }
    static synchronized void event(JSONObject data){
        System.out.println(data);
        System.out.flush();
    }
}
