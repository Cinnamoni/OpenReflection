part of 'main.dart';

class _ChangeDot extends StatelessWidget{
  final bool active;
  const _ChangeDot({required this.active});
  @override Widget build(BuildContext context)=>Semantics(label:tr('Modified'),
    child:Container(width:8,height:8,decoration:BoxDecoration(shape:BoxShape.circle,
      color:active?_onAccent:_accentInk)));
}

double controlHeight(BuildContext context)=>math.max(100.0,58+MediaQuery.textScalerOf(context).scale(16)*2.5);

String _optionNote(String category,String name){
  if(category=='Color')return tr(_colourGuides[name]??(switch(name){
    'Off'=>'Bypass colour calibration.',
    _=>'Use the selected colour table.',
  }));
  if(category=='Dither'&&_ditherDetails.containsKey(name))return tr(_ditherDetails[name]!);
  if(category=='Dither')return switch(name){
    _grayDither=>tr('Smooth black-and-white tones without coloured specks.'),
    _oneBitDither=>tr('White paper and one selected physical ink.'),
    'Official'=>tr('Serpentine Floyd–Steinberg at 100% with the selected colour table. No edge damping or sharpening.'),
    'Profile default'=>tr('Uses the image profile’s finish.'),
    'Silk'=>tr('Soft tones and reduced colour noise.'),
    'Adaptive Gradients'=>tr('Softens nearby similar colours for smoother gradients.'),
    'Adaptive'=>tr('Crisp contours, with unrestricted diffusion in shadows.'),
    'Adaptive ordered'=>tr('Smooth shading with fewer dots.'),
    'No Dithering'=>tr('One pigment per pixel.'),
    'Fractal Adaptive'=>tr('Smaller patterns near edges.'),
    'Fractal Miniature'=>tr('Tiny copies of your image.'),
    'Fingerprint'=>tr('Curved ridges and whorls.'),
    'Kuwahara + Jarvis'=>tr('Soft fills and crisp outlines.'),
    'Serpentine Jarvis'=>tr('Wide diffusion for gradients.'),
    'Serpentine Sierra'=>tr('Fine edges and balanced shading.'),
    'Spectra Ostromoukhov'=>tr('Diffusion that varies with tone.'),
    _=>switch(_family(name)){
      'Ordered'=>tr('Regular dot pattern.'),
      'Error diffusion'=>tr('Blended transitions.'),
      'Artistic'=>tr('Decorative pattern.'),
      _=>_guide(name),
    },
  };
  if(category=='Profile')return tr(switch(name){
    'Default'=>'A little extra colour and contrast.',
    'Anime'=>'Bold flat colours and defined outlines.',
    _photosOptimized=>'Natural tones and crisp photographic detail.',
    _grayscaleProfile=>'Smooth greys in black and white.',
    _oneBitProfile=>'Blocky pixels in one ink on white.',
    _animeOptimized=>'Clean outlines and smooth colour fills.',
    _skipperBalanced=>'Smooth shading with fewer dot trails.',
    _skipperSmooth=>'Warmer midtones and smooth gradients.',
    _skipperVivid=>'Rich colour and bold silhouettes.',
    _skipperIdeal=>'Colours that adapt to the scene.',
    _skipperRefined=>'Experimental spectral profile. Fine-grain six-ink mixtures at its default settings.',
    _skipperStronger=>'More texture in large areas of colour.',
    _skipperNightPortrait=>'Guarded night shadows with gentle skin-tone recovery.',
    'Violet Fidelity'=>'Preserve violet and magenta hues within the Skipper ink gamut.',
    'Neon Balance'=>'Distinct purples and bright cyan lights.',
    'Neon Pop'=>'Prioritise overall colour and contrast in highly saturated violet scenes.',
    'Pastel Fidelity'=>'Preserve pale pink, lavender and cyan hues within the panel gamut.',
    'Pastel Balance'=>'Soft colours and delicate highlights.',
    'Pastel Silk'=>'Disperse ink in small microtiles for smooth, high-key gradients.',
    _skipperAnime=>'Even colour fills and smooth greens.',
    'Cel Shade'=>'Crisp strokes and bright highlights.',
    'Manga'=>'Strong black lines and screened greys.',
    'Nature'=>'Richer greens and clearer skies.',
    'Golden Hour'=>'Golden light and warm midtones.',
    'Woodland'=>'Distinct leaves and shaded branches.',
    'Blossom'=>'Bright petals and soft pinks.',
    'Backlight'=>'More detail in backlit subjects.',
    'City Lights'=>'Keep coloured lights clear against dark streets.',
    'Graphic Art'=>'Bold shapes and a regular dot pattern.',
    _artProfile=>'Warm ivory tones and fine texture.',
    'Seascape'=>'Blue water and bright white surf.',
    'People'=>'Soft shadows and warm skin tones.',
    'Painting'=>'Painted textures and soft tones.',
    _=>'',
  });
  return '';
}

const _cardTitle=TextStyle(inherit:false,letterSpacing:0,fontSize:16,height:1.2,fontWeight:FontWeight.w600);
const _cardDetail=TextStyle(inherit:false,letterSpacing:0,fontSize:14,height:1.25);
double _linesHeight(BuildContext context,String text,TextStyle style,double width){
  if(text.isEmpty)return 0;
  final painter=TextPainter(text:TextSpan(text:text,style:style),
    textScaler:MediaQuery.textScalerOf(context),textDirection:Directionality.of(context))
    ..layout(maxWidth:math.max(1.0,width));
  final value=painter.height;
  painter.dispose();
  return value;
}

double _editorOneLineWidth(BuildContext context,Iterable<String> labels,TextStyle style){
  final measure=TextPainter(textDirection:Directionality.of(context),
    textScaler:MediaQuery.textScalerOf(context),locale:Localizations.maybeLocaleOf(context),maxLines:1);
  double width=0;
  for(final text in labels){
    measure.text=TextSpan(text:text,style:style);
    measure.layout();width=math.max(width,measure.width);
  }
  measure.dispose();
  return width.ceilToDouble();
}

// Keep the numeric pill's width independent of the current value so
// the adjacent control label does not jump at a sign or digit boundary.
class _EditorValueLabel extends StatelessWidget{
  final String value;
  final List<String> boundaries;
  final TextStyle? style;
  final Duration duration;
  const _EditorValueLabel(this.value,this.boundaries,{this.style,this.duration=Duration.zero});
  @override Widget build(BuildContext context){
    final resolved=DefaultTextStyle.of(context).style.merge(style)
      .copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()]);
    final width=_editorOneLineWidth(context,boundaries,resolved);
    final label=Text(value,key:ValueKey(value),style:resolved,textAlign:TextAlign.center,
      maxLines:1,softWrap:false);
    return SizedBox(width:width.ceilToDouble(),child:duration==Duration.zero?label:
      AnimatedSwitcher(duration:duration,layoutBuilder:(current,previous)=>Stack(
        alignment:Alignment.center,children:[
          for(final outgoing in previous)ExcludeSemantics(child:outgoing),
          if(current!=null)current,
        ]),child:label));
  }
}

// Android keyboards in the supported languages can enter native digits
// and minus signs. Accept their decimal value without accepting fractions,
// grouping separators or a different radix.
int? _parseEditorWholeNumber(String input){
  final normalized=StringBuffer();
  for(final cp in input.trim().runes){
    if(cp==0x061c||cp==0x200e||cp==0x200f)continue; // bidi formatting
    int mapped=cp;
    for(final zero in const [0x0660,0x06f0,0x0966,0xff10]){
      if(cp>=zero&&cp<=zero+9){mapped=0x30+cp-zero;break;}
    }
    if(cp==0x2212||cp==0xff0d)mapped=0x2d;
    if(cp==0xff0b)mapped=0x2b;
    normalized.writeCharCode(mapped);
  }
  return int.tryParse(normalized.toString(),radix:10);
}

extension _Precision on _StudioState {
  Future<void> exactValue(String key,{int? defaultValue})async{
    final range=sliders[key]!,current=values[key]!.round();
    final id=project;
    final form=GlobalKey<FormState>();
    int parsed=current;
    Widget dialog(BuildContext ctx){
      void apply(){if(form.currentState!.validate())Navigator.pop(ctx,parsed);}
      // Keep the numeric input and its actions visible above the keyboard
      // at accessible text sizes, using the same compact dialog geometry
      // as the Saved looks name field.
      final compact=MediaQuery.textScalerOf(ctx).scale(16)>20||MediaQuery.sizeOf(ctx).width<340;
      final theme=Theme.of(ctx);
      final field=TextFormField(autofocus:true,initialValue:'$current',
        key:_desktop?const ValueKey('windows-exact-value-field'):null,
        keyboardType:TextInputType.numberWithOptions(signed:range.first<0),
        textDirection:_desktop?TextDirection.ltr:null,
        style:_desktop?theme.textTheme.bodyMedium?.copyWith(
          fontFeatures:const [ui.FontFeature.tabularFigures()]):null,
        decoration:InputDecoration(
          labelText:_desktop?tr('Enter value'):'${range.first} – ${range[1]}',
          helperText:_desktop?null:'${tr("Default")} · ${defaultValue??range.last}'),
        onFieldSubmitted:(_)=>apply(),
        validator:(s){
          final n=_parseEditorWholeNumber(s??'');
          if(n==null||n<range.first||n>range[1])return tr('Enter a whole number in range');
          parsed=n;return null;
        });
      final actions=[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Cancel'))),
        FilledButton(onPressed:apply,child:Text(tr('Apply'))),
      ];
      if(_desktop){
        final numeric=theme.textTheme.labelMedium?.copyWith(
          fontFeatures:const [ui.FontFeature.tabularFigures()]);
        return DesktopFormDialog(title:sectionName(key),width:360,
          content:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,
            crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Text(tr('Enter a whole number in range'),style:theme.textTheme.bodyMedium),
              const SizedBox(height:_WinSpace.micro),
              Text('${range.first} – ${range[1]}',key:const ValueKey('windows-exact-value-range'),
                textDirection:TextDirection.ltr,style:numeric),
              const SizedBox(height:_WinSpace.related),
              Wrap(spacing:_WinSpace.related,runSpacing:_WinSpace.micro,
                crossAxisAlignment:WrapCrossAlignment.center,children:[
                  Text(tr('Default'),style:theme.textTheme.bodySmall),
                  Text('${defaultValue??range.last}',key:const ValueKey('windows-exact-value-default'),
                    textDirection:TextDirection.ltr,style:numeric),
                ]),
              const SizedBox(height:_WinSpace.group),
              field,
            ])),actions:actions);
      }
      return AlertDialog(scrollable:true,
        insetPadding:compact?const EdgeInsets.symmetric(horizontal:16,vertical:12):null,
        titlePadding:compact?const EdgeInsets.fromLTRB(16,16,16,8):null,
        contentPadding:compact?const EdgeInsets.symmetric(horizontal:16,vertical:8):null,
        titleTextStyle:compact?theme.textTheme.titleMedium:null,
        title:Text(sectionName(key)),content:Form(key:form,child:field),actions:actions);
    }
    final navigator=Navigator.of(context,rootNavigator:true);
    final answer=await (motionConserve||!_decorativeMotionEnabled(context)?
      navigator.push<int>(_InstantDialogRoute<int>(context:context,builder:dialog,
        themes:InheritedTheme.capture(from:context,to:navigator.context),
        barrierColor:Theme.of(context).dialogTheme.barrierColor??Colors.black54)):
      showDialog<int>(context:context,builder:dialog));
    if(!mounted||!editing||project!=id||answer==null||autoLocked)return;
    // Auto may finish behind the dialog. Compare against the current edit,
    // not the initial text, so Apply can deliberately restore the old value.
    if(answer!=values[key])change({key:answer});
  }

  Widget precision(String key,{bool finish=false,bool desktopInline=false,int? resetValue})=>ValueListenableBuilder<int>(
    valueListenable:sliderMotion,builder:(_,__,___)=>precisionControl(key,finish:finish,desktopInline:desktopInline,resetValue:resetValue));
  Widget precisionControl(String key,{bool finish=false,bool desktopInline=false,int? resetValue}){
    final range=sliders[key]!,value=values[key]!.round();
    final title=finish?currentName('Dither'):sectionName(key);
    final label=sectionName(key);
    final percent=isTableBrightness(key)||const ['Strength','Softness','Ideal softening','Smoothing','Adaptive sharpening','Texture mix'].contains(key);
    String format(int v)=>key=='1-bit threshold'?tr(binaryThresholdName(v)):key=='1-bit ink'?tr(binaryInkName(v)):(v==-1&&key=='Edges')?tr('Auto'):range[1]==1?tr(v==1?'On':'Off'):'$v${percent?"%":""}';
    final shown=format(value);
    void set(int next,{bool drag=false}){
      // Only magnetise pointer drags. Keep keyboard and +/- steps exact.
      if(drag&&sliderPointer&&range[1]-range.first>=100&&(next-range.last).abs()<=1)next=range.last;
      // An existing pointer can keep delivering slider updates despite the
      // AbsorbPointer around a saving editor. Keep the settled save stable.
      if(!editing||autoLocked||returningHome||finishingEditor||openingTransfer||picking||values[key]==next)return;
      final was=values[key]!.round();
      if(drag&&_decorativeMotionEnabled(context)&&
          (next==range.last||(was-range.last)*(next-range.last)<0||
            (next-range.first)~/20!=(was-range.first)~/20))_studioHaptic();
      if(!drag){change({key:next});return;}
      if(!dragging)beginDrag(['Brightness','Contrast','Saturation'].contains(key));
      updatePreview(()=>values[key]=next);
      sliderMotion.value++;
      draft(interactiveWidth);
    }
    void reset()=>set(resetValue??range.last);
    if(desktopInline){
      final color=Theme.of(context).colorScheme;
      return _desktopActions(Padding(padding:const EdgeInsets.symmetric(horizontal:_gap,vertical:_WinSpace.micro),child:Column(
        crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          SizedBox(width:_WinSpace.panel,child:(resetValue==null?modified(key):value!=resetValue)?const Align(
            alignment:AlignmentDirectional.centerStart,child:_ChangeDot(active:false)):null),
          Expanded(child:Tooltip(message:label,child:Text(label,key:ValueKey('windows-label-$key'),softWrap:true))),
          if(range[1]-range.first>1)_DesktopInlineValue(key:ValueKey('windows-inline-value-$key'),
            value:value,minimum:range.first,maximum:range[1],label:label,onCommit:set)
          else Text(shown),
          IconButton(tooltip:'${tr("Reset")} · $label',key:ValueKey('windows-reset-$key'),
            icon:const _StudioIcon(Icons.restart_alt_outlined,size:17),onPressed:value==(resetValue??range.last)?null:reset),
        ]),
        Row(children:[
          IconButton(tooltip:'$label -1',
            padding:EdgeInsets.zero,icon:const _StudioIcon(Icons.remove,size:16),
            onPressed:value>range.first?()=>set(value-1):null),
          Expanded(child:SizedBox(height:30,child:Listener(onPointerDown:(_)=>sliderPointer=true,
          onPointerUp:(_)=>sliderPointer=false,onPointerCancel:(_)=>sliderPointer=false,
          onPointerSignal:(event){
            if(event is! PointerScrollEvent||event.scrollDelta.dy==0||!desktopCommandsAvailable||
                !(HardwareKeyboard.instance.isControlPressed||HardwareKeyboard.instance.isShiftPressed))return;
            GestureBinding.instance.pointerSignalResolver.register(event,(_){
              final fine=HardwareKeyboard.instance.isShiftPressed;
              final delta=event.scrollDelta.dy<0?1:-1;
              set((values[key]!.round()+delta*(fine?1:5)).clamp(range.first,range[1]).toInt());
            });
          },child:GestureDetector(onDoubleTap:reset,child:SliderTheme(data:SliderTheme.of(context).copyWith(
              trackHeight:3,thumbShape:const RoundSliderThumbShape(enabledThumbRadius:6),
              overlayShape:const RoundSliderOverlayShape(overlayRadius:14),inactiveTrackColor:color.outlineVariant),
              child:Slider(key:finish?const ValueKey('liveStrength'):ValueKey('value-$key'),
                min:range.first.toDouble(),max:range[1].toDouble(),value:value.toDouble(),
                semanticFormatterCallback:(v)=>'$label ${format(v.round())}',
                onChangeEnd:(_){if(dragging&&!returningHome&&!finishingEditor)render();},onChanged:(v)=>set(v.round(),drag:sliderPointer))))))),
          IconButton(tooltip:'$label +1',
            padding:EdgeInsets.zero,icon:const _StudioIcon(Icons.add,size:16),
            onPressed:value<range[1]?()=>set(value+1):null),
        ]),
      ])),{'Reset':reset,'Help':()=>helpFor(key)});
    }
    return Column(mainAxisAlignment:MainAxisAlignment.center,children:[
      Expanded(child:Row(children:[
        Expanded(child:TextButton(
          style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:6),foregroundColor:_primaryText),
          onLongPress:()=>helpFor(finish?'Dither':key),onPressed:finish?browse:()=>editorMenu(sliderSection),
          child:Row(children:[
            if(modified(key))const Padding(padding:EdgeInsets.only(right:6),child:_ChangeDot(active:false)),
            Flexible(child:Text(title,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:16,height:1.1))),
            _StudioIcon(Icons.expand_more,size:20,color:_accentInk),
          ]))),
        if(!finish&&inlineAdjustments&&const ['Brightness','Contrast','Saturation'].contains(key))
          adjustmentShortcuts(omitActive:true),
        _desktopActions(Tooltip(message:'$label · ${tr("Enter value")}',child:GestureDetector(onDoubleTap:reset,
          child:TextButton(onPressed:()=>exactValue(key),style:TextButton.styleFrom(
            foregroundColor:_accentInk,backgroundColor:highContrast?surface:_interactive,
            shape:_desktop?null:const StadiumBorder(),side:BorderSide(color:_hairline),
            padding:const EdgeInsets.symmetric(horizontal:14)),
            child:_EditorValueLabel(shown,[format(range.first),format(range[1])],
              duration:dragging||motionConserve?Duration.zero:_motion(context,_Motion.instant),
              style:const TextStyle(fontSize:17,fontWeight:FontWeight.w700))))),{
            'Enter value':()=>exactValue(key),'Reset':reset,'Help':()=>helpFor(finish?'Dither':key),
          }),
      ])),
      SizedBox(height:_target,child:Row(children:[
        IconButton(tooltip:'$label −1',onPressed:value>range.first?()=>set(value-1):null,icon:const _StudioIcon(Icons.remove)),
        Expanded(child:GestureDetector(onDoubleTap:reset,child:LayoutBuilder(builder:(ctx,box){
          final fraction=(range.last-range.first)/(range[1]-range.first);
          return Stack(alignment:Alignment.center,children:[
            Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:_Graduations(
              (value-range.first)/(range[1]-range.first),fraction,range[1]-range.first,
              Directionality.of(ctx)==TextDirection.rtl,highContrast,_accentInk)))),
            SliderTheme(data:SliderTheme.of(ctx).copyWith(
              activeTrackColor:Colors.transparent,inactiveTrackColor:Colors.transparent,
              thumbShape:SliderComponentShape.noThumb,
              overlayShape:const RoundSliderOverlayShape(overlayRadius:24),
              thumbColor:_accentInk,overlayColor:_accentInk.withAlpha(36)),child:
            Listener(onPointerDown:(_)=>sliderPointer=true,
              onPointerSignal:_desktop?(event){
                if(event is! PointerScrollEvent||event.scrollDelta.dy==0||!desktopCommandsAvailable)return;
                GestureBinding.instance.pointerSignalResolver.register(event,(_){
                  final fine=HardwareKeyboard.instance.logicalKeysPressed.contains(LogicalKeyboardKey.shiftLeft)||
                    HardwareKeyboard.instance.logicalKeysPressed.contains(LogicalKeyboardKey.shiftRight);
                  final delta=event.scrollDelta.dy<0?1:-1;
                  set((values[key]!.round()+delta*(fine?1:5)).clamp(range.first,range[1]).toInt());
                });
              }:null,
              onPointerUp:(_)=>sliderPointer=false,onPointerCancel:(_)=>sliderPointer=false,
              child:Slider(key:finish?const ValueKey('liveStrength'):ValueKey('value-$key'),
              min:range.first.toDouble(),max:range[1].toDouble(),value:value.toDouble(),
              semanticFormatterCallback:(v)=>'$label ${format(v.round())}',
              onChangeEnd:(_){if(dragging&&!returningHome&&!finishingEditor)render();},onChanged:(v)=>set(v.round(),drag:true)))),
          ]);
        }))),
        IconButton(tooltip:'$label +1',onPressed:value<range[1]?()=>set(value+1):null,icon:const _StudioIcon(Icons.add)),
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

  Future<String?> selectSendSetting({BuildContext? from}) async {
    final presentingContext=from??context;
    ModalRoute<dynamic>? route;
    final key=await _adaptiveTool<String>(
    context: presentingContext, showDragHandle: true, useSafeArea: true,
    sheetAnimationStyle: motionConserve?AnimationStyle.noAnimation:_sheetMotion(presentingContext),
    builder: (ctx) {
      route=ModalRoute.of(ctx);
      return SafeArea(child: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for(final key in ['Profile','Color','Dither',if(reason('Strength')==null)'Strength',
          if(commands('Dither').contains('Shadow cutoff'))'Shadow cutoff',
          if(commands('Dither').contains('Softness'))'Softness',
          if(commands('Dither').contains('Ideal softening'))'Ideal softening',
          if(commands('Dither').contains('Smoothing'))'Smoothing',
          if(reason('Adaptive sharpening')==null)'Adaptive sharpening'])
          ListTile(title:Text(tr(key=='Color'?'Colours':key=='Dither'?'Dithering':key)),
            subtitle:Text(['Profile','Color','Dither'].contains(key)?currentName(key):
              key=='Shadow cutoff'?'${values[key]!.round()} / 255':'${values[key]!.round()}%',
              style:TextStyle(color:_accentInk)),trailing:const _StudioIcon(Icons.chevron_right),
            onTap:()=>Navigator.pop(ctx,key)),
      ])));
    });
    // Let the chooser leave completely before editing or navigating Review.
    if(key!=null)await route?.completed;
    return key;
  }

  Widget compactSendSummary(VoidCallback? select) => Tooltip(
    message:tr('Image settings'),
    child: InkWell(
      onTap:select, borderRadius:_cardRadius,
      child:Padding(padding:const EdgeInsets.symmetric(horizontal:4,vertical:2),
        child:Row(children:[
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(currentName('Profile'),style:Theme.of(context).textTheme.titleMedium,
              maxLines:2,overflow:TextOverflow.ellipsis),
            const SizedBox(height:3),
            Text('${currentName("Color")} · ${currentName("Dither")}',
              style:Theme.of(context).textTheme.bodySmall,maxLines:2,overflow:TextOverflow.ellipsis),
          ])),
          _StudioIcon(Icons.expand_more,color:_secondaryText),
        ]))));

  Future<void> editSendSummary()async{
    final id=project,ticket=generation;
    final key=await selectSendSetting();
    if(mounted&&foreground&&key!=null&&id==project&&ticket==generation&&
        !editing&&!openingTransfer&&!picking&&!returningHome&&
        ModalRoute.isCurrentOf(context)==true)editSetting(key);
  }

  Future<void> reviewSettings(Uint8List image,{bool autoStart=false,bool seamless=false})async{
    String? target;
    final recipe=Map<String,num>.of(values);
    final id=project,ticket=generation;
    final page=Review(image,'Review photo',extra:false,autoStart:autoStart&&hardware!='other'&&!_desktop,
      hardware:hardware,conserveMotion:motionConserve,
      completionSummary:describe(recipe),allowRating:learnAuto&&!_desktop,
      onLibraryChanged:_desktop?(){if(mounted)setState(()=>savedShelfVersion++);}:null,
      onFavorite:()async{
        if(await bridge.invokeMethod<bool>('favoriteTransfer',id)!=true)
          throw StateError(tr('Project metadata not saved'));
        if(mounted&&id.isNotEmpty)setState((){
          tags[id]={...?tags[id] as Map?,'star':true};
        });
      },
      onSaveProfile:(ctx)async{
        final data=await bridge.invokeMapMethod<String,dynamic>('settings');
        if(!ctx.mounted)return false;
        final saved=jsonDecode(data?['presets']??'{}') as Map;
        if(!await saveLook(ctx,saved,recipe,title:'Save as Profile'))return false;
        if(mounted)setState(()=>looksBank=saved);
        return true;
      },
      summary:Builder(builder:(reviewContext)=>compactSendSummary(()async{
        final key=await selectSendSetting(from:reviewContext);
        if(mounted&&foreground&&reviewContext.mounted&&key!=null&&
            id==project&&ticket==generation&&ModalRoute.isCurrentOf(reviewContext)==true){
          target=key;Navigator.of(reviewContext).pop(false);
        }
      })));
    if(seamless&&!_desktop){
      // Ready and transfer share the same artwork rectangle. No route slide
      // or artificial delay before calling the native send method.
      final route=PageRouteBuilder<bool>(
        transitionDuration:Duration.zero,reverseTransitionDuration:Duration.zero,
        pageBuilder:(_,__,___)=>page);
      await Navigator.of(context).push<bool>(route);
      if(target!=null)await route.completed;
    }else{
      await openPage<bool>(context,page,conserveMotion:motionConserve,sideTransition:true,waitForExit:true);
    }
    if(mounted&&foreground&&target!=null&&id==project&&ticket==generation&&
        !returningHome&&!picking&&ModalRoute.isCurrentOf(context)==true)editSetting(target!);
  }

}


extension _ContextHelp on _StudioState {
  Future<void> helpFor(String field)async{
    final key=field=='Looks'?'Profile':field=='Adjust'?'Brightness':field;
    final range=sliders[key];
    final tip=settingTip(isTableBrightness(key)?'Table brightness':key);
    final base=defaults;
    final compare=values.containsKey(key)&&base[key]!=null&&values[key]!=base[key];
    final List<_Edit> edits=compare?[{...values,key:base[key]!},{...values}]:<_Edit>[];
    final images=[for(final edit in edits)thumbnail(edit).catchError((_)=>null)];
    if(_desktop){
      await showDialog<void>(context:context,builder:(ctx){
        final theme=Theme.of(ctx);
        Widget preview(int i)=>Column(
          key:ValueKey('windows-context-help-preview-$i'),
          mainAxisSize:MainAxisSize.min,children:[
            Text(tr(i==0?'Default':'Current'),style:theme.textTheme.titleSmall,
              textAlign:TextAlign.center),
            const SizedBox(height:_WinSpace.related),
            ConstrainedBox(constraints:const BoxConstraints(maxWidth:132),child:
              AspectRatio(aspectRatio:.75,child:FutureBuilder<Uint8List?>(future:images[i],
                builder:(_,s)=>s.hasData?Image.memory(s.data!):const _StudioIcon(Icons.photo_outlined)))),
          ]);
        return DesktopFormDialog(
          title:_sections.contains(field)?railName(field):sectionName(field),width:420,
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(tr(tip),style:theme.textTheme.bodyMedium),
            if(range!=null)...[
              const SizedBox(height:_WinSpace.related),
              Wrap(spacing:_WinSpace.related,runSpacing:_WinSpace.micro,children:[
                Text(tr('Default'),style:theme.textTheme.bodySmall),
                Text('${range.last}',textDirection:TextDirection.ltr,
                  style:theme.textTheme.labelMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()])),
              ]),
            ],
            if(compare)...[
              const SizedBox(height:_WinSpace.group),
              // AlertDialog requests intrinsic widths. Derive the bounded form
              // width from its shared insets instead of a nested LayoutBuilder.
              if(math.min(420.0,MediaQuery.sizeOf(ctx).width-2*(_WinSpace.panel+_WinSpace.group))>=
                  math.max(280.0,220*MediaQuery.textScalerOf(ctx).scale(16)/16))
                Row(key:const ValueKey('windows-context-help-paired'),
                  crossAxisAlignment:CrossAxisAlignment.start,children:[
                    Expanded(child:preview(0)),const SizedBox(width:_WinSpace.related),Expanded(child:preview(1)),
                  ])
              else Column(key:const ValueKey('windows-context-help-stacked'),
                crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                  preview(0),const SizedBox(height:_WinSpace.group),preview(1),
                ]),
            ],
          ]),
          actions:[TextButton(key:const ValueKey('windows-context-help-close'),
            autofocus:true,onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close')))]);
      });
      return;
    }
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      scrollable:true,title:Text(_sections.contains(field)?railName(field):sectionName(field)),
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr(tip)),
        if(range!=null)Text('${tr("Default")} · ${range.last}',style:TextStyle(color:_accentInk)),
        if(compare)Padding(padding:const EdgeInsets.only(top:12),child:Row(children:[
          for(int i=0;i<2;i++)Expanded(child:Column(children:[
            AspectRatio(aspectRatio:.75,child:FutureBuilder<Uint8List?>(future:images[i],
              builder:(_,s)=>s.hasData?Image.memory(s.data!):const _StudioIcon(Icons.photo_outlined))),
            Text(tr(i==0?'Default':'Current')),
          ])),
        ])),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close')))]));
  }
}

// The slider uses a 24 px overlay radius. Match its horizontal travel so
// ticks align with the thumb even for asymmetric ranges and RTL layouts.
class _Graduations extends CustomPainter {
  final double value,home;
  final int steps;
  final bool rtl,contrast;
  final Color ink;
  const _Graduations(this.value,this.home,this.steps,this.rtl,this.contrast,this.ink);
  @override void paint(Canvas canvas,Size size){
    final width=size.width-48;
    if(width<=0)return;
    double x(double t)=>24+(rtl?1-t:t)*width;
    final mid=size.height/2;
    final brush=Paint()..strokeCap=StrokeCap.round;
    final divisions=steps<=10?steps:width>=210?40:20;
    for(int i=0;i<=divisions;i++){
      final t=i/divisions;
      final major=i%5==0||divisions<=10||i*2==divisions;
      final proximity=1.0-(t-value).abs();
      final half=major?9.0:3.0+2*proximity;
      brush..strokeWidth=major?1.7:1.1
        ..color=t>=math.min(home,value)&&t<=math.max(home,value)?ink:
          contrast?_primaryText:major?_secondaryText:_primaryText.withAlpha((65+65*proximity).round());
      canvas.drawLine(Offset(x(t),mid-half),Offset(x(t),mid+half),brush);
    }
    canvas.drawCircle(Offset(x(home),mid+14),2.2,brush..color=_primaryText);
    canvas.drawLine(Offset(x(value),mid-15),Offset(x(value),mid+15),
      brush..strokeWidth=3.0..color=ink);
  }
  @override bool shouldRepaint(_Graduations old)=>old.value!=value||old.home!=home||
    old.steps!=steps||old.rtl!=rtl||old.contrast!=contrast||old.ink!=ink;
}



/// A compact numeric field remembers in-progress typing while the approved
/// value stays authoritative. Only a validated submit changes the edit.
class _DesktopInlineValue extends StatefulWidget{
  final int value,minimum,maximum;
  final String label;
  final ValueChanged<int> onCommit;
  const _DesktopInlineValue({super.key,required this.value,required this.minimum,
    required this.maximum,required this.label,required this.onCommit});
  @override State<_DesktopInlineValue> createState()=>_DesktopInlineValueState();
}
class _DesktopInlineValueState extends State<_DesktopInlineValue>{
  late final controller=TextEditingController(text:'${widget.value}');
  final focus=FocusNode();
  final fieldScroll=ScrollController(keepScrollOffset:false);
  bool invalid=false;
  @override void initState(){super.initState();focus.addListener(blur);}
  void blur(){if(!focus.hasFocus){controller.text='${widget.value}';if(invalid&&mounted)setState(()=>invalid=false);}}
  @override void didUpdateWidget(covariant _DesktopInlineValue old){
    super.didUpdateWidget(old);
    if(old.value!=widget.value){controller.text='${widget.value}';invalid=false;}
  }
  @override void dispose(){fieldScroll.dispose();focus.removeListener(blur);focus.dispose();controller.dispose();super.dispose();}
  void submit(String input){
    final next=_parseEditorWholeNumber(input);
    if(next==null||next<widget.minimum||next>widget.maximum){setState(()=>invalid=true);return;}
    setState(()=>invalid=false);widget.onCommit(next);focus.unfocus();
  }
  @override Widget build(BuildContext context)=>Focus(canRequestFocus:false,onKeyEvent:(_,event){
    if(event is! KeyDownEvent)return KeyEventResult.ignored;
    if(event.logicalKey==LogicalKeyboardKey.escape){
      focus.unfocus();
      return KeyEventResult.handled;
    }
    if(event.logicalKey==LogicalKeyboardKey.arrowUp||event.logicalKey==LogicalKeyboardKey.arrowDown){
      final value=_parseEditorWholeNumber(controller.text);
      if(value==null||value<widget.minimum||value>widget.maximum){
        setState(()=>invalid=true);
      }else{
        final delta=event.logicalKey==LogicalKeyboardKey.arrowUp?1:-1;
        final next=(value+delta*(HardwareKeyboard.instance.isShiftPressed?10:1)).clamp(widget.minimum,widget.maximum).toInt();
        widget.onCommit(next);
        controller.text='$next';
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  },child:Column(mainAxisSize:MainAxisSize.min,children:[
    SizedBox(width:68+math.max(0.0,MediaQuery.textScalerOf(context).scale(14)-14)*3,child:Tooltip(
    message:'${widget.label} · ${widget.minimum} – ${widget.maximum}',
    child:Listener(onPointerSignal:(event){
      if(!focus.hasFocus||event is! PointerScrollEvent||event.scrollDelta.dy==0)return;
      GestureBinding.instance.pointerSignalResolver.register(event,(_){
        if(!mounted||!focus.hasFocus)return;
        final value=_parseEditorWholeNumber(controller.text);
        if(value==null||value<widget.minimum||value>widget.maximum)return;
        final step=HardwareKeyboard.instance.isShiftPressed?10:1;
        final next=(value+(event.scrollDelta.dy<0?step:-step)).clamp(widget.minimum,widget.maximum).toInt();
        widget.onCommit(next);
        controller.text='$next';
      });
    },child:TextField(scrollController:fieldScroll,controller:controller,focusNode:focus,textAlign:TextAlign.center,
      keyboardType:const TextInputType.numberWithOptions(signed:true),
      style:Theme.of(context).textTheme.bodyMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()]),
      decoration:InputDecoration(isDense:true,contentPadding:const EdgeInsets.all(_WinSpace.micro),
        constraints:BoxConstraints(minHeight:_WinSpace.commandHeight(context)),
        semanticCounterText:invalid?tr('Enter a whole number in range'):null,
        focusedBorder:invalid?OutlineInputBorder(borderRadius:_desktopControlRadius,borderSide:BorderSide(color:Theme.of(context).colorScheme.error,width:2)):null,
        enabledBorder:invalid?OutlineInputBorder(borderRadius:_desktopControlRadius,borderSide:BorderSide(color:Theme.of(context).colorScheme.error,width:2)):null),
      onSubmitted:submit,onEditingComplete:(){},onChanged:(_){if(invalid)setState(()=>invalid=false);} )))),
    if(invalid)Semantics(liveRegion:true,child:Text('${widget.minimum} … ${widget.maximum}',
      style:Theme.of(context).textTheme.labelSmall?.copyWith(color:Theme.of(context).colorScheme.error))),
  ]));
}
