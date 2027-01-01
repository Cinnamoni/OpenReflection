// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Picker guidance, not a measured quality score. Keys are the existing
/// catalogue identities, never translated display labels.
typedef CatalogDetails = ({String features,String bestFor,String strengths,String tradeOffs});

const _profileDetails=<String,CatalogDetails>{
  'Default':(features:'Gently boosts saturation, contrast and fine detail.',bestFor:'Everyday images and manual editing.',strengths:'A predictable starting point that preserves the image character.',tradeOffs:'Less specialised handling of difficult colours and lighting.'),
  _grayscaleProfile:(features:'Spreads black dots by brightness without a colour table.',bestFor:'Black-and-white photographs, drawings and monochrome graphics.',strengths:'Fine tonal separation with no coloured pigments.',tradeOffs:'Displays grey tones as black and white dots.'),
  _oneBitProfile:(features:'Groups pixels into blocks and shades them with a 4 × 4 pattern.',bestFor:'Two-colour graphics, duotone art and monochrome illustrations.',strengths:'Only paper white and the selected ink are rendered.',tradeOffs:'Lighter inks such as yellow have less visible contrast.'),
  _photosOptimized:(features:'Adds light sharpening and clarity before distributing six pigments.',bestFor:'Photographs, travel, family portraits and everyday scenes.',strengths:'Natural skin tones, detailed shadows and realistic textures.',tradeOffs:'Less stylised colour and contrast than illustration profiles.'),
  _animeOptimized:(features:'Prepares line art for six-pigment coverage without extra sharpening.',bestFor:'Anime, cartoons and drawn artwork.',strengths:'Smooth gradients, natural skin colour and clean linework.',tradeOffs:'Designed for illustrations rather than photographic textures.'),
  'Anime':(features:'Simplifies shading and emphasises drawn edges.',bestFor:'Anime, cartoons and drawn artwork.',strengths:'Expressive colours and defined line art.',tradeOffs:'Can simplify subtle photographic texture.'),
  'Skipper Anime':(features:'Regional diffusion adapts to outlines at full strength.',bestFor:'Illustrations, large colour fills and green gradients.',strengths:'Smooth fills and controlled gradients with protected contours.',tradeOffs:'Diffusion patterns may remain visible in uniform areas.'),
  'Skipper Balanced':(features:'Hybrid diffusion adapts to dark portraits and mixed lighting.',bestFor:'Photographs, illustrations and mixed lighting.',strengths:'Versatile shading and fewer conspicuous dot chains.',tradeOffs:'Specialised spectral recipes may suit difficult colours better.'),
  'Skipper Refined':(features:'Balances six pigment amounts before distributing the dots.',bestFor:'Mixed images, fine gradients and detailed artwork.',strengths:'Designed for fine grain, cleaner pigment mixtures and controlled colour transitions.',tradeOffs:'Experimental spectral model; changing its default settings can bypass its dedicated finish.'),
  'Skipper Smooth':(features:'Skipper Warm adds warmth through the colour table with no extra sharpening.',bestFor:'Faces and warm light',strengths:'Warm atmosphere while retaining shadow detail.',tradeOffs:'Can exaggerate existing warm casts.'),
  'Skipper Vivid':(features:'Uses calibrated Floyd–Steinberg at full strength without sharpening.',bestFor:'Posters, logos and graphic artwork.',strengths:'Distinct silhouettes, clean shapes and bold fills.',tradeOffs:'Less suited to restrained, natural photographic colours.'),
  'Skipper Ideal':(features:'Adapts pigment placement to lighting and subject colours.',bestFor:'Difficult hues, mixed illumination and colour-rich artwork.',strengths:'Aims for accurate hue and brightness relationships.',tradeOffs:'Experimental; scene-specific processing may take longer and results may differ from the physical panel.'),
  'Skipper Stronger Fills':(features:'Breaks up repeated dot patterns in flat fills.',bestFor:'Broad flat fills and illustrated backgrounds.',strengths:'Reduces conspicuous dot chains and repetitive patterns.',tradeOffs:'Can make fine texture more visible in smooth gradients.'),
  'Neon Balance':(features:'Adjusts intense cool hues when detected.',bestFor:'Neon artwork and intensely saturated cool hues.',strengths:'Better separation of difficult saturated hues.',tradeOffs:'Less suited to restrained, natural photographic colours.'),
  'Pastel Balance':(features:'Disperses ink in small groups in light pastel scenes.',bestFor:'Pale pink, lavender and cyan artwork.',strengths:'Delicate shading and gentle pastel colours.',tradeOffs:'Strong shadows and saturated colours may lose impact.'),
  'Cel Shade':(features:'Smooths flat regions while protecting bright edges.',bestFor:'Cel-shaded animation and cartoon art.',strengths:'Clean fills and well-defined shapes.',tradeOffs:'Fine textures and subtle tonal variations may be simplified.'),
  'People':(features:'Lifts facial shadows and softens strong skin colours.',bestFor:'Portraits and family photographs.',strengths:'Natural-looking faces and softer shadows.',tradeOffs:'Can reduce fine texture and dramatic contrast.'),
  'Nature':(features:'Boosts greens, blues and local contrast.',bestFor:'Landscapes, foliage and skies.',strengths:'Richer scenery and clearer environmental textures.',tradeOffs:'May exaggerate colours in portraits.'),
  'Seascape':(features:'Targets turquoise and blue while protecting warm sand tones.',bestFor:'Ocean, lakes, beaches and sky.',strengths:'Better separation of water, surf and sand.',tradeOffs:'Less beneficial for scenes without blue or turquoise hues.'),
  'Manga':(features:'Raises contrast and shades with an 8 × 8 dot screen.',bestFor:'Manga, line drawings and monochrome artwork.',strengths:'High readability and strong line definition.',tradeOffs:'Removes colour information.'),
  'Golden Hour':(features:'Boosts amber tones and diffuses dots across broad gradients.',bestFor:'Sunrises, sunsets and warm outdoor scenes.',strengths:'Warm atmosphere while retaining shadow detail.',tradeOffs:'Can make already warm images appear too golden.'),
  'Woodland':(features:'Adds clarity and contrast to separate shades of green.',bestFor:'Woodland, leaves and green landscapes.',strengths:'Distinguishes foliage from shaded branches.',tradeOffs:'May exaggerate green saturation.'),
  'Blossom':(features:'Lifts pinks and violets with gentle ordered shading.',bestFor:'Flowers and soft botanical photographs.',strengths:'Delicate petal colours and light shading.',tradeOffs:'Less effective for dark or strongly contrasting scenes.'),
  'Backlight':(features:'Lifts shadows and slightly reduces contrast.',bestFor:'Backlit people and dark foreground subjects.',strengths:'Reveals details against bright backgrounds.',tradeOffs:'May weaken intentionally deep shadows.'),
  'City Lights':(features:'Saturated highlights and tone-dependent diffusion.',bestFor:'Night streets, illuminated signs and cityscapes.',strengths:'Separation of luminous colours from dark surroundings.',tradeOffs:'Natural night photographs may appear overly contrasty.'),
  'Art':(features:'Pairs the Gallery filter with calibrated serpentine Floyd–Steinberg, without sharpening or edge damping.',bestFor:'Paintings, prints, gallery photographs and museum-style artwork.',strengths:'Gentle ivory highlights, restrained colour and preserved natural texture.',tradeOffs:'Intentional warm tones are less suitable for neutral reproduction or vivid modern posters.'),
  'Graphic Art':(features:'Boosts saturation and contrast with an 8 × 8 Bayer screen.',bestFor:'Posters, logos and graphic artwork.',strengths:'Distinct silhouettes, clean shapes and bold fills.',tradeOffs:'Less suitable for delicate shading and photographic realism.'),
};

const _colorDetails=<String,CatalogDetails>{
  'Off':(features:'Bypasses colour-table correction.',bestFor:'Baseline comparisons and manual testing.',strengths:'No calibration-based colour changes.',tradeOffs:'Does not compensate for panel colour response.'),
  'Skipper':(features:'Independent LUT derived from camera measurements of a Skipper panel.',bestFor:'Everyday photographs and illustrations.',strengths:'Balanced colours, preserved midtones and smooth transitions.',tradeOffs:'Other panels and viewing conditions can differ from the measured frame.'),
  'Ideal':(features:'Experimental optical model of the six physical pigments.',bestFor:'Spectral colour comparisons and difficult hues.',strengths:'Aims for accurate hue and luminance relationships.',tradeOffs:'Modelled rather than measured on your frame; the table alone does not apply the dedicated Skipper Quality recipe. Bypassed in Manga and PC-98.'),
  'Skipper Smooth':(features:'Warmer midtones and smooth gradients.',bestFor:'Faces and warm light',strengths:'Warm atmosphere while retaining shadow detail.',tradeOffs:'Can exaggerate existing warm casts.'),
  'Skipper Refined':(features:'Experimental spectral LUT optimised for hue, brightness and pigment mixtures.',bestFor:'Fine tonal separation and difficult colours.',strengths:'Alternative spectral mapping with controlled colour transitions.',tradeOffs:'Skipper Balanced, Photos and Anime use six-pigment coverage at their defaults. Manga and PC-98 bypass this table.'),
  'My Frame':(features:'A camera-derived LUT fitted to measurements of your own panel.',bestFor:'Personalised frame calibration.',strengths:'Accounts for individual panel characteristics.',tradeOffs:'Depends on lighting, camera processing and measurement quality.'),
  'Imported':(features:'Uses a compatible local Spectra 6 binary LUT.',bestFor:'Custom calibration and experiments.',strengths:'Flexibility to compare or reuse external calibration files.',tradeOffs:'Quality depends on the imported table and its compatibility.'),
  'Portrait Soft':(features:'Lifts facial shadows and softens strong skin chroma.',bestFor:'Faces and family photographs.',strengths:'Gentle contrast and natural-looking skin tones.',tradeOffs:'Reduces some dramatic colour and contrast.'),
  'Landscape':(features:'Strengthens greens and blues with restrained skin-tone changes.',bestFor:'Landscapes, foliage, water and skies.',strengths:'Clearer separation and richer natural colours.',tradeOffs:'Can make subtle colours appear more intense.'),
  'Cel Colour':(features:'Enhances saturated illustrated reds, pinks and violets.',bestFor:'Anime, illustrations and graphic art.',strengths:'More expressive colour and stronger separation.',tradeOffs:'Less faithful to muted photographic colours.'),
  'Pastel Wash':(features:'Brighter midtones and softer chromatic contrast.',bestFor:'Watercolours and delicate artwork.',strengths:'Airy light tones and gentle colour transitions.',tradeOffs:'Reduces saturation and visual depth.'),
  'Night Glow':(features:'Lifts darker colour regions while protecting blacks and bright lights.',bestFor:'Night illustrations and dark photography.',strengths:'Better visibility of dark colour detail.',tradeOffs:'May weaken the atmosphere of intentionally dark scenes.'),
  'Adaptive':(features:'Locally blends calibrated styles according to colour, brightness and detail.',bestFor:'Mixed subjects and lighting.',strengths:'Versatile colour mapping that adapts across an image.',tradeOffs:'Less predictable than a single-purpose table.'),
  'Reduced':(features:'Maps colours to nearby mixtures of up to three pigments.',bestFor:'Experimenting with simpler pigment mixtures.',strengths:'Limits each mixture to a smaller set of inks.',tradeOffs:'Restricts available colour mixtures and may sacrifice accuracy.'),
  'Amber Light':(features:'Selectively enriches gold and orange midtones.',bestFor:'Sunsets, warm lighting and golden artwork.',strengths:'Emphasises warm atmospheric colours.',tradeOffs:'Can exaggerate existing warm casts.'),
  'Leaf Green':(features:'Selective green emphasis and tonal separation.',bestFor:'Foliage and landscapes.',strengths:'Distinguishes yellow-green and deeper forest-green tones.',tradeOffs:'May make greens appear unnaturally vivid.'),
  'Petal Pink':(features:'Selectively lifts pink, mauve and violet hues.',bestFor:'Flowers, illustrated pinks and violets.',strengths:'Better separation without broadly boosting orange.',tradeOffs:'May overemphasise pink and purple objects.'),
  'Shadow Detail':(features:'Lifts dark midtones while preserving bright highlights.',bestFor:'Backlit or underexposed subjects.',strengths:'Improved visibility in darker subjects.',tradeOffs:'Less dramatic contrast.'),
  'Neon Contrast':(features:'Enhances vivid highlights above a deep black point.',bestFor:'Neon lights and saturated nighttime artwork.',strengths:'Separation of luminous colours and shadows.',tradeOffs:'Less suited to soft gradients and gentle photography.'),
  'Poster Colour':(features:'Strengthens saturated fills and light-dark contrast.',bestFor:'Graphic posters and bold artwork.',strengths:'Bold graphics and clear silhouettes.',tradeOffs:'May suppress subtle tonal differences.'),
  'Skin Natural':(features:'Reduces excessive red and yellow in skin-like hues.',bestFor:'Portraits with unwanted warm casts.',strengths:'More neutral skin tones without broadly desaturating the image.',tradeOffs:'Can affect similarly coloured materials or intentionally warm skin.'),
};

CatalogDetails? catalogDetails(String category,String name)=>
    (category=='Profile'?_profileDetails:category=='Color'?_colorDetails:null)?[name];

// Read the same candidate that supplies the enlarged proof. No rendering,
// preference writes or second copy of the preset values is needed.
Map<String,String> profileRecipeRows(Map catalog,Map<String,num> edit){
  int value(String key)=>(edit[key]??0).toInt();
  String entry(String key,{String? list}){
    final names=catalog[list??key],id=value(key);
    return names is List&&id>=0&&id<names.length&&names[id] is String
        ?names[id] as String:'';
  }
  String setting(String key)=>switch(value(key)){
    -1=>tr('Automatic'),0=>tr('Off'),_=>tr('On'),
  };
  String effect(String key)=>value(key)==0?tr('Off'):tr(entry(key));
  final colour=entry('Color');
  final dither=entry('Dither',list:entry('Profile')=='Manga'?'Mono':'Dither');
  final level=tableBrightnessKey(value('Color'));
  final base=catalog['derivativeBase'];
  return {
    'Color table':catalogDisplayName('Color',colour),
    if(_derivedColours.contains(colour)&&base is String&&base.isNotEmpty)
      'Derivative base':catalogDisplayName('Color',base),
    if(value('Color')!=0&&edit.containsKey(level))'Table brightness':'${value(level)}%',
    'Dithering':recipeLabel('Dither',dither,catalog,edit),
    if(binaryInkDither(dither))'1-bit ink':tr(binaryInkName(edit['1-bit ink'])),
    'Strength':'${value("Strength")}%',
    if(value('Smart strength')==1)'Smart strength':setting('Smart strength'),
    'Filter':effect('Filter'),'Texture':effect('Texture'),
    for(final key in ['Saturation','Contrast'])key:'${value(key)}%',
    for(final key in ['Brightness','Clarity'])key:'${value(key)}',
    'Sharpening':setting('Sharpening'),
    if(value('Sharpening')==1)...{
      'Sharpness':'${value("Sharpness")}',
      'Adaptive sharpening':'${value("Adaptive sharpening")}%',
    },
    'Edge damping':setting('Edge damping'),
    if(value('Edge damping')!=0&&value('Edges')>=0)'Edges':'${value("Edges")}',
    if(colour=='Ideal'&&dither==_skipperBalanced)'Ideal softening':'${value("Ideal softening")}%',
  };
}

class _ProfileRecipe extends StatelessWidget{
  final Map catalog;
  final Map<String,num> edit;
  const _ProfileRecipe(this.catalog,this.edit);
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    final rows=profileRecipeRows(catalog,edit);
    if(_desktop)return ExpansionTile(
      key:const ValueKey('profile-recipe'),tilePadding:EdgeInsets.zero,dense:true,
      title:Text(tr('Profile recipe'),style:theme.textTheme.titleSmall),
      children:[LayoutBuilder(builder:(ctx,box){
        final stacked=box.maxWidth<300||MediaQuery.textScalerOf(ctx).scale(16)>20.8;
        final labelStyle=theme.textTheme.titleSmall;
        final valueStyle=theme.textTheme.bodyMedium?.copyWith(
          fontFeatures:const [ui.FontFeature.tabularFigures()]);
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          for(final row in rows.entries)Padding(padding:const EdgeInsets.only(bottom:_WinSpace.related),child:MergeSemantics(
            child:stacked?Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(tr(row.key),key:ValueKey('windows-profile-recipe-label-${row.key}'),style:labelStyle),
              const SizedBox(height:_WinSpace.micro),
              Text(row.value,key:ValueKey('windows-profile-recipe-value-${row.key}'),style:valueStyle),
            ]):Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Expanded(flex:2,child:Text(tr(row.key),key:ValueKey('windows-profile-recipe-label-${row.key}'),style:labelStyle)),
              const SizedBox(width:_WinSpace.related),
              Expanded(flex:3,child:Text(row.value,key:ValueKey('windows-profile-recipe-value-${row.key}'),
                textAlign:TextAlign.start,style:valueStyle)),
            ]))),
        ]);
      })],
    );
    return ExpansionTile(
      key:const ValueKey('profile-recipe'),
      tilePadding:EdgeInsets.zero,
      title:Text(tr('Profile recipe'),style:theme.textTheme.titleSmall),
      children:[
        for(final row in rows.entries)
          Padding(padding:const EdgeInsets.only(bottom:8),child:MergeSemantics(
            child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Expanded(child:Text(tr(row.key),style:theme.textTheme.bodySmall)),
              const SizedBox(width:8),
              Expanded(child:Text(row.value,textAlign:TextAlign.end,style:theme.textTheme.bodyMedium)),
            ]),
          )),
      ],
    );
  }
}
