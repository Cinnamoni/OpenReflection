// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// A saved view of current Library records, never a list of copied photos.
class DesktopSmartCollection {
  final String id,name,order;
  final int scope;
  final Map<String,String> rules;
  DesktopSmartCollection({required this.id,required this.name,required this.scope,
    required this.order,required Map<String,String> rules}):rules=Map.unmodifiable(rules);
  static const scopes=['Projects','Favourites','Sent'];
  static const orders=['Recent','Oldest first','Name','Size','Date created','Recently sent','Most sent','Highest rating','Colour label'];
  static const keys=['Star rating','Colour label','Favourites','Sent','Album','Profile'];
  static bool validRule(String key,String value)=>switch(key){
    'Star rating'=>DesktopLibraryClassification.ratingNames.contains(value),
    'Colour label'=>DesktopLibraryClassification.labelNames.containsValue(value),
    'Favourites'=>value=='Favourites',
    'Sent'=>value=='Sent'||value=='Never sent',
    'Album'||'Profile'=>value.trim().isNotEmpty&&value.length<=200&&!value.codeUnits.any((c)=>c<32),
    _=>false,
  };
  Map<String,Object> toJson()=>{'id':id,'name':name,'scope':scope,'order':order,'rules':rules};
  static List<DesktopSmartCollection>? decode(Object? encoded){
    if(encoded is! String)return null;
    try{
      final raw=jsonDecode(encoded);
      if(raw is! List||raw.length>100)return null;
      final ids=<String>{},names=<String>{},result=<DesktopSmartCollection>[];
      for(final row in raw){
        if(row is! Map||row.length!=5)return null;
        final id=row['id'],name=row['name'],scope=row['scope'],order=row['order'],rules=row['rules'];
        if(id is! String||!RegExp(r'^[0-9]{12,20}$').hasMatch(id)||name is! String||
          name.trim().isEmpty||name.length>80||name!=name.trim()||name.codeUnits.any((c)=>c<32)||
          scope is! int||scope<0||scope>=scopes.length||order is! String||!orders.contains(order)||
          rules is! Map||rules.length>keys.length||!ids.add(id)||!names.add(name.toLowerCase()))return null;
        final checked=<String,String>{};
        for(final entry in rules.entries){
          if(entry.key is! String||entry.value is! String||!validRule(entry.key,entry.value))return null;
          checked[entry.key]=entry.value;
        }
        result.add(DesktopSmartCollection(id:id,name:name,scope:scope,order:order,rules:checked));
      }
      return List.unmodifiable(result);
    }catch(_){return null;}
  }
  bool matches(Map row,DesktopLibraryClassification classification,
      {required bool classificationAvailable,required String? profile})=>rules.entries.every((e)=>switch(e.key){
    'Star rating'=>classificationAvailable&&classification.ratingName==e.value,
    'Colour label'=>classificationAvailable&&classification.labelName==e.value,
    'Favourites'=>row['star']==true,
    'Sent'=>((row['count']??0)>0)==(e.value=='Sent'),
    'Album'=>row['album']==e.value,
    'Profile'=>profile==e.value,
    _=>false,
  });
}

class _DesktopSmartCollectionEditor extends StatefulWidget{
  final DesktopSmartCollection initial;
  final Map<int,Map<String,Set<String>>> options;
  final Set<String> otherNames;
  final bool creating;
  const _DesktopSmartCollectionEditor({required this.initial,required this.options,
    required this.otherNames,required this.creating});
  @override State<_DesktopSmartCollectionEditor> createState()=>_DesktopSmartCollectionEditorState();
}
class _DesktopSmartCollectionEditorState extends State<_DesktopSmartCollectionEditor>{
  late final name=TextEditingController(text:widget.initial.name);
  late int scope=widget.initial.scope;
  late String order=widget.initial.order;
  late final rules=Map<String,String>.of(widget.initial.rules);
  @override void dispose(){name.dispose();super.dispose();}
  String? get nameError{
    final value=name.text.trim();
    if(value.isEmpty||value.length>80||value.codeUnits.any((c)=>c<32))return tr('Enter a collection name');
    if(widget.otherNames.contains(value.toLowerCase()))return tr('A smart collection with this name already exists');
    return null;
  }
  @override Widget build(BuildContext context){
    final theme=Theme.of(context),media=MediaQuery.of(context);
    final short=media.size.height<420+math.max(0.0,media.textScaler.scale(24)-24)*3;
    final columns=!short&&media.size.width>=720&&media.textScaler.scale(16)<=20.8;
    final title=Text(tr(widget.creating?'New smart collection':'Edit smart collection'));
    // Field pairs follow reading order, with equal widths and the same
    // controls mounted in a single column when space or text needs it.
    Widget pair(Widget first,Widget second)=>columns?Row(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Expanded(child:first),const SizedBox(width:12),Expanded(child:second),
      ]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        first,const SizedBox(height:8),second,
      ]);
    final source=DropdownButtonFormField<int>(key:const ValueKey('windows-smart-scope'),value:scope,isExpanded:true,
      decoration:InputDecoration(labelText:tr('Source collection')),
      items:[for(int i=0;i<DesktopSmartCollection.scopes.length;i++)
        DropdownMenuItem(value:i,child:Text(tr(DesktopSmartCollection.scopes[i]),overflow:TextOverflow.ellipsis))],
      onChanged:(value){if(value!=null)setState((){
        scope=value;
        for(final key in ['Album','Profile'])if(!(widget.options[scope]?[key]?.contains(rules[key])??false))rules.remove(key);
      });});
    final sort=DropdownButtonFormField<String>(key:const ValueKey('windows-smart-order'),value:order,isExpanded:true,
      decoration:InputDecoration(labelText:tr('Sort order')),
      items:[for(final value in DesktopSmartCollection.orders)
        DropdownMenuItem(value:value,child:Text(tr(value),overflow:TextOverflow.ellipsis))],
      onChanged:(value){if(value!=null)setState(()=>order=value);});
    final fields=Column(
      mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(tr('Smart collections update automatically; they never move or copy your photos.'),
          style:theme.textTheme.bodyMedium?.copyWith(
            color:highContrast?theme.colorScheme.onSurface:theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height:12),
        TextField(key:const ValueKey('windows-smart-name'),controller:name,maxLength:80,
          decoration:InputDecoration(labelText:tr('Collection name'),errorText:nameError),
          onChanged:(_)=>setState((){})),
        const SizedBox(height:8),
        pair(source,sort),
        const SizedBox(height:12),
        const Divider(height:1),
        const SizedBox(height:12),
        for(int i=0;i<DesktopSmartCollection.keys.length;i+=2)...[
          pair(rulePicker(DesktopSmartCollection.keys[i]),rulePicker(DesktopSmartCollection.keys[i+1])),
          if(i+2<DesktopSmartCollection.keys.length)const SizedBox(height:8),
        ],
      ]);
    final actions=<Widget>[
      TextButton(onPressed:()=>Navigator.pop(context),child:Text(tr('Cancel'))),
      FilledButton(key:const ValueKey('windows-smart-save'),onPressed:nameError!=null?null:()=>Navigator.pop(context,
        DesktopSmartCollection(id:widget.initial.id,name:name.text.trim(),scope:scope,order:order,rules:rules)),
        child:Text(tr('Save collection'))),
    ];
    if(short){
      // At short heights and magnified text, fixed title/actions can use
      // the entire dialog. Scroll the whole form so Save stays reachable.
      return Dialog(insetPadding:const EdgeInsets.all(8),child:ConstrainedBox(
        constraints:const BoxConstraints(maxWidth:468),child:SingleChildScrollView(
          padding:const EdgeInsets.all(16),child:Column(
            mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,
            children:[
              DefaultTextStyle(style:Theme.of(context).textTheme.titleLarge!,child:title),
              const SizedBox(height:12),fields,const SizedBox(height:12),
              Wrap(alignment:WrapAlignment.end,spacing:8,runSpacing:4,children:actions),
            ]))));
    }
    return AlertDialog(title:title,
      titlePadding:const EdgeInsetsDirectional.fromSTEB(20,16,20,0),
      contentPadding:const EdgeInsetsDirectional.fromSTEB(20,8,20,12),
      actionsPadding:const EdgeInsetsDirectional.fromSTEB(16,0,16,12),
      content:SizedBox(width:columns?520:420,child:SingleChildScrollView(child:fields)),actions:actions);
  }
  Widget rulePicker(String key){
    final available=<String>{...(widget.options[scope]?[key]??const <String>{}),if(rules[key]!=null)rules[key]!};
    return DropdownButtonFormField<String>(key:ValueKey('windows-smart-rule:$key'),
      value:rules[key]??'',isExpanded:true,decoration:InputDecoration(labelText:tr(key)),
      items:[
        DropdownMenuItem(value:'',child:Text(tr('Any'))),
        for(final value in available)
          DropdownMenuItem(value:value,child:Text(key=='Album'||key=='Profile'?value:tr(value),overflow:TextOverflow.ellipsis)),
      ],
      onChanged:(value){if(value!=null)setState((){if(value.isEmpty)rules.remove(key);else rules[key]=value;});});
  }
}
