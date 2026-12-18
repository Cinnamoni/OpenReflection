part of 'main.dart';

String _projectTitle(List row,Map tags)=>tags[row[0]]?['name']??
  'Photo ${DateTime.fromMillisecondsSinceEpoch(row[1]).toString().substring(0,16)}';

class _ProjectsPage extends StatefulWidget{
  final List rows;
  final Map tags;
  const _ProjectsPage(this.rows,this.tags);
  @override State<_ProjectsPage> createState()=>_ProjectsPageState();
}
class _ProjectsPageState extends State<_ProjectsPage>{
  String query='',order='Recent';
  String? album;
  bool favourites=false;
  final marked=<String>{};
  Map info(String id)=>widget.tags.putIfAbsent(id,()=>{});
  int bytes(List row)=>row.length>3?row[3] as int:0;
  Future<void> persist()async{
    await bridge.invokeMethod('projectTags',jsonEncode(widget.tags));
    if(mounted)setState((){});
  }
  Future<void> edit(String id,String key)async{
    final text=await _nameDialog(context,key=='name'?'Rename project':'Album name · blank to remove',
      initial:info(id)[key]??'');
    if(text==null)return;
    if(text.isEmpty){info(id).remove(key);}else{info(id)[key]=text;}
    album=null;await persist();
  }
  Future<void> remove()async{
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text('Delete ${marked.length} projects?'),content:const Text('This removes saved edits and working copies. Gallery photos stay unchanged.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Delete')))]));
    if(yes!=true)return;
    for(final id in marked.toList()){
      await bridge.invokeMethod('removeProject',id);
      widget.rows.removeWhere((row)=>row[0]==id);widget.tags.remove(id);marked.remove(id);
    }
    album=null;await persist();
  }
  @override Widget build(BuildContext context){
    final albums=<String>{};
    int total=0;
    final rows=<List>[];
    for(final row in widget.rows){
      total+=bytes(row);
      final fields=info(row[0]);
      if(fields['album']!=null)albums.add(fields['album']);
      if(favourites&&fields['star']!=true||album!=null&&fields['album']!=album)continue;
      if(!'${_projectTitle(row,widget.tags)} ${fields["album"]??""}'.toLowerCase().contains(query))continue;
      rows.add(row);
    }
    if(order=='Name')rows.sort((a,b)=>_projectTitle(a,widget.tags).compareTo(_projectTitle(b,widget.tags)));
    if(order=='Size')rows.sort((a,b)=>bytes(b).compareTo(bytes(a)));
    return Scaffold(appBar:AppBar(title:Text('Projects · ${(total/1048576).toStringAsFixed(1)} MB'),
      actions:[if(marked.isNotEmpty)IconButton(tooltip:'Delete selected',onPressed:remove,icon:const Icon(Icons.delete_outline))]),
      body:SafeArea(child:Column(children:[
        Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(
          decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search photos and albums'),
          onChanged:(s)=>setState(()=>query=s.toLowerCase().trim()))),
        SizedBox(height:56,child:ListView(scrollDirection:Axis.horizontal,children:[
          IconButton(tooltip:'Favourites',onPressed:()=>setState(()=>favourites=!favourites),
            icon:Icon(favourites?Icons.favorite:Icons.favorite_border,color:accent)),
          DropdownButton<String>(value:order,items:[for(final k in ['Recent','Name','Size'])DropdownMenuItem(value:k,child:Text(k))],
            onChanged:(s)=>setState(()=>order=s??'Recent')),
          const SizedBox(width:12),
          for(final a in albums)FilterChip(selected:a==album,label:Text(a),onSelected:(v)=>setState(()=>album=v?a:null))
        ])),
        Expanded(child:ListView.builder(itemCount:rows.length,itemBuilder:(_,i){
          final row=rows[i];final String id=row[0];final fields=info(id);
          void select()=>setState((){if(!marked.remove(id))marked.add(id);});
          return ListTile(leading:marked.contains(id)?const Icon(Icons.check_circle,color:accent):
            row[2]==null?const Icon(Icons.photo_outlined):Image.memory(row[2],width:42,fit:BoxFit.cover),
            title:Text(_projectTitle(row,widget.tags),overflow:TextOverflow.ellipsis),
            subtitle:Text('${fields["album"]??"Unfiled"} · ${(bytes(row)/1048576).toStringAsFixed(1)} MB'),
            onLongPress:select,onTap:marked.isNotEmpty?select:()=>Navigator.pop(context,id),
            trailing:PopupMenuButton<String>(onSelected:(s)async{
              if(s=='select'){select();return;}
              if(s=='star'){fields['star']=fields['star']!=true;await persist();return;}
              await edit(id,s);
            },itemBuilder:(_)=>[
              const PopupMenuItem(value:'name',child:Text('Rename')),
              const PopupMenuItem(value:'album',child:Text('Set album')),
              PopupMenuItem(value:'star',child:Text(fields['star']==true?'Unfavourite':'Favourite')),
              const PopupMenuItem(value:'select',child:Text('Select for deletion')),
            ]));
        }))
      ])));
  }
}
