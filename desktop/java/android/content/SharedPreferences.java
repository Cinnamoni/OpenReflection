// SPDX-License-Identifier: GPL-3.0-only
package android.content;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import org.json.*;
import android.util.AtomicFile;

/** Minimal persistent preference adapter for the desktop host. */
public final class SharedPreferences {
    private final AtomicFile file;
    private Map<String,Object> data=new HashMap<>();
    public SharedPreferences(File path)throws IOException{
        file=new AtomicFile(path);
        if(path.exists())data=new JSONObject(new String(file.readFully(),StandardCharsets.UTF_8)).toMap();
    }
    public synchronized Map<String,?> getAll(){
        Map<String,Object> copy=new HashMap<>(data);
        copy.replaceAll((k,v)->v instanceof Collection?new HashSet<>((Collection<?>)v):v);return copy;
    }
    public synchronized boolean contains(String k){return data.containsKey(k);}
    public synchronized String getString(String k,String fallback){Object v=data.get(k);return v instanceof String?(String)v:fallback;}
    public synchronized int getInt(String k,int fallback){Object v=data.get(k);return v instanceof Number?((Number)v).intValue():fallback;}
    public synchronized float getFloat(String k,float fallback){Object v=data.get(k);return v instanceof Number?((Number)v).floatValue():fallback;}
    public synchronized boolean getBoolean(String k,boolean fallback){Object v=data.get(k);return v instanceof Boolean?(Boolean)v:fallback;}
    public synchronized Set<String> getStringSet(String k,Set<String> fallback){
        Object v=data.get(k);if(!(v instanceof Collection))return new HashSet<>(fallback);
        Set<String> s=new HashSet<>();for(Object item:(Collection<?>)v)if(item instanceof String)s.add((String)item);return s;
    }
    public Editor edit(){return new Editor();}
    public final class Editor {
        private final Map<String,Object> changes=new HashMap<>();
        public Editor putString(String k,String v){changes.put(k,v);return this;}
        public Editor putInt(String k,int v){changes.put(k,v);return this;}
        public Editor putFloat(String k,float v){changes.put(k,v);return this;}
        public Editor putBoolean(String k,boolean v){changes.put(k,v);return this;}
        public Editor putStringSet(String k,Set<String> v){changes.put(k,new ArrayList<>(v));return this;}
        public Editor remove(String k){changes.put(k,null);return this;}
        public void apply(){if(!commit())throw new IllegalStateException("Could not save preferences");}
        public boolean commit(){
            synchronized(SharedPreferences.this){
                Map<String,Object> next=new HashMap<>(data);
                for(var e:changes.entrySet())if(e.getValue()==null)next.remove(e.getKey());else next.put(e.getKey(),e.getValue());
                FileOutputStream out=null;
                try{out=file.startWrite();out.write(new JSONObject(next).toString().getBytes(StandardCharsets.UTF_8));file.finishWrite(out);data=next;return true;}
                catch(IOException e){if(out!=null)file.failWrite(out);return false;}
            }
        }
    }
}
