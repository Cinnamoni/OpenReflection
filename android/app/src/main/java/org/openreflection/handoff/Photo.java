// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class Photo {
 static final int W=1200,H=1600,PART=60000;
 static final int[] palette={0xff000000,0xffffffff,0xffffff00,0xffff0000,0xff0000ff,0xff00ff00};
 static final int[] codes={0,1,2,3,5,6};
 static byte[] raster(int[] pixels){
  if(pixels.length!=W*H)throw new IllegalArgumentException();
  byte[] raw=new byte[W*H/2];
  int[] row=new int[(W+2)*3],next=row.clone(),rgb=new int[3];
  for(int y=0,i=0;y<H;y++){
   FrameTools.checkpoint(y);
   for(int x=0;x<W;x++,i++){
    int pos=3*x+3;
    for(int a=0;a<3;a++)rgb[a]=Math.max(0,Math.min(255,((pixels[i]>>(16-8*a))&255)+row[pos+a]/16));
    int best=Integer.MAX_VALUE,k=0;
    for(int n=0;n<6;n++){
     int color=palette[n],r=rgb[0]-((color>>16)&255),g=rgb[1]-((color>>8)&255),b=rgb[2]-(color&255);
     int score=r*r+g*g+b*b;
     if(score<best){best=score;k=n;}
    }
    pixels[i]=palette[k];raw[i/2]|=(byte)(codes[k]<<((i&1)==0?4:0));
    for(int a=0;a<3;a++){
     int q=pos+a,e=rgb[a]-((pixels[i]>>(16-8*a))&255);
     row[q+3]+=7*e;next[q-3]+=3*e;next[q]+=5*e;next[q+3]+=e;
    }
   }
   int[] t=row;row=next;next=t;Arrays.fill(next,0);
  }
  return raw;
 }
 // Reflected CRC-16/KERMIT with initial remainder zero.
 static int crc(byte[] raw) {
  int value = 0;
  for (byte symbol : raw) {
   for (int shift = 0; shift < 8; ++shift) {
    int feedback = (value ^ (symbol >>> shift)) & 1;
    value = (value >>> 1) ^ (feedback * 0x8408);
   }
  }
  return value;
 }

 private static final class Writer extends java.io.ByteArrayOutputStream {
  int pending, width;
  void append(int value, int count) {
   pending = (pending << count) | value;
   width += count;
   while (width >= 8) {
    width -= 8;
    write(pending >>> width);
   }
  }
  byte[] finish(int checksum) {
   if (width > 0) append(0, 8 - width);
   write(checksum >>> 8);
   write(checksum);
   return toByteArray();
  }
 }

 // Use a 3-byte hash and a bounded ring of previous candidates.
 private static int bucket(byte[] input, int at) {
  return ((input[at] * 251 + input[at+1]) * 251 + input[at+2]) & 65535;
 }

 byte[] encode(byte[] raw) {
  Writer bits = new Writer();
  int[] latest = new int[65536], older = new int[2048];
  Arrays.fill(latest, -1);
  int cursor = 0;
  while (cursor < raw.length) {
   int available = Math.min(16, raw.length - cursor);
   int length = 1, distance = 0;
   if (available >= 3) {
    int candidate = latest[bucket(raw, cursor)];
    for (int tries = 0; tries < 48 && candidate >= 0 && cursor - candidate <= 2048; tries++) {
     int match = 0;
     while (match < available && raw[candidate + match] == raw[cursor + match]) match++;
     if (match >= 3 && match > length) {
      length = match;
      distance = cursor - candidate;
      if (length == available) break;
     }
     candidate = older[candidate & 2047];
    }
   }
   if (distance == 0) {
    bits.append(1, 1);
    bits.append(raw[cursor] & 255, 8);
   } else {
    bits.append(0, 1);
    bits.append(distance - 1, 11);
    bits.append(length - 1, 4);
   }
   int stop = cursor + length;
   while (cursor < stop) {
    if (cursor + 2 < raw.length) {
     int slot = bucket(raw, cursor);
     older[cursor & 2047] = latest[slot];
     latest[slot] = cursor;
    }
    cursor++;
   }
  }
  return bits.finish(crc(raw));
 }

 static int count(byte[] data) { return data.length == 0 ? 0 : 1 + (data.length - 1) / PART; }

 static byte[] message(byte[] data, int part) {
  int total = count(data);
  if (part < 0 || part > total) throw new IllegalArgumentException();
  boolean finish = part == total;
  int offset = finish ? 0 : PART * part;
  int length = finish ? 0 : Math.min(PART, data.length - offset);
  int prefix = finish ? 6 : length < 128 ? 8 : length < 256 ? 9 : 10;
  java.nio.ByteBuffer out = java.nio.ByteBuffer.allocate(prefix + length);
  out.putInt(0x05040102).putShort((short)(finish ? 10 : 6));
  if (!finish) {
   out.put((byte)6);
   if (prefix > 8) out.put((byte)(128 + prefix - 8));
   if (prefix == 10) out.put((byte)(length >>> 8));
   out.put((byte)length).put(data, offset, length);
  }
  return out.array();
 }

 static byte[] fragment(byte[] msg, int index, int limit) {
  if (limit < 2 || index < 0 || (long)index * (limit - 1) >= msg.length)
   throw new IllegalArgumentException();
  int start = index * (limit - 1);
  int length = Math.min(limit - 1, msg.length - start);
  byte[] packet = new byte[length + 1];
  packet[0] = (byte)(index % 8 + (start + length == msg.length ? 0 : 32));
  System.arraycopy(msg, start, packet, 1, length);
  return packet;
 }
}
