package org.openreflection.handoff;
final class OptionGuide {
 static String description(int tab,String name){
  if(tab==5&&name.equals("OpenInk 3"))return "Perceptual colour with measured mixtures, soft neutrals and violet detail.";
  if(tab==5)for(int i=0;i<SpectraLooks.names.length;i++)
   if(name.startsWith(SpectraLooks.names[i]))return SpectraLooks.hints[i];
  if(tab==EditorTabs.TEXTURE)for(int i=0;i<Texture.names.length;i++)if(name.equals(Texture.names[i]))return Texture.info[i];
  if(tab==4&&name.equals("Default"))return "Use Standard with default dithering. Keep calibration and image adjustments.";
  if(name.equals("Default"))return "Restore neutral settings and keep your crop.";
  if(tab==4)for(int i=0;i<Geometry.names.length;i++)if(name.equals(Geometry.names[i]))return Geometry.hints[i];
  if(tab==4)for(int i=0;i<PrintDither.names.length;i++)if(name.equals(PrintDither.names[i]))return PrintDither.hints[i];
  if(tab==4)for(int i=0;i<ExtraDither.names.length;i++)if(name.equals(ExtraDither.names[i]))return ExtraDither.hints[i];
  if(tab==1)for(Profile p:Profile.values())if(p.title.equals(name))return p.hint;
  switch(name){
   case "Profile":return "Use the selected profile’s own rendering.";
   case "Tetrahedral":return "Blend up to four inks on a fine 16 × 16 screen. Use 100% for full coverage ratios.";
   case "Dot Tone":return "Cluster ink into small printed dots.";
   case "Pure 6":return "Solid fills with protected outlines. Raise colour bias to favour hue over brightness.";
   case "No Dithering":return "Use the nearest solid ink.";
   case "Bayer 16 × 16":return "Fine ordered pattern for gradual shading.";
   case "Bayer 8 × 8":return "A repeating eight-pixel pattern.";
   case "Floyd–Steinberg":return "Spread colour error across nearby pixels.";
   case "Serpentine":return "Reverse direction on alternating rows.";
   case "Atkinson":return "High contrast and lighter fills.";
   case "Stucki":return "Spread error over a wider area.";
   case "OKLab":return "Match inks by perceived colour.";
   case "Sierra-3 RGB":return "Three-row diffusion using RGB distance.";
   case "Sierra-3 Lab":return "Three-row diffusion using Lab distance.";
   case "Sierra-3 Chroma":return "Give colour differences more weight.";
   case "OFF":return "Bypass colour tables. Camera settings stay separate.";
   case "Spectra 6":return "OpenInk balanced colour with optional camera correction.";
   case "Chroma 6":return "Stronger colour with restrained skin tones.";
   case "Silk 6":return "Gentler colour with lifted midtones.";
   case "Soft Anime":return "Gentler Silk colours for pastel artwork.";
   case "Vivid 6":return "Richer Silk colours with protected skin tones and highlights."; 
   case "Dawn 6":return "Deeper midtones with gentle colour.";
   case "Natural":return "Keep the original colours.";
   case "Vivid":return "Bring out rich colours.";
   case "Amber":return "Warm golden tones.";
   case "Cool":return "Shift tones towards blue.";
   case "Pastel":return "Softer, lighter colours.";
   case "Noir":return "Monochrome contrast.";
   case "Sepia":return "Warm vintage browns.";
   case "Pop":return "Bold colour and contrast.";
   case "Twilight":return "Cool evening tones.";
   case "Ink":return "Emphasise graphic detail.";
   case "PC-98":return "Retro pixel art in a limited palette.";
   case "Fit":return "Keep the whole image visible.";
   case "Fill":return "Cover the frame and crop the edges.";
   case "Reset all":return "Reset the frame and edits.";
   case "Mirror":return "Flip the image horizontally.";
   case "Sharpness":return "Emphasise fine edges.";
   case "Clarity":return "Increase local contrast.";
   case "Edges":return "Control diffusion near outlines.";
   default:return tab==3?"Adjust with the slider.":"";
  }
 }
}
