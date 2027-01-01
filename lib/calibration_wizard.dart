part of 'main.dart';

// Stored only on the phone, separately for each hardware type. No active
// calibration is changed by draft persistence or the first professional sheet.
class _CalibrationWizard extends StatefulWidget{
  final String hardware,saved;
  final List<String> banks;
  final bool lightweight;
  const _CalibrationWizard({required this.hardware,required this.saved,required this.banks,required this.lightweight});
  @override State<_CalibrationWizard> createState()=>_CalibrationWizardState();
}
class _CalibrationWizardState extends State<_CalibrationWizard>{
  bool professional=false,busy=false;
  int step=0; // prepare, transfer 1, capture 1, transfer 2, capture 2, retired validation step, save
  Int32List? first;
  @override void initState(){
    super.initState();
    try{
      if(widget.saved.isEmpty)return;
      final data=jsonDecode(widget.saved) as Map;
      professional=data['professional']==true;
      first=data['first'] is List?Int32List.fromList((data['first'] as List).cast<int>()):null;
      step=(data['step'] as int).clamp(0,6);
      if(step==5)step=6; // Earlier builds already applied the calibration before validation.
      if((step==3||step==4)&&(!professional||first?.length!=51)){step=0;first=null;}
    }catch(_){step=0;first=null;professional=false;}
  }
  Future<void> persist()async{
    final stored=await bridge.invokeMethod<bool>('calibrationDraft',jsonEncode({
      'step':step,'professional':professional,if(first!=null)'first':first!.toList(),
    }));
    if(stored!=true)throw StateError(tr('Could not save calibration session'));
  }
  Future<void> advance(int next)async{
    if(!mounted)return;
    setState(()=>step=next);
    await persist();
  }
  Future<void> run(Future<void> Function() action)async{
    if(busy)return;
    setState(()=>busy=true);
    try{await action();}catch(e){if(mounted)notice(context,e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> transfer(int page)async{
    final bytes=await bridge.invokeMethod<Uint8List>('chart',page);
    if(!mounted||bytes==null)throw StateError(tr('Could not prepare chart'));
    final sent=await openPage<bool>(context,Review(bytes,
      professional?'Calibration chart · Sheet ${page+1}':'Calibration chart'));
    if(sent!=true||!mounted)return;
    await advance(page==0?2:4);
  }
  Future<void> capture(int page,String mode)async{
    final scan=await bridge.invokeMethod<Map>(mode,professional?page:-2);
    if(scan==null)return;
    try{
      if(!mounted)return;
      final accepted=await openPage<bool>(context,ChartReview(scan,requiredPage:professional?page:null));
      if(accepted!=true||!mounted)return;
      if(professional&&page==0){
        final measured=await bridge.invokeMethod<Int32List>('acceptSheet');
        if(measured==null||measured.length!=51)throw StateError(tr('Measure all patches on sheet 1.'));
        first=measured;
        await advance(3);
      }else{
        final installed=professional?
          await bridge.invokeMethod<bool>('applyProfessional',first):
          await bridge.invokeMethod<bool>('apply',true);
        if(installed!=true)throw StateError(tr('Could not apply calibration'));
        first=null;
        await advance(6);
      }
    }finally{await bridge.invokeMethod('releaseScan');}
  }
  Future<void> restart()async{
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(tr('Restart calibration?')),
      content:Text(tr('Discard this unfinished session. Active measured colours remain unchanged.')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Restart')))]));
    if(ok!=true||!mounted)return;
    setState((){step=0;first=null;});
    if(await bridge.invokeMethod<bool>('calibrationDraft')!=true)throw StateError(tr('Could not save calibration session'));
  }
  Future<void> finish({bool save=false})async{
    if(save){
      final name=await _nameDialog(context,tr('Calibration name'));
      if(name==null||name.trim().isEmpty||!mounted)return;
      if(widget.banks.contains(name.trim()))throw StateError(tr('Choose a unique name'));
      if(await bridge.invokeMethod<bool>('panelSave',name.trim())!=true)throw StateError(tr('Could not save calibration'));
    }
    if(await bridge.invokeMethod<bool>('calibrationDraft')!=true)throw StateError(tr('Could not save calibration session'));
    if(mounted)Navigator.pop(context);
  }
  Widget action(String name,IconData icon,Future<void> Function() callback,{bool primary=false}){
    return _calibrationAction(name,icon,busy?null:()=>run(callback),primary:primary);
  }
  List<Widget> captureActions(int page)=>[
    Text(tr('Wait until the frame has fully refreshed. Keep all four rings visible and avoid glare.')),
    const SizedBox(height:12),
    action('Choose chart photo',Icons.photo_library_outlined,()=>capture(page,'sample')),
    action('Transfer chart again',Icons.nfc,()=>transfer(page)),
  ];
  @override Widget build(BuildContext context){
    final stages=professional?[0,1,2,3,4,6]:[0,1,2,6];
    final labels={0:'Preparation',1:'Transfer sheet 1',2:'Capture sheet 1',
      3:'Transfer sheet 2',4:'Capture sheet 2',6:'Save calibration'};
    final position=stages.indexOf(step).clamp(0,stages.length-1);
    final theme=Theme.of(context).textTheme;
    final animate=_decorativeMotionEnabled(context)&&!widget.lightweight;
    final title=tr('Camera calibration');
    final scaler=MediaQuery.textScalerOf(context);
    final flexibleHeading=!_desktop&&scaler.scale(20)>26;
    PreferredSizeWidget? enlargedHeading;
    if(flexibleHeading){
      // Two independent safe rows instead of forcing full-sized text
      // between both Back and Restart targets. AppBar owns the system
      // insets for its toolbar and bottom; do not apply them twice.
      final style=(Theme.of(context).appBarTheme.titleTextStyle??
        Theme.of(context).textTheme.titleLarge??const TextStyle(fontSize:20)).copyWith(inherit:false);
      const inset=16.0;
      final titleWidth=math.max(1.0,MediaQuery.sizeOf(context).width-
        MediaQuery.paddingOf(context).horizontal-2*inset);
      final text=TextPainter(text:TextSpan(text:title,style:style),
        textDirection:Directionality.of(context),textScaler:scaler,
        textAlign:TextAlign.center)..layout(maxWidth:titleWidth);
      final height=text.height.ceilToDouble()+8;
      text.dispose();
      enlargedHeading=PreferredSize(preferredSize:Size.fromHeight(height),
        child:Padding(padding:const EdgeInsets.symmetric(horizontal:inset,vertical:4),
          child:Semantics(header:true,namesRoute:true,
            child:Text(title,style:style,textScaler:scaler,softWrap:true,textAlign:TextAlign.center))));
    }

    return PopScope(canPop:!busy,child:Scaffold(
      appBar:AppBar(title:flexibleHeading?null:Text(title),bottom:enlargedHeading,actions:[
        IconButton(tooltip:tr('Restart calibration'),onPressed:busy?null:()=>run(restart),icon:const _StudioIcon(Icons.restart_alt))]),
      bottomNavigationBar:_SettingsActions([
        if(step==0)action('Continue',Icons.arrow_forward,()=>advance(1),primary:true)
        else if(step==1||step==3)action('Review calibration chart',Icons.grid_on,()=>transfer(step==1?0:1),primary:true)
        else if(step==2||step==4)action('Photograph chart',Icons.photo_camera_outlined,()=>capture(step==2?0:1,'camera'),primary:true)
        else if(step==6)action('Save calibration profile',Icons.bookmark_add_outlined,()=>finish(save:true),primary:true),
      ]),
      body:SafeArea(bottom:false,child:Column(children:[
        // Native work is separate from the stage counter. Keep the
        // instructions and the action in place while a request is pending.
        SizedBox(height:4,child:busy?const LinearProgressIndicator():null),
        Expanded(child:ListView(padding:const EdgeInsets.all(16),children:[
          _CalibrationStageHeader(hardware:widget.hardware,position:position+1,
            count:stages.length,label:labels[step]!,animate:animate),
          if(step==0)...[
            Text(tr('Use even diffuse light, avoid reflections and keep the same lighting for both sheets.')),
            _SettingsGroup('Manual calibration mode',[RadioListTile<bool>(value:false,groupValue:professional,title:Text(tr('Standard')),
              subtitle:Text(tr('One sheet · 51 measured colours')),onChanged:busy?null:(v)=>setState(()=>professional=false)),
            RadioListTile<bool>(value:true,groupValue:professional,title:Text(tr('Professional')),
              subtitle:Text(tr('Two sheets · 96 measured colours')),onChanged:busy?null:(v)=>setState(()=>professional=true)),]),
          ],
          if(step==1||step==3)...[
            Text(tr(step==3?'Sheet 1 accepted. Keep the same lighting for sheet 2. Your active calibration is unchanged.':
              'Send the calibration chart to the frame.')),
            const SizedBox(height:8),
            action('Chart is already displayed',Icons.check,()=>advance(step==1?2:4)),
          ],
          if(step==2||step==4)...captureActions(step==2?0:1),
          if(step==6)...[
            _StudioIcon(Icons.check_circle_outline,color:_accentInk,size:48),
            Text(tr(professional?'Professional calibration applied':'Standard calibration applied'),style:theme.titleMedium),
            const SizedBox(height:12),
            action('Finish without saving a profile',Icons.done,()=>finish()),
          ],
          if(step>0&&step<5)Padding(padding:const EdgeInsets.only(top:16),child:Text(tr('You can leave and resume this session later.'),
            style:theme.bodySmall)),
        ])),
      ]))));
  }
}

// The same stage and button controls are used in the read-only Help example.
class _CalibrationStageHeader extends StatelessWidget{
  final String hardware,label;
  final int position,count;
  final bool animate;
  const _CalibrationStageHeader({required this.hardware,required this.position,
    required this.count,required this.label,required this.animate});
  @override Widget build(BuildContext context){
    final progress=position/count;
    final theme=Theme.of(context).textTheme;
    Widget stageProgress(double value)=>LinearProgressIndicator(
      value:value,semanticsLabel:tr('Calibration progress'),
      semanticsValue:'$position / $count');
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(_frames[hardware]??hardware,style:theme.bodySmall),
      const SizedBox(height:8),
      if(animate)TweenAnimationBuilder<double>(
        tween:Tween(begin:progress,end:progress),
        duration:const Duration(milliseconds:_Motion.normal),
        curve:_Motion.settle,builder:(_,value,__)=>stageProgress(value),
      )else stageProgress(progress),
      const SizedBox(height:12),
      Text('$position / $count · ${tr(label)}',style:theme.titleLarge),
      const SizedBox(height:16),
    ]);
  }
}

Widget _calibrationAction(String name,IconData icon,VoidCallback? onPressed,{bool primary=false}){
  final label=Text(tr(name));
  return Padding(padding:const EdgeInsets.symmetric(vertical:4),child:primary?
    FilledButton.icon(onPressed:onPressed,icon:_StudioIcon(icon),label:label):
    OutlinedButton.icon(onPressed:onPressed,icon:_StudioIcon(icon),label:label));
}
