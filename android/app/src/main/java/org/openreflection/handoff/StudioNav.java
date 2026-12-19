package org.openreflection.handoff;

final class StudioNav {
 static final String[] labels={"Frame","Adjust","Looks","Dither","Calibration","Effects"};
 static final String[] icons={"crop","sliders","layers","dots","pigments","auto"};
 static final int[][] tools={{0},{3,7},{1,2},{4},{5},{8,6}};
 static int[] initial(){int[] ids=new int[tools.length];for(int i=0;i<ids.length;i++)ids[i]=tools[i][0];return ids;}
 static int group(int tab){
  for(int i=0;i<tools.length;i++)for(int t:tools[i])if(t==tab)return i;
  return 1; // Developer adjustments
 }
 static int columns(int width,float scale){
  return width>=355&&scale<=1.12f?3:width>=310&&scale<=1.35f?2:1;
 }
 static int neutral(Look look,int tab,int detail,boolean pattern){
  if(pattern)return 16;
  if(tab==4)return 100;
  if(tab==8)return 55;
  if(tab==7&&detail==2){
   switch(look.profile){case NATURE:return 72;case ANIME:return 90;case PEOPLE:return 42;default:return 0;}
  }
  return 0;
 }
 static boolean changed(Look v,int tab){
  switch(tab){
   case 1:return v.profile!=Profile.STANDARD;
   case 2:return v.filter!=0||v.pc;
   case 3:
    for(int x:v.bands)if(x!=0)return true;
    return v.sat!=100||v.contrast!=100||v.bright!=0;
   case 4:return !v.auto||v.strength!=100;
   case 5:return v.calibration>0||v.tablesOff;
   case 7:return v.adaptiveSharp!=0||v.sharp!=0||v.clarity!=0||!v.lanczos||v.edges()!=neutral(v,7,2,false);
   case 8:return v.texture!=0;
   case 9:return v.ev!=0||v.curve!=0||v.range!=0||v.protect;
   default:return false;
  }
 }
}
