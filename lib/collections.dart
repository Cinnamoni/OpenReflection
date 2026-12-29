part of 'main.dart';

String collectionFor(String category,String name){
  if(category=='Profile'){
    if(const ['Default','Skipper Balanced','Skipper Refined',_grayscaleProfile].contains(name))return 'Everyday';
    if(name.startsWith('Skipper '))return 'Skipper';
    if(name==_photosOptimized)return 'Photography';
    if(const [_animeOptimized,_oneBitProfile,'Anime','Cel Shade','Manga','Graphic Art',_artProfile].contains(name))return 'Illustration';
  }
  if(category=='Color'&&const ['Ideal','Skipper Refined'].contains(name))return 'Experimental';
  if(category=='Color'&&['Cel Colour','Pastel Wash','Poster Colour'].contains(name))return 'Illustration';
  if(category=='Dither'){
    if(experimentalDithers.contains(name))return 'Experimental';
    if(_family(name)=='Artistic')return 'Artistic';
    if(_firstFinishes.contains(name))return 'Everyday';
    if(RegExp('Lab|RGB|DBS|tetra',caseSensitive:false).hasMatch(name))return 'Technical';
    return _family(name);
  }
  if(RegExp('Graphic Art|Anime|Cel Shade|Manga|Orchid|Paint|Sakura|Amethyst|Illustr|Cartoon|Ink drawing|Sketch|Comic',caseSensitive:false).hasMatch(name))return 'Illustration';
  if(RegExp('Lab|RGB|OpenInk|Kuwahara|PC-98',caseSensitive:false).hasMatch(name))return 'Technical';
  if(['Default','Off','Skipper','Adaptive','Reduced'].contains(name))return 'Everyday';
  return 'Photography';
}

extension _Collections on _StudioState{
  int? recommendedOption(String key){
    if(suggested<0||suggested>=ideas.length||ideasFor!=ideaKey)return null;
    final edit=ideas[suggested];
    if(key=='Dither'&&(catalog['Profile'][edit['Profile']]=='Manga')!=(catalog['Profile'][values['Profile']]=='Manga'))return null;
    if(!['Profile','Color','Dither'].contains(key))return null;
    return edit[key]?.toInt();
  }

  List<String> sectionFields(String group)=>switch(group){
      'Frame'=>['x','y','zoom','rotation','flip','fill','Border','Lanczos3'],
      'Looks'=>['Profile','Filter','Texture','Texture mix'],
      'Color'=>['Color',...tableLevels.keys,'OLED lift','Saturation',...details.keys.skip(7),for(int i=0;i<27;i++)'mix$i'],
      'Dither'=>['Dither','1-bit ink','1-bit threshold','Invert 1-bit','Edge damping','Sharpening','Smoothing','Softness','Ideal softening','Strength','Shadow cutoff','Edges','Smart strength','Pattern size','PC-98','Pixel size'],
      _=>['Brightness','Contrast','Saturation','Sharpness','Adaptive sharpening','Clarity','Exposure','S-curve','Lab range','Text protection'],
    };
  bool modified(String key){
    final base=defaults;
    final fields=_sections.contains(key)?sectionFields(key):[key];
    return fields.any((k)=>values.containsKey(k)&&values[k]!=base[k]);
  }

  void resetSection(String group){
    final fields=sectionFields(group);
    final base=defaults;
    final patch={for(final key in fields)key:base[key]!};
    if(group=='Looks'&&catalog['Profile'][values['Profile']]=='Manga')patch['Dither']=0;
    if(patch.keys.any((k)=>values[k]!=patch[k]))change(patch);
  }
}
