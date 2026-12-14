package org.openreflection.handoff;
import java.util.Locale;

final class Picker {
 static String group(int tab,String name){
  String s=name.toLowerCase(Locale.ROOT);
  if(tab==1){
   switch(s){
    case "default":case "standard":return "Essentials";
    case "lab full":case "rgb full":case "lab errrgb full":return "Colour models";
    case "anime":case "manga":case "painting":case "watercolour":case "comics":case "kuwahara":return "Illustration";
    case "document":case "orchid":case "neon":case "night":return "Specialty";
    default:return "Photography";
   }
  }
  if(tab==4){
   if(s.contains("bayer")||s.contains("triple")||s.contains("checker")||s.equals("tetrahedral"))return "Ordered";
   if(s.startsWith("sierra")||s.contains("diffusion"))return "Diffusion";
   switch(s){
    case "default":case "profile":case "no dithering":case "pure 6":return "Essentials";
    case "floyd–steinberg":case "serpentine":case "atkinson":case "stucki":case "oklab":case "gradient":return "Diffusion";
    case "dot tone":case "halftone":case "stippling":case "clustered 3 colors (white)":case "coarsefine (dens 30)":return "Print";
    default:return "Patterns";
   }
  }
  return "";
 }
 static String clean(String s){
  return s.toLowerCase(Locale.ROOT).replace("×","x").replace("→","to").replaceAll("[^a-z0-9]","");
 }
 static boolean match(String text,String query){
  if(query.trim().isEmpty())return true;
  for(String part:query.split("\\s+"))if(!text.contains(clean(part)))return false;
  return true;
 }
}
