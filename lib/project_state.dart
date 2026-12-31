part of 'main.dart';

// Retired catalogue slots are deliberately empty; all calibrated legacy
// selections resolve to the independent Skipper table, never to Off.
const _retiredProfiles={'Standard+','Official','Paperless','Skipper Stock Approx','Skipper Fast','Reflection Original','Prism Enhanced','Paperless DKE'};
int _colourId(int id,List names){
  if(id>=0&&id<names.length&&names[id]!='')return id;
  final skipper=names.indexOf('Skipper');
  if(skipper>0&&id>0)return skipper;
  return 0;
}

int _creativeFinishId(num value,List? names){
  final id=value.isFinite?value.toInt():-1;
  return names!=null&&id>=0&&id<names.length&&names[id]!=''?id:0;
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
    out[key]=key=='Profile'?availableProfile(i,catalog):names!=null&&i>=0&&i<names.length&&names[i]!=''?
      _consolidatedNightId(key,i,names):0;
  }
  for(final entry in {...adjustments,...details,...pro}.entries){
    final value=out[entry.key];
    if(value!=null)out[entry.key]=value.round().clamp(entry.value.first,entry.value[1]);
  }
  return out;
}

// Empty catalogue slots represent retired algorithms in saved presets.
Map<String,num> migrateLook(Map input,Map catalog,{Map<String,num>? current}){
  final result=Map<String,num>.from(input)..remove('Viewing distance');
  result.removeWhere((key,_)=>isTableBrightness(key)&&!tableLevels.containsKey(key));
  final colour=result['Color']?.toInt();
  final colours=catalog['Color'] as List;
  if(colour!=null)result['Color']=_colourId(colour,colours);
  // Older looks can also refer to retired creative finishes. Resolve only
  // explicitly saved IDs; a partial look must keep the current finish.
  for(final key in ['Texture','Filter']){
    final value=result[key];
    if(value==null)continue;
    result[key]=_creativeFinishId(value,catalog[key] as List?);
  }
  final id=result['Dither']?.toInt();
  // Older saved looks can omit Profile. Validate their finish against
  // the profile they will actually be applied to, not the colour default.
  final profile=availableProfile(result['Profile']??current?['Profile'],catalog);
  if(result.containsKey('Profile'))result['Profile']=profile;
  final names=catalog[catalog['Profile'][profile]=='Manga'?'Mono':'Dither'] as List;
  if(id!=null)result['Dither']=id<0||id>=names.length||names[id]==''?0:_consolidatedNightId('Dither',id,names);
  else if(result.containsKey('Profile')&&current!=null){
    // A profile-only legacy look cannot retain a finish from the other
    // index space. The ordinary profile picker also starts at its default.
    final old=availableProfile(current['Profile'],catalog);
    if((catalog['Profile'][old]=='Manga')!=(catalog['Profile'][profile]=='Manga'))result['Dither']=0;
  }
  return result;
}

Map<String,num> editorDefaults(int colour)=>{
    for(int i=0;i<27;i++)'mix$i':0,
    'Profile':0,'Color':colour,'Dither':0,'Texture':0,
    'light':0,'distanceSim':0,'Filter':0,'rotation':0,'flip':0,'fill':0,'zoom':1,'x':0,'y':0,'paper':0,
    for(final e in {...adjustments,...details,...pro}.entries)e.key:e.value.last,
    'Saturation':105,'Contrast':102,'Sharpness':0,'Adaptive sharpening':5,'Clarity':3,
  };

// Use names for the persistent preference; catalogue indices belong to edits.
String preferredOpeningProfile(Map? preferences){
  final saved=preferences?['defaultProfile'];
  if(saved is String&&saved.isNotEmpty)return _retiredProfiles.contains(saved)?_skipperBalanced:consolidatedProfile(saved);
  // Legacy calibration toggles must not silently replace the starting profile.
  // An explicit new-photo profile is still a deliberate user preference.
  return _skipperRefined;
}

bool _needsRecipe(String name)=>name==_artProfile||name==_skipperSmooth||_sceneRecipes.containsKey(name)||
    name==_grayscaleProfile||name==_oneBitProfile||name==_photosOptimized||name==_animeOptimized||name==_skipperAnime||_skipperMethods.containsKey(name);

List<String> openingProfileChoices(Map catalog){
  final profiles=catalog['Profile'] as List? ?? const [];
  final base=editorDefaults(catalog['defaultColor'] as int? ?? 40);
  return [
    for(final id in catalogOptionIds('Profile',profiles,catalog:catalog))
      if(!_needsRecipe(profiles[id])||
          (catalog['Color'] is List&&catalog['Dither'] is List&&
            sceneRecipe(profiles[id],catalog,base)!=null))profiles[id] as String,
  ];
}

// Native profiles retain their automatic finish. Resolve table keys at selection
// time only, never when restoring a project, saved look or undo snapshot.
const _nativeProfileTables={
  'Anime':'Cel Colour','Cel Shade':'Cel Colour','People':'Portrait Soft',
  'Nature':'Landscape','Seascape':'Landscape','Manga':'Off',
};

Map<String,num> profileEdit(int id,Map catalog,Map<String,num> base){
  final profiles=catalog['Profile'] as List;
  final name=profiles[id] as String;
  final previous=(base['Profile']??0).toInt();
  final fromMono=previous>=0&&previous<profiles.length&&
      const [_grayscaleProfile,_oneBitProfile,'Manga'].contains(profiles[previous]);
  final defaults=editorDefaults(catalog['defaultColor'] as int? ?? 40);
  if(id==0){
    // Classic preserves a manual calibration opt-out, not a monochrome preset's Off.
    return {...defaults,
      for(final field in _framing)if(base.containsKey(field))field:base[field]!,
      for(final e in base.entries)if(e.key.startsWith('@'))e.key:e.value,
      if(!fromMono&&base['Color']==0)'Color':0};
  }
  // Start the controls owned by a profile from the same values as a new
  // photo. Keep framing, local edits, mixer, ink and imported-table choices.
  // Auto and saved projects do not enter this explicit selection path.
  final input=<String,num>{...base,
    for(final key in const ['Filter','Texture','PC-98','Saturation','Contrast',
      'Brightness','Clarity','Strength','Smart strength','Edge damping','Edges',
      'Sharpening','Sharpness','Adaptive sharpening','Ideal softening'])
      key:defaults[key]!,
  };
  final recipe=sceneRecipe(name,catalog,input,applySceneTable:true);
  if(recipe!=null)return _profileTableLevel(recipe,defaults);
  // A native full-palette entry uses its own palette and the current calibration.
  // Honour that capability even if a legacy catalogue reuses a profile title.
  final full=catalog['full']?.contains(id)==true;
  // Honour Start uncalibrated on a native profile until the user enables a
  // table. An Off supplied by a monochrome recipe is not a startup preference.
  final startOff=!fromMono&&catalog['defaultColor']==0&&base['Color']==0;
  final table=full||startOff?null:_nativeProfileTables[name];
  final colour=table==null?-1:(catalog['Color'] as List?)?.indexOf(table)??-1;
  return _profileTableLevel({...input,'Profile':id,'Dither':0,
    if(colour>=0)'Color':colour,
    if(full)'Strength':85,
    if(name=='Cel Shade')'Strength':100},defaults);
}

// Only initialise the selected built-in table. Leave custom calibration
// settings and inactive table levels available for manual comparisons.
Map<String,num> _profileTableLevel(Map<String,num> edit,Map<String,num> defaults){
  final id=edit['Color']?.toInt();
  if(id!=null&&id!=35&&id!=39){
    final key=tableBrightnessKey(id);
    if(defaults.containsKey(key))edit[key]=defaults[key]!;
  }
  return edit;
}

Map<String,num> openingPhotoDefaults(Map catalog,String profile,{Map<String,num>? look}){
  final base=editorDefaults(catalog['defaultColor'] as int);
  // Explicit saved looks must not inherit settings from the new-photo profile.
  if(look!=null)return {...base,...migrateLook(look,catalog)};
  final selected=effectiveOpeningProfile(catalog,profile);
  if(selected=='Default')return base;
  return profileEdit((catalog['Profile'] as List).indexOf(selected),catalog,base);
}

// A missing preference uses the new Balanced, then Legacy if unavailable.
String effectiveOpeningProfile(Map catalog,String profile){
  profile=consolidatedProfile(profile);
  final choices=openingProfileChoices(catalog);
  if(choices.contains(profile))return profile;
  return choices.contains(_skipperRefined)?_skipperRefined:
      choices.contains(_skipperBalanced)?_skipperBalanced:'Default';
}

// Keep the neutral defaults separate: those are also used for migration,
// explicit Classic, section resets and saved looks. Only full Reset uses this.
Map<String,num> resetPhotoDefaults(Map catalog)=>openingPhotoDefaults(catalog,_skipperRefined);

// Night Portrait and Balanced now use the same scene-aware base.
int _consolidatedNightId(String category,int id,List names){
  if((category=='Profile'||category=='Dither')&&names[id]==_skipperNightPortrait){
    final existing=names.indexOf(_skipperBalanced);
    if(existing>=0)return existing;
  }
  return id;
}

int availableProfile(num? value,Map catalog){
  final names=catalog['Profile'] as List?;
  final id=value?.toInt()??0;
  if(names!=null&&id>=0&&id<names.length&&names[id]!=''&&!_retiredProfiles.contains(names[id]))return _consolidatedNightId('Profile',id,names);
  final balanced=names?.indexOf(_skipperBalanced)??-1;
  return balanced>0?balanced:0;
}
