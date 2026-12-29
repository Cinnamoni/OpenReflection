// SPDX-License-Identifier: GPL-3.0-only
import java.awt.image.BufferedImage;
import javax.imageio.ImageIO;
import java.io.*;
import java.nio.*;
import java.nio.channels.FileChannel;
import java.nio.file.*;
import java.util.*;
import java.security.MessageDigest;

/** Benchmark-only producer. No production worker or data directory is used. */
class PreviewTransport {
    public static void main(String[] args) throws Exception {
        var image = new BufferedImage(1200,1600,BufferedImage.TYPE_INT_RGB);
        int[] inks={0x303030,0xe0e0e0,0xe0c040,0xb04040,0x405880,0x407048};
        var rand=new Random(8241);
        for(int y=0;y<1600;y++)for(int x=0;x<1200;x++){
            int region=(x/80+y/120)%6;
            image.setRGB(x,y,inks[rand.nextInt(4)==0?rand.nextInt(6):region]);
        }
        var bytes=new ByteArrayOutputStream();
        if(!ImageIO.write(image,"PNG",bytes))throw new IOException("PNG encoder unavailable");
        byte[] png=bytes.toByteArray();
        var hash=HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(png));
        try(var channel=FileChannel.open(Path.of(args[0]),StandardOpenOption.READ,StandardOpenOption.WRITE);
            var in=new BufferedReader(new InputStreamReader(System.in,java.nio.charset.StandardCharsets.UTF_8));
            var out=new BufferedWriter(new OutputStreamWriter(System.out,java.nio.charset.StandardCharsets.UTF_8))){
            if(channel.size()<png.length)throw new IOException("Mapping buffer too small");
            var map=channel.map(FileChannel.MapMode.READ_WRITE,0,png.length);
            out.write(png.length+" "+hash+"\n");out.flush();
            for(String request;(request=in.readLine())!=null;){
                if(request.equals("quit"))break;
                if(request.equals("pipe")){
                    out.write("{\"__or_bytes\":\"");out.write(Base64.getEncoder().encodeToString(png));out.write("\"}\n");
                }else if(request.equals("mapped")){
                    map.position(0);map.put(png);out.write("{\"mapped\":"+png.length+"}\n");
                }else throw new IOException("Unknown benchmark command");
                out.flush();
            }
        }
    }
}
