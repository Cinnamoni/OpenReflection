part of 'main.dart';

// Display labels only. Catalogue names remain the stable bridge, recipe and preference keys.
const _catalogNames={
  'Profile':{
    '1-bit Colour':'Retro 1-bit',
    'Neon Balance':'Neon',
    'Pastel Balance':'Pastel Balanced',
    'Default':'Classic',
    'Anime':'Anime Classic',
    _animeOptimized:'Anime',
    'Skipper Anime':'Skipper Illustration',
    'Skipper Balanced':'Skipper Legacy',
    'Skipper Ideal':'Skipper Quality',
    'Skipper Refined':'Skipper Balanced',
    'Skipper Smooth':'Skipper Warm',
    'Skipper Stronger Fills':'Skipper Textured',
    'Skipper Night Portrait':'Skipper Night Portrait',
    'Cel Shade':'Cel Animation',
    'People':'Portrait',
    'Nature':'Landscape',
    'Seascape':'Ocean',
    'Manga':'Manga Mono',
    'Golden Hour':'Golden Hour',
    'Woodland':'Forest',
    'Blossom':'Floral',
    'Backlight':'Shadow Recovery',
    'City Lights':'Neon Night',
    'Graphic Art':'Graphic Poster',
  },
  'Color':{
    'Off':'Uncalibrated',
    'Skipper':'Skipper Legacy',
    'Ideal':'Skipper Quality',
    'Skipper Refined':'Skipper Balanced',
    'Skipper Smooth':'Skipper Warm',
    'My Frame':'My Calibration',
    'Imported':'Imported LUT',
    'Portrait Soft':'Warm Portrait',
    'Landscape':'Natural Vivid',
    'Cel Colour':'Illustration Vivid',
    'Pastel Wash':'Soft Pastel',
    'Night Glow':'Night Lift',
    'Adaptive':'Adaptive Blend',
    'Reduced':'Three-Ink Mix',
    'Amber Light':'Amber Boost',
    'Leaf Green':'Foliage Boost',
    'Petal Pink':'Pink & Violet',
    'Shadow Detail':'Shadow Lift',
    'Neon Contrast':'Neon Contrast',
    'Poster Colour':'Poster Contrast',
    'Skin Natural':'Skin Correction',
  },
  'Dither':{
    'Neon Balance':'Neon',
    'Pastel Balance':'Pastel Balanced',
    'Profile default':'Official-like',
    'Adaptive':'Regional Diffusion',
    'Adaptive ordered':'Adaptive Screen',
    'Adaptive Gradients':'Gradient Diffusion',
    'Silk':'Silk Diffusion',
    'Gradient':'Contour Diffusion',
    'Skipper Balanced':'Hybrid Diffusion',
    'Skipper Stronger Fills':'Hybrid Diffusion Plus',
    'Skipper Night Portrait':'Hybrid Night Portrait',
    'ErrorDiffusion Approx':'Three-Tap Diffusion',
    'Official':'Calibrated Floyd–Steinberg',
    'Pure 6':'Solid Ink Regions',
    'No Dithering':'Nearest Ink',
    'Floyd–Steinberg':'Floyd–Steinberg',
    'Serpentine Floyd–Steinberg':'Floyd–Steinberg · Serpentine',
    'Atkinson':'Atkinson',
    'Stucki':'Stucki',
    'Serpentine Jarvis':'Jarvis–Judice–Ninke',
    'Serpentine Sierra':'Sierra · Serpentine',
    'Spectra Ostromoukhov':'Ostromoukhov · Spectra',
    'Kuwahara + Jarvis':'Kuwahara + Jarvis',
    'Sierra-3 RGB':'Sierra · RGB',
    'Sierra-3 Lab':'Sierra · CIELAB',
    'Sierra-3 Chroma':'Sierra · Chroma Weighted',
    'OKLab':'OKLab Diffusion',
    'Bayer 4 × 4':'Bayer 4 × 4',
    'Bayer 8 × 8':'Bayer 8 × 8',
    'Bayer 16 × 16':'Bayer 16 × 16',
    'Bayer Rotated':'Bayer 45°',
    'Tetrahedral':'Tetrahedral Screen',
    'Checkerboard 50%':'Checkerboard 50/50',
    'Fractal Adaptive':'Adaptive Mosaic',
    'Fractal Miniature':'Miniature Mosaic',
    'Halftone':'Newspaper Halftone',
    'Dot Tone':'Clustered Dots',
    'Stippling':'Stipple Screen',
    'Rosette':'Rosette Screen',
    'Diagonal':'Diagonal Engraving',
    'Triple + WHITE 70/20/10':'White Tri-Mix',
    'Triple + BLACK 70/20/10':'Black Tri-Mix',
    'Clustered 3 colors (WHITE)':'Three-Ink Clusters',
    'CoarseFine (dens 30)':'Dual-Scale Screen',
    'Honeycomb':'Honeycomb',
    'Star Tone':'Star Screen',
    'Sakura':'Sakura Screen',
    'Fingerprint':'Fingerprint Ridges',
    'Truchet':'Truchet Tiles',
    'Pocket 1-bit':'Retro 1-Bit',
  },
};
// Previous Quick Edit labels and older catalogue names remain searchable.
const _formerDitherNames={'Profile default':'Automatic','Adaptive':'Detailed',
  'Adaptive ordered':'Clean','No Dithering':'Solid colours'};

String catalogDisplayName(String category,String name){
  // User-authored saved-look names are literal, not catalogue labels.
  if(category=='Looks')return name;
  final label=_catalogNames[category]?[name];
  return tr(label??name);
}

// Only the active recipe can distinguish the special renderers behind the
// shared Hybrid picker entry. Keep the stored method and search aliases intact.
String recipeLabel(String category,String name,Map catalog,Map edit){
  final special=_specialisedFinish(category,name,catalog,edit);
  return special==null?catalogDisplayName(category,name):tr(special);
}

String? _specialisedFinish(String category,String name,Map catalog,Map edit){
  if(category=='Dither'&&name==_skipperBalanced&&edit['PC-98']!=1&&
      (edit['Strength']??100)>=70){
    String? entry(String key){
      final names=catalog[key],id=edit[key];
      return names is List&&id is int&&id>=0&&id<names.length?names[id] as String?:null;
    }
    final profile=entry('Profile'),table=entry('Color');
    final colour=edit['Color'];
    if(colour is int&&(edit[tableBrightnessKey(colour)]??0)==0){
      if(table==_skipperRefined&&const [_skipperRefined,_photosOptimized,_animeOptimized].contains(profile)){
        return 'Six-pigment coverage';
      }
      if(table=='Ideal'&&profile==_skipperIdeal)return 'Scene-aware diffusion';
    }
  }
  return null;
}

bool optionMatches(String category,String name,String query){
  final label=_catalogNames[category]?[name]??name;
  final aliases=[name,label,catalogDisplayName(category,name),
    if(category=='Dither')...[
      if(_formerDitherNames.containsKey(name))_formerDitherNames[name]!,
      if(name=='Adaptive')'Adaptive regional',
    ],
    if(category=='Color'&&name=='Reduced')'Balanced',
    if(category=='Color'&&name=='Skipper')'Skipper Calibrated',
  ];
  final words=query.toLowerCase().trim().split(RegExp(r'\s+'));
  final searchable=aliases.join(' ').toLowerCase();
  return words.every(searchable.contains);
}

// Creative tables inherit the selected base LUT.
const _derivedColours={'Portrait Soft','Landscape','Cel Colour','Pastel Wash',
  'Night Glow','Adaptive','Reduced','Amber Light','Leaf Green','Petal Pink',
  'Shadow Detail','Neon Contrast','Poster Colour','Skin Natural'};

String optionDescription(String category,String name,{String? derivativeBase,Map? catalog,Map? edit}){
  if(catalog!=null&&edit!=null){
    final finish=_specialisedFinish(category,name,catalog,edit);
    if(finish=='Six-pigment coverage')return tr(_profileDetails[_skipperRefined]!.features);
    if(finish=='Scene-aware diffusion')return tr(_profileDetails[_skipperIdeal]!.features);
  }
  final note=_optionNote(category,name);
  if(category=='Color'&&_derivedColours.contains(name)&&derivativeBase!=null&&derivativeBase.isNotEmpty){
    final origin=tr('Based on {table}').replaceAll('{table}',catalogDisplayName('Color',derivativeBase));
    return note.isEmpty?origin:'$note\n$origin';
  }
  return note;
}

const _ditherDetails={
  _grayDither:'Neutral luminance conversion and fine-grain binary diffusion.',
  _oneBitDither:'A binary ink mask with a selectable foreground colour.',
  'Riemersma':'Experimental · Hilbert-curve diffusion with a weighted history of recent errors.',
  'Heckbert':'Experimental · Three-neighbour raster-scan diffusion.',
  'Burkes':'Experimental · Wide seven-neighbour two-row diffusion.',
  'Sierra-2':'Experimental · Two-row Sierra diffusion, distinct from the full three-row version.',
  'Arithmetic ADD':'Experimental · Arithmetic coordinate screen adapted to six pigment proportions.',
  'Arithmetic XOR':'Experimental · Bitwise coordinate screen adapted to six pigment proportions.',
  'Interleaved Gradient Noise':'Experimental · Fast spatial rank screen inspired by real-time graphics.',
  'Dot Diffusion':'Experimental · Class-matrix traversal and forward-neighbour diffusion.',
  'Direct Search':'Experimental · Iterative six-ink refinement of locally perceived colour error; slower.',
  'TPDF':'Experimental · Triangular noise inspired by audio dithering; may strongly change colours.',
  'Adaptive':'Local colour mixtures and detail-aware diffusion. Unrestricted serpentine diffusion in deep shadows.',
  'Adaptive ordered':'One ordered screen with local strength and detail adjustment.',
  'Adaptive Gradients':'Blends nearby similar colours before diffusion for smooth gradients.',
  'Silk':'Smooths colour noise before gradient diffusion.',
  'Gradient':'Guides error along contours rather than across them.',
  'Skipper Balanced':'Calibrated hybrid diffusion with flat-area dot breakup and automatic night portrait recovery. Requires Skipper or a compatible imported camera LUT.',
  'Skipper Stronger Fills':'Calibrated hybrid diffusion with stronger flat-area dot breakup. Requires Skipper or a compatible imported camera LUT.',
  'Skipper Night Portrait':'Guarded Skipper hybrid with optional warm skin-tone recovery in cool night scenes. Requires Skipper or a compatible imported camera LUT.',
  'Violet Fidelity':'Source-hue gamut projection for extreme purple and magenta; retains Skipper Legacy outside violet-heavy scenes.',
  'Neon Balance':'Adapts dark cyan and magenta scenes, and balances violet hue and contrast in saturated artwork.',
  'Neon Pop':'Prioritizes overall perceptual colour error with dispersed calibrated ink fractions in violet-heavy scenes.',
  'Pastel Fidelity':'Hue-preserving, paper-first mixtures with edge-aware 2×2 microtile diffusion for high-key illustrations.',
  'Pastel Balance':'Blends same-lightness hue preservation and nearest perceptual ink mixtures, with edge-aware microtiles.',
  'Pastel Silk':'Balances two pigment averaging models and uses dispersed edge-aware microtiles for soft gradients.',
  'ErrorDiffusion Approx':'Fast serpentine diffusion with three neighbours weighted 2:1:1.',
  'Pure 6':'One solid pigment per connected fill.',
  'Floyd–Steinberg':'Classic four-neighbour error diffusion.',
  'Serpentine Floyd–Steinberg':'Four-neighbour diffusion, reversing direction on alternating rows.',
  'Atkinson':'Six-neighbour diffusion for crisp, high-contrast patterns.',
  'Stucki':'Wide error diffusion across twelve neighbours.',
  'Serpentine Jarvis':'Serpentine · 12 neighbours for soft gradients.',
  'Serpentine Sierra':'Serpentine · 10 neighbours with contour protection.',
  'Sierra-3 RGB':'Three-row diffusion with RGB colour distance.',
  'Sierra-3 Lab':'Three-row diffusion with CIELAB colour distance.',
  'Sierra-3 Chroma':'Three-row diffusion with extra weight on chroma.',
  'OKLab':'Perceptual ink matching in OKLab with error diffusion.',
  'Bayer 4 × 4':'Repeating 4 × 4 ordered threshold matrix.',
  'Bayer 8 × 8':'Repeating 8 × 8 ordered threshold matrix.',
  'Bayer 16 × 16':'Fine 16 × 16 ordered threshold pattern.',
  'Bayer Rotated':'A 4 × 4 screen turned through 45 degrees.',
  'Tetrahedral':'Tetrahedral ink separation with ordered coverage.',
  'Checkerboard 50%':'Alternates two inks evenly at full strength.',
  'Halftone':'Round newspaper dots on an angled screen.',
  'Dot Tone':'Clusters ink into small printed dots.',
  'Stippling':'Irregular ink points grow denser in darker areas.',
  'Rosette':'Overlapping circular screens like a print rosette.',
  'Diagonal':'Engraved lines angled across the image.',
  'Triple + WHITE 70/20/10':'70% primary ink, 20% secondary ink and 10% white.',
  'Triple + BLACK 70/20/10':'70% primary ink, 20% secondary ink and 10% black.',
  'Clustered 3 colors (WHITE)':'Groups two inks and white into variable-size spots.',
  'CoarseFine (dens 30)':'Mixes 30% coarse screening with fine detail.',
  'Honeycomb':'Staggered hexagonal dots.',
  'Star Tone':'Repeating five-pointed stars.',
  'Sakura':'Five rounded cherry blossom petals.',
  'Truchet':'Interlocking quarter-circle tiles with curved shading.',
  'Pocket 1-bit':'Groups pixels into blocks and shades them with a 4 × 4 pattern.',
};
