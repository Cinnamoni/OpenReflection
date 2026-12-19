part of 'main.dart';

class _ChangeDot extends StatelessWidget{
  final bool active;
  const _ChangeDot({required this.active});
  @override Widget build(BuildContext context)=>Semantics(label:tr('Modified'),
    child:Container(width:8,height:8,decoration:BoxDecoration(shape:BoxShape.circle,
      color:active?Colors.black:accent)));
}

double controlHeight(BuildContext context)=>math.max(100.0,58+MediaQuery.textScalerOf(context).scale(16)*2.5);

String _optionNote(String category,String name){
  if(category=='Color')return tr(_colourGuides[name]??(switch(name){
    'Off'=>'Bypass colour calibration.',
    'Official'=>'Use the verified Reflection Frame table.',
    _=>'Use the selected colour table.',
  }));
  if(category=='Dither')return switch(name){
    'Profile default'=>tr('Uses the image profile’s finish.'),
    'Fractal Adaptive'=>tr('Smaller patterns near edges.'),
    'Fractal Miniature'=>tr('Tiny copies of your image.'),
    'Fingerprint'=>tr('Curved ridges and whorls.'),
    'Kuwahara + Jarvis'=>tr('Soft fills and crisp outlines.'),
    'Serpentine Jarvis'=>tr('Wide diffusion for gradients.'),
    'Serpentine Sierra'=>tr('Fine edges and balanced shading.'),
    'Spectra Ostromoukhov'=>tr('Diffusion that varies with tone.'),
    _=>_guide(name),
  };
  if(category=='Profile')return tr(switch(name){
    'Default'=>'Balanced starting point.',
    'Anime'=>'Bold colours and fine outlines.',
    'Cel Shade'=>'Smooth fills, crisp lines and bright highlights.',
    'Manga'=>'High contrast line art.',
    'Nature'=>'Foliage, water and sky.',
    'People'=>'Natural skin tones.',
    'Painting'=>'Painted textures and soft tones.',
    _=>'',
  });
  return '';
}

const _cardTitle=TextStyle(fontSize:16,height:1.2,fontWeight:FontWeight.w600);
const _cardDetail=TextStyle(fontSize:14,height:1.25);
double _linesHeight(BuildContext context,String text,TextStyle style,double width){
  if(text.isEmpty)return 0;
  final painter=TextPainter(text:TextSpan(text:text,style:style),
    textScaler:MediaQuery.textScalerOf(context),textDirection:Directionality.of(context))
    ..layout(maxWidth:math.max(1.0,width));
  final value=painter.height;
  painter.dispose();
  return value;
}

extension _Precision on _StudioState {
  Future<void> exactValue(String key)async{
    final range=sliders[key]!,current=values[key]!.round();
    final form=GlobalKey<FormState>();
    int parsed=current;
    final answer=await showDialog<int>(context:context,builder:(ctx){
      void apply(){if(form.currentState!.validate())Navigator.pop(ctx,parsed);}
      return AlertDialog(scrollable:true,title:Text(sectionName(key)),content:Form(key:form,
        child:TextFormField(autofocus:true,initialValue:'$current',
          keyboardType:TextInputType.numberWithOptions(signed:range.first<0),
          decoration:InputDecoration(labelText:'${range.first} – ${range[1]}',helperText:'${tr("Default")} · ${range.last}'),
          onFieldSubmitted:(_)=>apply(),
          validator:(s){
            final n=int.tryParse(s?.trim()??'');
            if(n==null||n<range.first||n>range[1])return tr('Enter a whole number in range');
            parsed=n;return null;
          })),actions:[
            TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
            FilledButton(onPressed:apply,child:Text(tr('Apply'))),
          ]);
    });
    if(mounted&&answer!=null&&answer!=current)change({key:answer});
  }

  Widget precision(String key,{bool finish=false}){
    final range=sliders[key]!,value=values[key]!.round();
    final title=finish?currentName('Dither'):sectionName(key);
    final label=sectionName(key);
    final percent=const ['Strength','Smoothing','Adaptive sharpening','Texture mix'].contains(key);
    final shown=(value==-1&&key=='Edges')?tr('Auto'):range[1]==1?tr(value==1?'On':'Off'):'$value${percent?"%":""}';
    void set(int next,{bool drag=false}){
      if(values[key]==next)return;
      final was=values[key]!.round();
      if(drag&&!MediaQuery.disableAnimationsOf(context)&&
          (next==range.last||(was-range.last)*(next-range.last)<0))HapticFeedback.selectionClick();
      if(!drag){change({key:next});return;}
      setState(()=>values[key]=next);
      draft(interactiveWidth);
    }
    void reset()=>set(range.last);
    return Column(mainAxisAlignment:MainAxisAlignment.center,children:[
      Expanded(child:Row(children:[
        Expanded(child:TextButton(
          style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:6),foregroundColor:Colors.white),
          onLongPress:()=>helpFor(finish?'Dither':key),onPressed:finish?browse:()=>editorMenu(sliderSection),
          child:Row(children:[
            if(modified(key))const Padding(padding:EdgeInsets.only(right:6),child:_ChangeDot(active:false)),
            Flexible(child:Text(title,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:16,height:1.1))),
            const Icon(Icons.expand_more,size:20,color:accent),
          ]))),
        Tooltip(message:'$label · ${tr("Enter value")}',child:GestureDetector(onDoubleTap:reset,
          child:TextButton(onPressed:()=>exactValue(key),style:TextButton.styleFrom(
            foregroundColor:accent,backgroundColor:Colors.black38,padding:const EdgeInsets.symmetric(horizontal:9)),
            child:Text(shown,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w700))))),
      ])),
      SizedBox(height:48,child:Row(children:[
        IconButton(tooltip:'$label −1',onPressed:value>range.first?()=>set(value-1):null,icon:const Icon(Icons.remove)),
        Expanded(child:GestureDetector(onDoubleTap:reset,child:LayoutBuilder(builder:(ctx,box){
          final fraction=(range.last-range.first)/(range[1]-range.first);
          return Stack(alignment:Alignment.center,children:[
            Positioned(top:1,left:24+(box.maxWidth-48)*fraction-1,
              child:const IgnorePointer(child:ColoredBox(color:Colors.white70,child:SizedBox(width:2,height:8)))),
            Slider(key:finish?const ValueKey('liveStrength'):ValueKey('value-$key'),
              min:range.first.toDouble(),max:range[1].toDouble(),value:value.toDouble(),
              semanticFormatterCallback:(v)=>'$label ${v.round()}${percent?"%":""}',
              onChangeStart:(_)=>beginDrag(['Brightness','Contrast','Saturation'].contains(key)),
              onChangeEnd:(_)=>render(),onChanged:(v)=>set(v.round(),drag:true)),
          ]);
        }))),
        IconButton(tooltip:'$label +1',onPressed:value<range[1]?()=>set(value+1):null,icon:const Icon(Icons.add)),
      ])),
    ]);
  }
}

extension _SendSummary on _StudioState {
  void editSetting(String key){
    setState((){
      folded=false;editing=true;
      if(sliders.containsKey(key)){
        tab='Adjust';adjust=key;
        sliderSection=commands('Dither').contains(key)?'Dither':'Adjust';
      }else{tab=key;}
    });
    if(!sliders.containsKey(key))browse();
  }

  Widget sendSummary(ValueChanged<String> select){
    const choices=['Profile','Color','Dither'];
    return ExpansionTile(title:Text(tr('Image settings')),
      subtitle:Text(choices.map(currentName).join(' · ')),
      children:[
        for(final key in [...choices,if(reason('Strength')==null)'Strength',
          if(commands('Dither').contains('Smoothing'))'Smoothing','Adaptive sharpening'])
          ListTile(title:Text(tr(key=='Color'?'Colours':key=='Dither'?'Dithering':key)),subtitle:Text(choices.contains(key)?currentName(key):'${values[key]!.round()}%',
            style:const TextStyle(color:accent)),trailing:const Icon(Icons.chevron_right),
            onTap:()=>select(key)),
      ]);
  }

  Future<void> reviewSettings(Uint8List image,{bool autoStart=false})async{
    String? target;
    await openPage<bool>(context,Review(image,'Review photo',extra:false,autoStart:autoStart,
      summary:sendSummary((key){target=key;Navigator.of(context).pop(false);})));
    if(mounted&&target!=null)editSetting(target!);
  }
}

Duration _motion(BuildContext context,int ms)=>MediaQuery.disableAnimationsOf(context)
    ?Duration.zero:Duration(milliseconds:ms);

extension _ContextHelp on _StudioState {
  Future<void> helpFor(String field)async{
    final key=field=='Looks'?'Profile':field=='Adjust'?'Brightness':field;
    final range=sliders[key];
    final tip=switch(key){
      'Frame'=>'Fit keeps the whole image. Fill crops the edges. Drag to reframe.',
      'Profile'=>'Start with Default. Try Anime for line art or People for portraits.',
      'Color'=>'Start with Standard. Compare skin tones and reds before sending.',
      'Dither'=>'Start with Automatic. Zoom in to judge grain in smooth areas.',
      'Strength'=>'Lower the strength to reduce visible dots. Check gradients for banding.',
      'Smoothing'=>'Smooth flat areas while keeping outlines. Check fine lines as you increase it.',
      'Adaptive sharpening'=>'Increase gradually until outlines look crisp. Check for bright halos.',
      'Brightness'=>'Raise to reveal shadows. Check that highlights retain detail.',
      'Contrast'=>'Increase to separate dark and light tones.',
      'Saturation'=>'Raise for richer colours. Check skin tones and reds.',
      _=>'Tap the number to enter a value. Double-tap it to reset.',
    };
    final base=defaults;
    final compare=values.containsKey(key)&&base[key]!=null&&values[key]!=base[key];
    final List<_Edit> edits=compare?[{...values,key:base[key]!},{...values}]:<_Edit>[];
    final images=[for(final edit in edits)thumbnail(edit).catchError((_)=>null)];
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      scrollable:true,title:Text(_sections.contains(field)?railName(field):sectionName(field)),
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr(tip)),
        if(range!=null)Text('${tr("Default")} · ${range.last}',style:const TextStyle(color:accent)),
        if(compare)Padding(padding:const EdgeInsets.only(top:12),child:Row(children:[
          for(int i=0;i<2;i++)Expanded(child:Column(children:[
            AspectRatio(aspectRatio:.75,child:FutureBuilder<Uint8List?>(future:images[i],
              builder:(_,s)=>s.hasData?Image.memory(s.data!):const Icon(Icons.photo_outlined))),
            Text(tr(i==0?'Default':'Current')),
          ])),
        ])),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close')))]));
  }
}
