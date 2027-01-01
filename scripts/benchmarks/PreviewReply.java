// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import com.sun.management.ThreadMXBean;
import java.awt.image.BufferedImage;
import java.io.*;
import java.lang.management.ManagementFactory;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.*;
import javax.imageio.ImageIO;
import org.json.JSONObject;

/** Isolated Java reply-encoding benchmark, not renderer/pipe/GPU timing. */
public final class PreviewReply {
    private static final class Sink extends OutputStream{
        long bytes;
        @Override public void write(int b){bytes++;}
        @Override public void write(byte[] b,int off,int len){bytes+=len;}
    }
    private static void oldReply(PrintStream output,Object value){
        output.println(new JSONObject().put("id",1).put("result",DesktopProtocol.encode(value)));
        output.flush();
    }
    private static void streamedReply(PrintStream output,Object value)throws IOException{
        if(!DesktopPreviewReply.tryWrite(output,1,value,DesktopProtocol::encode))throw new AssertionError("Expected streaming");
    }
    private static byte[] payload()throws IOException{
        var image=new BufferedImage(1200,1600,BufferedImage.TYPE_INT_RGB);
        var rng=new Random(151);
        int[] colors={0x000000,0xffffff,0xd7b600,0xb42120,0x214ca0,0x397b42};
        for(int y=0;y<image.getHeight();y++)for(int x=0;x<image.getWidth();x++)image.setRGB(x,y,colors[rng.nextInt(colors.length)]);
        var buffer=new ByteArrayOutputStream();ImageIO.write(image,"PNG",buffer);return buffer.toByteArray();
    }
    private static long percentile(long[] values,double p){
        var copy=values.clone();Arrays.sort(copy);return copy[(int)Math.ceil(p*copy.length)-1];
    }
    private static byte[] encoded(Object value,boolean streaming)throws IOException{
        var out=new ByteArrayOutputStream();
        try(var print=new PrintStream(out,true,StandardCharsets.UTF_8)){
            if(streaming)streamedReply(print,value);else oldReply(print,value);
        }
        return out.toByteArray();
    }
    private static void bench(String name,Object value,byte[] raw,int iterations,ThreadMXBean allocations)throws Exception{
        var old=encoded(value,false);var next=encoded(value,true);
        var a=new JSONObject(new String(old,StandardCharsets.UTF_8));var b=new JSONObject(new String(next,StandardCharsets.UTF_8));
        if(!a.similar(b)||old.length!=next.length)throw new AssertionError("JSON parity");
        JSONObject result=b.getJSONObject("result");if(value instanceof Map)result=result.getJSONObject("bytes");
        if(!Arrays.equals(raw,Base64.getDecoder().decode(result.getString("__or_bytes"))))throw new AssertionError("PNG parity");
        var times=new long[2][iterations];var sizes=new long[2][iterations];
        var sink=new Sink();var out=new PrintStream(sink,true,StandardCharsets.UTF_8);
        long thread=Thread.currentThread().getId();
        for(int pair=-5;pair<iterations;pair++)for(int j=0;j<2;j++){
            int mode=(pair+j)&1;
            long previous=sink.bytes,allocated=allocations.getThreadAllocatedBytes(thread),start=System.nanoTime();
            if(mode==0)oldReply(out,value);else streamedReply(out,value);
            long elapsed=System.nanoTime()-start,used=allocations.getThreadAllocatedBytes(thread)-allocated;
            if(sink.bytes-previous!=old.length)throw new AssertionError("Output length mismatch");
            if(pair>=0){times[mode][pair]=elapsed;sizes[mode][pair]=used;}
        }
        for(int i=0;i<2;i++){
            double throughput=raw.length*iterations/(Arrays.stream(times[i]).sum()/1e9)/(1024*1024);
            System.out.printf(Locale.ROOT,"%s %s median_ms=%.3f p95_ms=%.3f MiB_s=%.2f allocated_median_bytes=%d reply_bytes=%d%n",
                name,i==0?"base64-json":"streamed",percentile(times[i],.5)/1e6,percentile(times[i],.95)/1e6,throughput,percentile(sizes[i],.5),old.length);
        }
    }
    public static void main(String[] args)throws Exception{
        int iterations=args.length==0?40:Integer.parseInt(args[0]);if(iterations<10)throw new IllegalArgumentException("Use at least 10 pairs");
        if(!(ManagementFactory.getThreadMXBean() instanceof ThreadMXBean allocation)||!allocation.isThreadAllocatedMemorySupported())
            throw new IllegalStateException("JVM allocation counter unavailable");
        allocation.setThreadAllocatedMemoryEnabled(true);
        byte[] raw=payload();System.out.println("PNG bytes="+raw.length+" sha256="+HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(raw))+" pairs="+iterations);
        bench("direct",raw,raw,iterations,allocation);
        bench("render-map",Map.of("bytes",raw,"width",1200,"cached",false,"processing",85,"display",12,"thumb",new byte[137]),raw,iterations,allocation);
    }
}
