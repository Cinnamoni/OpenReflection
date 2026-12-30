// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.function.Function;
import org.json.JSONObject;

/** Produce the existing newline-delimited JSON/Base64 envelope without a
 * whole-size encoded string and second JSON/UTF-8 materialization for the
 * common large, single preview payload. Ownership stays with the caller
 * until the synchronous reply finishes. Unsupported shapes use old encoding.
 */
final class DesktopPreviewReply {
    private DesktopPreviewReply(){}
    static final int MIN_BYTES=64*1024;
    private static final String SLOT="__or_preview_payload_slot_27b9203f__";

    static boolean tryWrite(OutputStream out,long id,Object value,Function<Object,Object> encode)throws IOException{
        byte[] bytes;
        Object skeleton;
        JSONObject slot=new JSONObject().put("__or_bytes",SLOT);
        if(value instanceof byte[] direct){
            bytes=direct;
            if(bytes.length<MIN_BYTES)return false;
            skeleton=slot;
        }else if(value instanceof Map<?,?> map&&map.get("bytes") instanceof byte[] direct){
            bytes=direct;
            if(bytes.length<MIN_BYTES)return false;
            // Copy only the shallow metadata map. The owner of all byte
            // buffers remains unchanged. Other fields use the old encoder.
            var fields=new LinkedHashMap<Object,Object>(map);
            fields.put("bytes",slot);
            skeleton=fields;
        }else return false;
        // Serialize metadata before writing any part of the response. A
        // collision (including user-supplied strings) falls back safely.
        String envelope=new JSONObject().put("id",id).put("result",encode.apply(skeleton)).toString();
        int index=envelope.indexOf(SLOT);
        if(index<1||index!=envelope.lastIndexOf(SLOT)||
                envelope.charAt(index-1)!='\"'||envelope.charAt(index+SLOT.length())!='\"')return false;
        // Prepare bounded buffers and metadata before emitting the line.
        byte[] prefix=envelope.substring(0,index).getBytes(StandardCharsets.UTF_8);
        byte[] suffix=envelope.substring(index+SLOT.length()).getBytes(StandardCharsets.UTF_8);
        byte[] newline=System.lineSeparator().getBytes(StandardCharsets.US_ASCII);
        var buffer=new BufferedOutputStream(out,64*1024);
        // Base64 close writes final padding, but must not close stdio or the
        // enclosing line. The fixed buffer coalesces small encoder writes.
        try(OutputStream encoded=Base64.getEncoder().wrap(new OutputStream(){
            @Override public void write(int v)throws IOException{buffer.write(v);}
            @Override public void write(byte[] v,int off,int len)throws IOException{buffer.write(v,off,len);}
        })){
            buffer.write(prefix);
            encoded.write(bytes);
        }
        buffer.write(suffix);
        buffer.write(newline);
        buffer.flush();
        return true;
    }

    static final int MAX_BINARY_BYTES=16*1024*1024;
    static final int MAX_BINARY_HEADER=64*1024;
    /** Experimental raw payload: one complete JSON line then exactly length
     * bytes. Prepare all metadata before writing, and fall back before any
     * partial emission. No temporary file, shared lifetime or reopened path. */
    static boolean tryWriteBinary(OutputStream out,long id,Object value,Function<Object,Object> encode)throws IOException{
        if(!(value instanceof Map<?,?> map)||!(map.get("bytes") instanceof byte[] png)||
            png.length<MIN_BYTES||png.length>MAX_BINARY_BYTES)return false;
        var fields=new LinkedHashMap<Object,Object>(map);
        fields.remove("bytes");
        byte[] header=(new JSONObject().put("id",id).put("binaryPreview",png.length)
            .put("result",encode.apply(fields)).toString()+"\n").getBytes(StandardCharsets.UTF_8);
        if(header.length>MAX_BINARY_HEADER)return false;
        out.write(header);out.write(png);out.flush();
        return true;
    }

    static void selfTest(Function<Object,Object> encode)throws IOException{
        byte[] small={1,2,3};
        var random=new Random(151);
        for(int length:new int[]{MIN_BYTES,MIN_BYTES+1,MIN_BYTES+2,800_003}){
            byte[] input=new byte[length];random.nextBytes(input);
            for(Object value:new Object[]{input,Map.of("bytes",input,"thumb",small,"label","雪 \\\"\nline", "width",1200,"cached",true,"metrics",List.of(1,"é",false))}){
                byte[] original=input.clone();
                var output=new ByteArrayOutputStream();
                if(!tryWrite(output,17,value,encode))throw new AssertionError("Preview stream missing");
                var actual=new JSONObject(output.toString(StandardCharsets.UTF_8));
                var expected=new JSONObject().put("id",17).put("result",encode.apply(value));
                if(!expected.similar(actual)||!Arrays.equals(original,input))throw new AssertionError("Preview reply parity");
                var encoded=actual.getJSONObject("result");
                if(value instanceof Map)encoded=encoded.getJSONObject("bytes");
                if(!Arrays.equals(input,Base64.getDecoder().decode(encoded.getString("__or_bytes"))))throw new AssertionError("Preview reply bytes");
                // Subsequent replies must remain writable, not close stdout.
                if(!tryWrite(output,18,input,encode))throw new AssertionError("Next preview stream missing");
                if(output.toString(StandardCharsets.UTF_8).lines().count()!=2)throw new AssertionError("Preview line framing");
            }
        }
        byte[] large=new byte[MIN_BYTES];
        for(Object unsupported:new Object[]{new byte[0],small,List.of(large),Map.of("different",large),Map.of("bytes",large,"label",SLOT)}){
            var output=new ByteArrayOutputStream();
            if(tryWrite(output,19,unsupported,encode)||output.size()!=0)throw new AssertionError("Preview fallback wrote data");
        }
    }
}
