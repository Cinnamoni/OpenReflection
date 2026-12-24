// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.file.*;
import java.util.Arrays;

/** Read RGB triples and emit six coverage counts plus adjacent ink changes. */
final class SpectraBench {
    public static void main(String[] args) throws IOException {
        Panel panel=CameraLut.imported(Files.readAllBytes(Path.of(args[0])));
        int[] pixels=new int[256];
        DataOutputStream out=new DataOutputStream(new BufferedOutputStream(System.out));
        for(int r;(r=System.in.read())>=0;){
            int g=System.in.read(),b=System.in.read();
            if(b<0)throw new EOFException();
            Arrays.fill(pixels,0xff000000|r<<16|g<<8|b);
            panel.diffuse(pixels,100,0,16,false,false);
            int[] counts=new int[6];
            int changes=0;
            for(int i=0;i<256;i++){
                int n=0;
                while(Photo.palette[n]!=pixels[i])n++;
                counts[n]++;
                if(i>=16&&pixels[i]!=pixels[i-16])changes++;
                if(i%16!=0&&pixels[i]!=pixels[i-1])changes++;
            }
            for(int n:new int[]{0,1,2,3,5,4})out.writeShort(counts[n]);
            out.writeShort(changes);
        }
        out.flush();
    }
}
