part of 'main.dart';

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
    out[key]=names!=null&&i>=0&&i<names.length&&names[i]!=''?i:0;
  }
  for(final entry in {...adjustments,...details,...pro}.entries){
    final value=out[entry.key];
    if(value!=null)out[entry.key]=value.round().clamp(entry.value.first,entry.value[1]);
  }
  return out;
}
