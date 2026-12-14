package org.openreflection.handoff;
import java.io.*;
import java.util.zip.*;

// E13 and 4-bit indexed PNG both pack the left pixel in the high nibble.
final class InkPng {
 private static void chunk(DataOutputStream out,String name,byte[] data)throws IOException{
  CRC32 crc=new CRC32();byte[] type=name.getBytes("US-ASCII");crc.update(type);crc.update(data);
  out.writeInt(data.length);out.write(type);out.write(data);out.writeInt((int)crc.getValue());
 }
 static void write(OutputStream stream,byte[] raw)throws IOException{
  if(raw.length!=Studio.SIZE)throw new IOException("Invalid raster length");
  DataOutputStream out=new DataOutputStream(stream);
  out.writeLong(0x89504e470d0a1a0aL);
  ByteArrayOutputStream bytes=new ByteArrayOutputStream();
  DataOutputStream header=new DataOutputStream(bytes);
  header.writeInt(Photo.W);header.writeInt(Photo.H);
  header.write(new byte[]{4,3,0,0,0});
  chunk(out,"IHDR",bytes.toByteArray());bytes.reset();
  byte[] palette=new byte[18],mapping=new byte[16];
  java.util.Arrays.fill(mapping,(byte)-1);
  for(int i=0;i<Photo.palette.length;i++){
   mapping[Photo.codes[i]]=(byte)i;
   for(int n=0;n<3;n++)palette[i*3+n]=(byte)(Photo.palette[i]>>(16-8*n));
  }
  chunk(out,"PLTE",palette);
  try(DeflaterOutputStream z=new DeflaterOutputStream(bytes)){
   byte[] line=new byte[1+Photo.W/2];int index=0;
   for(int y=0;y<Photo.H;y++){
    for(int x=1;x<line.length;x++){
     int pair=raw[index++]&255,a=mapping[pair>>4],b=mapping[pair&15];
     if(a<0||b<0)throw new IOException("Unknown ink");
     line[x]=(byte)(a<<4|b);
    }
    z.write(line);
   }
  }
  chunk(out,"IDAT",bytes.toByteArray());chunk(out,"IEND",new byte[0]);out.flush();
 }
}
