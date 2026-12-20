part of 'main.dart';

// Keep retired local styles separate from the optional Official slot.
int _colourId(int id,List names){
  if(id>=0&&id<names.length&&names[id]!='')return id;
  if(names.length>17&&(names[1]=='Legacy'||names[1]=='Standard')&&((id>=2&&id<=15)||id==17))return 1;
  return 0;
}

// A project may predate an option or contain a retired catalogue index.
// Normalise each snapshot before it can reach a slider or preview.
Map<String,num> restoreEdit(Map source,Map<String,num> base,Map catalog){
  final out={...base};
  for(final item in source.entries){
    final key=item.key,value=item.value;
    if(key is String&&value is num&&value.isFinite&&
        (base.containsKey(key)||key.startsWith('@')))out[key]=value;
  }
  for(final key in ['Profile','Color','Dither','Texture','Filter']){
    final mono=key=='Dither'&&catalog['Profile'][out['Profile']]=='Manga';
    final names=catalog[mono?'Mono':key] as List?;
    final i=out[key]!.toInt();
    if(key=='Color'&&names!=null){out[key]=_colourId(i,names);continue;}
    out[key]=names!=null&&i>=0&&i<names.length&&names[i]!=''?i:0;
  }
  for(final entry in {...adjustments,...details,...pro}.entries){
    final value=out[entry.key];
    if(value!=null)out[entry.key]=value.round().clamp(entry.value.first,entry.value[1]);
  }
  return out;
}

// Empty catalogue slots represent retired algorithms in saved presets.
Map<String,num> migrateLook(Map input,Map catalog){
  final result=Map<String,num>.from(input)..remove('Viewing distance');
  final colour=result['Color']?.toInt();
  final colours=catalog['Color'] as List;
  if(colour!=null)result['Color']=_colourId(colour,colours);
  final id=result['Dither']?.toInt();
  final profile=availableProfile(result['Profile'],catalog);
  if(result.containsKey('Profile'))result['Profile']=profile;
  final names=catalog[catalog['Profile'][profile]=='Manga'?'Mono':'Dither'] as List;
  if(id!=null&&(id<0||id>=names.length||names[id]==''))result['Dither']=0;
  return result;
}

Map<String,num> editorDefaults(int colour)=>{
    for(int i=0;i<27;i++)'mix$i':0,
    'Profile':0,'Color':colour,'Dither':0,'Texture':0,
    'light':0,'distanceSim':0,'Filter':0,'rotation':0,'flip':0,'fill':0,'zoom':1,'x':0,'y':0,'paper':0,
    for(final e in {...adjustments,...details,...pro}.entries)e.key:e.value.last,
    if(colour==34)...{'Saturation':99,'Contrast':100,'Clarity':0,'Adaptive sharpening':0}
    else if(colour!=16)...{'Saturation':105,'Contrast':102,'Sharpness':0,'Adaptive sharpening':5,'Clarity':3},
  };

// Resolve the two pickers independently. Official dithering is built in
// even when the optional Official colour table is unavailable.
Map<String,num> standardDefaults(Map catalog){
  final color=(catalog['Color'] as List?)?.indexOf('Standard')??-1;
  final mode=(catalog['Dither'] as List?)?.indexOf('Official')??-1;
  if(color<1||mode<1)return editorDefaults(catalog['defaultColor']??0);
  return {...editorDefaults(color),'Dither':mode,'Strength':100,'Edges':0,
    'Smart strength':0,'Saturation':99,'Contrast':100,'Brightness':0,
    'Sharpness':0,'Adaptive sharpening':0,'Clarity':0,tableBrightnessKey(color):1};
}

Map<String,num> startupDefaults(Map catalog){
  final color=catalog['defaultColor'];
  if(color==0)return editorDefaults(0);
  if(color==16)return officialDefaults(catalog)??editorDefaults(16);
  return standardDefaults(catalog);
}

int availableProfile(num? value,Map catalog){
  final names=catalog['Profile'] as List?;
  final id=value?.toInt()??0;
  return names!=null&&id>=0&&id<names.length&&names[id]!=''?id:0;
}

Map<String,num>? officialDefaults(Map catalog){
  final index=(catalog['Color'] as List).indexOf('Official');
  final method=(catalog['Dither'] as List?)?.indexOf('Official')??-1;
  final profile=(catalog['Profile'] as List?)?.indexOf('Official')??-1;
  return index>0?{...editorDefaults(index),'Profile':profile>0?profile:0,
    'Dither':method>0?method:0,'Strength':100,'Edges':0,'Smart strength':0,'Lanczos3':1,
    tableBrightnessKey(index):0,'Saturation':100,'Contrast':100,
    'Sharpness':0,'Adaptive sharpening':0,'Clarity':0}:null;
}
