// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Language packs are discovered from the bundled folder, not a hard-coded list.
class AppLanguage {
  final String code,name;
  final bool rtl;
  final Map<String,String> strings;
  const AppLanguage(this.code,this.name,this.rtl,this.strings);
  factory AppLanguage.fromJson(Map<String,dynamic> json){
    final code=json['code'],name=json['name'],direction=json['rtl'],raw=json['strings'];
    if(code is! String||!RegExp(r'^[a-z]{2,3}(?:-[A-Za-z]{2,4})?$').hasMatch(code)||
      name is! String||name.trim().isEmpty||direction is! bool||raw is! Map||
      raw.entries.any((e)=>e.key is! String||e.value is! String))throw const FormatException('Invalid language pack');
    return AppLanguage(code,name,direction,Map<String,String>.unmodifiable(raw.cast<String,String>()));
  }
  Locale get locale{
    if(code=='en')return const Locale('en','GB');
    final parts=code.split('-');
    return Locale.fromSubtags(languageCode:parts.first,
      scriptCode:parts.length==2&&parts.last.length==4?parts.last:null,
      countryCode:parts.length==2&&parts.last.length==2?parts.last.toUpperCase():null);
  }
}
const _englishFallback=AppLanguage('en','English (UK)',false,{});
Map<String,AppLanguage> _languagePacks={'en':_englishFallback};
final _reverseLanguageKeys=<String,Set<String>>{};
final appLanguageCode=ValueNotifier<String>('en');
Future<void>? _languageLoading;
bool _languagePacksLoaded=false;
AppLanguage get currentLanguage=>_languagePacks[appLanguageCode.value]??_englishFallback;
List<AppLanguage> get availableLanguages{
  final values=_languagePacks.values.toList();
  int rank(String code)=>code=='en'?0:code=='en-US'?1:code=='nb'?2:3;
  values.sort((a,b){final order=rank(a.code).compareTo(rank(b.code));return order==0?a.code.compareTo(b.code):order;});
  return values;
}
Future<void> loadLanguagePacks()=>_languageLoading??=_discoverLanguagePacks();
Future<void> _discoverLanguagePacks()async{
  final found=<String,AppLanguage>{'en':_englishFallback};
  try{
    final manifest=await AssetManifest.loadFromAssetBundle(rootBundle);
    for(final path in manifest.listAssets()){
      if(!RegExp(r'^assets/languages/[a-z]{2,3}(?:-[A-Za-z]{2,4})?\.json$').hasMatch(path))continue;
      try{
        final value=jsonDecode(await rootBundle.loadString(path)) as Map<String,dynamic>;
        final language=AppLanguage.fromJson(value);
        if(path=='assets/languages/${language.code}.json')found[language.code]=language;
      }catch(_){/* A malformed optional language does not block the app. */}
    }
  }catch(_){/* English is always available even if assets are unavailable. */}
  _languagePacks=Map.unmodifiable(found);
  _languagePacksLoaded=true;
  _helpSearchIndex.clear();
  _reverseLanguageKeys.clear();
  for(final pack in found.values){
    for(final entry in pack.strings.entries){
      if(entry.key!=entry.value)_reverseLanguageKeys.putIfAbsent(entry.value,()=>{}).add(entry.key);
    }
  }
}
void selectAppLanguage(String code){
  appLanguageCode.value=_languagePacks.containsKey(code)?code:'en';
}
String savedAppLanguage(Map? settings){
  final code=settings?['languageCode'];
  return code is String?code:settings?['norwegian']==true?'nb':'en';
}
String tr(String text){
  if(_desktop)text=const {
    'Send':'Save to file','Send photo':'Save photo','Sent':'Exported',
    'Sent photos':'Exported photos','Sent history limit':'Export history limit',
    'Keep sent photos':'Keep exported photos','Keep a local copy of images sent to the frame.':'Keep a local copy of saved images.',
    'Favourites and sent photos':'Favourites and exported photos',
  }[text]??text;
  return currentLanguage.strings[text]??text;
}
Iterable<String> sourceKeysFor(String text)=>_reverseLanguageKeys[text]??const <String>{};
String trFormat(String text,Map<String,Object> values){
  return tr(text).replaceAllMapped(RegExp(r'\{([a-zA-Z][a-zA-Z0-9_]*)\}'),(m)=>values[m[1]]?.toString()??m[0]!);
}
Iterable<String> translationsOf(String text) sync*{
  yield text;
  for(final pack in _languagePacks.values){
    final value=pack.strings[text];
    if(value!=null&&value!=text)yield value;
  }
}
String normalizedLanguageSearch(String text)=>text.toLowerCase().replaceAll('colour','color')
  .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+',unicode:true),' ').trim();

/// Kept as a compatibility accessor for older tests and migrated settings.
bool get norwegian=>appLanguageCode.value=='nb';
set norwegian(bool value)=>appLanguageCode.value=value?'nb':'en';
Locale get widgetLocale{
  final locale=currentLanguage.locale;
  return GlobalMaterialLocalizations.delegate.isSupported(locale)?locale:const Locale('en');
}
List<Locale> get widgetLocales=>{const Locale('en'),for(final pack in availableLanguages)
  if(GlobalMaterialLocalizations.delegate.isSupported(pack.locale))pack.locale}.toList();
