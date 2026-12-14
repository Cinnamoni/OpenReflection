package org.openreflection.handoff;
final class TransferProgress {
 // Count compressed image bytes only. A part starts with the command and field headers.
 static int percent(int total,int part,int length,int writes,int limit){
  if(total<=0||part<0||writes<=0||limit<2)return 0;
  long base=(long)part*Photo.PART;
  if(base>=total)return 99;
  int payload=(int)Math.min(Photo.PART,total-base);
  int overhead=length-payload;
  long done=Math.max(0,Math.min(length,(long)writes*(limit-1))-overhead);
  return (int)Math.min(99,100*(base+done)/total);
 }
 static String outcome(String reason){
  if(reason.equals("Stopped."))return "Transfer stopped";
  if(reason.startsWith("Paused."))return "Transfer paused. Tap Send to try again.";
  if(reason.startsWith("No NFC")||reason.startsWith("NFC"))return "Tap again near the frame’s NFC corner.";
  if(reason.contains("authentication"))return "Couldn’t get permission to send to this frame.";
  if(reason.startsWith("Disconnected")||reason.contains("timeout")||reason.contains("timed out"))return "Connection lost. Move closer and try again.";
  return "Couldn’t send this photo. Try again.";
 }
}
