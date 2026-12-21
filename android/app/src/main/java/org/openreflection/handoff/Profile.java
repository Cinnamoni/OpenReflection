package org.openreflection.handoff;
enum Profile {
 STANDARD("Standard","Balanced colour and detail",70),
 NATURE("Nature","Rich skies and fine textures",72),
 ANIME("Anime","Clean lines and smooth colour",90),
 PEOPLE("People","Gentle contrast and warm tones",42),
 MANGA("Manga","Black ink and screentones",90),
 PAINTING("Painting","Brush texture and soft colour",70),
 NIGHT("Night","Blue moonlight around near-neutral skin and warm lights.",65),
 CITY("Architecture","Stronger lines and restrained colours for buildings.",88),
 SUNSET("Sunset","Warm skies with softer transitions and lifted shadows.",52),
 SEA("Seascape","Emphasise turquoise water, blues and white surf.",60),
 SNOW("Snow","Brighten pale surfaces and reduce snow colour casts.",62),
 MACRO("Macro","Extra sharpening and local contrast for close-ups.",82),
 FOOD("Food","Warm reds and brighter midtones for food photography.",52),
 WASH("Watercolour","Pale washes and gentle detail on light paper.",38),
 COMIC("Comics","Bold colours and deep black outlines for comic art.",94),
 DOCUMENT("Document","Clear pale backgrounds and darken print while keeping coloured marks.",98),
 NEON("Neon","Deep shadows and intense colours for illuminated signs.",74),
 ORCHID("Orchid","Luminous magenta, violet shadows and soft lavender with fine red and blue checks.",64),
 RGB_FULL("RGB full","Match colours and diffuse errors in RGB.",0),
 LAB_FULL("Lab full","Match colours and diffuse errors in CIELAB.",0),
 HYBRID_FULL("Lab errRGB full","Match in CIELAB and diffuse in RGB. Try for pinks and magentas.",0),
 KUWAHARA("Kuwahara","Painterly edges and crisp pixel blocks with an ordered 8 × 8 screen.",0),
 CEL_SHADE("Cel Shade","Smooth cel fills, crisp strokes and protected highlights.",94),
 GOLDEN_HOUR("Golden Hour","Warm sunlit edges while retaining shadow detail.",100),
 WOODLAND("Woodland","Separate foliage from shaded branches.",100),
 BLOSSOM("Blossom","Keep pink and violet petals distinct in soft light.",98),
 BACKLIGHT("Backlight","Recover shaded subjects against bright backgrounds.",100),
 CITY_LIGHTS("City Lights","Keep coloured lights clear against dark streets.",100),
 GRAPHIC_ART("Graphic Art","Keep bold shapes crisp and flat fills even.",96);
 // Keep enum ordinals stable for older saved edits. Default uses STANDARD.
 static final Profile[] PICKER={ANIME,CEL_SHADE,PEOPLE,NATURE,SEA,MANGA,GOLDEN_HOUR,WOODLAND,BLOSSOM,BACKLIGHT,CITY_LIGHTS,GRAPHIC_ART};
 boolean full(){return this==RGB_FULL||this==LAB_FULL||this==HYBRID_FULL;}
 final String title,hint;
 final int edges;
 Profile(String title,String hint,int edges){this.title=title;this.hint=hint;this.edges=edges;}
 void prepare(int[] pixels,int l,int t,int r,int b,int sharp,int clarity){
  prepare(pixels,l,t,r,b,sharp,clarity,0);
 }
 void prepare(int[] pixels,int l,int t,int r,int b,int sharp,int clarity,int shadowCutoff){
  if(this==CEL_SHADE)CelShade.prepare(pixels,l,t,r,b,sharp,clarity,shadowCutoff);
  else if(ordinal()>=CITY.ordinal())Subjects.prepare(this,pixels,l,t,r,b,sharp,clarity,shadowCutoff);
  else if(this==NIGHT)Night.prepare(pixels,l,t,r,b,sharp,clarity,shadowCutoff);
  else if(this==NATURE||this==PEOPLE)Scene.prepare(pixels,l,t,r,b,sharp,clarity,this==PEOPLE,shadowCutoff);
  else if(this==ANIME){
   Cartoon.prepare(pixels);
   Quality.enhance(pixels,l,t,r,b,sharp/2,clarity/3,true,shadowCutoff);
  }else if(this==PAINTING)Quality.enhance(pixels,l,t,r,b,sharp/2,Math.min(100,clarity*2),false,shadowCutoff);
  else Quality.enhance(pixels,l,t,r,b,sharp,clarity,false,shadowCutoff);
 }
 byte[] raster(int[] p,Panel[] panels,int mode,boolean auto,int strength,int edge){
  if(this==MANGA)return Colour.raster(p,mode,strength,edge,true);
  if(mode==Colour.LAB)return Colour.raster(p,mode,strength,edge,false);
  if(auto&&this==KUWAHARA)return Kuwahara.render(p,panels[0],strength);
  if(auto&&full())return FullPalette.render(p,this,panels[0],strength);
  if(auto&&this==ORCHID)return Orchid.raster(p,panels[0],strength);
  if(auto&&this==CEL_SHADE)return CelShade.raster(p,panels[0],strength);
  if(auto&&this==ANIME)return Cartoon.raster(p,panels[0],strength,edge);
  if(auto&&this!=STANDARD)return Scene.raster(p,panels[0],strength,edge);
  if(mode>=6)return panels[mode-6].raster(p,strength,edge);
  return Render.raster(p,mode,strength,edge);
 }
}
