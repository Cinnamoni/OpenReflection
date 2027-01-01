// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import io.flutter.plugin.common.MethodCall;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;
import org.json.*;

import static org.openreflection.handoff.DesktopFiles.writeWorkspace;

/** Persistent batch queue and incremental checkpoints owned by the studio worker. */
final class DesktopBatchService {
    private final File home;
    DesktopBatchService(File home){this.home=home;}
    private static final int BATCH_QUEUE_BYTES=4*1024*1024;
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
    Object action(MethodCall m)throws IOException{
        switch(m.method){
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
            default:throw new IllegalArgumentException("Unknown queue command");
        }
    }
}
