package org.openreflection.handoff;
public class LookCheck {
 public static void main(String[] args){
  Panel[] panels=new Panel[3];
  for(Profile p:Profile.values())for(int k=0;k<6;k++){
   Look a=new Look();a.auto=false;a.mode=k;a.profile=p;a.sat=77;a.bright=-11;a.contrast=81;a.strength=64;
   a.pc=k==4;a.block=8;a.lightCurve=true;a.wr=-7;a.wg=12;a.wb=0;a.sharp=105;a.clarity=66;a.lanczos=false;
   a.setEdges(82);
   String saved=Look.encodeLook(a);Look b=new Look();
   Look.restore(b,saved,panels);assert saved.equals(Look.encodeLook(b));assert b.edges()==82;
   a.mode=8;Look.restore(b,Look.encodeLook(a),panels);assert b.auto&&b.mode==0;
  }
  System.out.println("Saved settings round-trip and missing calibration fallback passed");
 }
}
