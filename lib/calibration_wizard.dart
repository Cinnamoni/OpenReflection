part of 'main.dart';

// Stored only on the phone, separately for each hardware type. No active
// calibration is changed by draft persistence or the first professional sheet.
class _CalibrationWizard extends StatefulWidget{
  final String hardware,saved;
  final List<String> banks;
  const _CalibrationWizard({required this.hardware,required this.saved,required this.banks});
  @override State<_CalibrationWizard> createState()=>_CalibrationWizardState();
}
class _CalibrationWizardState extends State<_CalibrationWizard>{
  bool professional=false,busy=false;
  int step=0; // prepare, transfer 1, capture 1, transfer 2, capture 2, validate, save
  Int32List? first;
  bool validationSent=false,validated=false;
  @override void initState(){
    super.initState();
    try{
      if(widget.saved.isEmpty)return;
      final data=jsonDecode(widget.saved) as Map;
      professional=data['professional']==true;
      first=data['first'] is List?Int32List.fromList((data['first'] as List).cast<int>()):null;
      step=(data['step'] as int).clamp(0,6);
      if((step==3||step==4)&&(!professional||first?.length!=51)){step=0;first=null;}
      validationSent=data['validationSent']==true;
      validated=data['validated']==true;
    }catch(_){step=0;first=null;professional=false;}
  }
  Future<void> persist()async{
    final stored=await bridge.invokeMethod<bool>('calibrationDraft',jsonEncode({
      'step':step,'professional':professional,if(first!=null)'first':first!.toList(),
      'validationSent':validationSent,'validated':validated,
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
    final sent=await openPage<bool>(context,Review(bytes,page==2?'Independent validation sheet':
      professional?'Calibration chart · Sheet ${page+1}':'Calibration chart'));
    if(sent!=true||!mounted)return;
    if(page==2){setState(()=>validationSent=true);await persist();}
    else{await advance(page==0?2:4);}
  }
  Future<void> capture(int page,String mode)async{
    final scan=await bridge.invokeMethod<Map>(mode,page==2?2:professional?page:-2);
    if(scan==null)return;
    try{
      if(!mounted)return;
      final accepted=await openPage<bool>(context,ChartReview(scan,requiredPage:page==2||professional?page:null));
      if(accepted!=true||!mounted)return;
      if(page==2){
        final confirmed=await openPage<bool>(context,_ValidationReport(widget.banks,confirm:true));
        if(confirmed==true&&mounted){setState(()=>validated=true);await persist();}
      }else if(professional&&page==0){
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
        await advance(5);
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
    setState((){step=0;first=null;validated=false;validationSent=false;});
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
    final label=Text(tr(name));
    return Padding(padding:const EdgeInsets.symmetric(vertical:4),child:primary?
      FilledButton.icon(onPressed:busy?null:()=>run(callback),icon:Icon(icon),label:label):
      OutlinedButton.icon(onPressed:busy?null:()=>run(callback),icon:Icon(icon),label:label));
  }
  List<Widget> captureActions(int page)=>[
    Text(tr('Wait until the frame has fully refreshed. Keep all four rings visible and avoid glare.')),
    const SizedBox(height:12),
    action('Photograph chart',Icons.photo_camera_outlined,()=>capture(page,'camera'),primary:true),
    action('Choose chart photo',Icons.photo_library_outlined,()=>capture(page,'sample')),
    if(page!=2)action('Transfer chart again',Icons.nfc,()=>transfer(page)),
  ];
  @override Widget build(BuildContext context){
    final stages=professional?[0,1,2,3,4,5,6]:[0,1,2,5,6];
    final labels={0:'Preparation',1:'Transfer sheet 1',2:'Capture sheet 1',
      3:'Transfer sheet 2',4:'Capture sheet 2',5:'Independent validation',6:'Save calibration'};
    final position=stages.indexOf(step).clamp(0,stages.length-1);
    final theme=Theme.of(context).textTheme;
    return PopScope(canPop:!busy,child:Scaffold(
      appBar:AppBar(title:Text(tr('Camera calibration')),actions:[
        IconButton(tooltip:tr('Restart calibration'),onPressed:busy?null:()=>run(restart),icon:const Icon(Icons.restart_alt))]),
      body:SafeArea(child:Column(children:[
        if(busy)const LinearProgressIndicator(),
        Expanded(child:ListView(padding:const EdgeInsets.all(16),children:[
          Text(_frames[widget.hardware]??widget.hardware,style:theme.bodySmall),
          const SizedBox(height:8),
          LinearProgressIndicator(value:(position+1)/stages.length,semanticsLabel:tr('Calibration progress')),
          const SizedBox(height:12),
          Text('${position+1} / ${stages.length} · ${tr(labels[step]!)}',style:theme.titleLarge),
          const SizedBox(height:16),
          if(step==0)...[
            Text(tr('Use even diffuse light, avoid reflections and keep the same lighting for both sheets.')),
            RadioListTile<bool>(value:false,groupValue:professional,title:Text(tr('Standard')),
              subtitle:Text(tr('One sheet · 51 measured colours')),onChanged:busy?null:(v)=>setState(()=>professional=false)),
            RadioListTile<bool>(value:true,groupValue:professional,title:Text(tr('Professional')),
              subtitle:Text(tr('Two sheets · 96 measured colours')),onChanged:busy?null:(v)=>setState(()=>professional=true)),
            action('Continue',Icons.arrow_forward,()=>advance(1),primary:true),
          ],
          if(step==1||step==3)...[
            Text(tr(step==3?'Sheet 1 accepted. Keep the same lighting for sheet 2. Your active calibration is unchanged.':
              'Send the calibration chart to the frame.')),
            const SizedBox(height:8),
            action('Review calibration chart',Icons.grid_on,()=>transfer(step==1?0:1),primary:true),
            action('Chart is already displayed',Icons.check,()=>advance(step==1?2:4)),
          ],
          if(step==2||step==4)...captureActions(step==2?0:1),
          if(step==5)...[
            Text(tr('Calibration applied. Optionally measure unseen mixtures to check its accuracy.')),
            if(!validationSent)action('Review validation sheet',Icons.grid_on,()=>transfer(2),primary:true),
            if(!validationSent)action('Chart is already displayed',Icons.check,()async{
              setState(()=>validationSent=true);await persist();}),
            if(validationSent)...captureActions(2),
            if(validated)Text(tr('Validation measurements reviewed.')),
            action(validated?'Continue':'Skip validation',Icons.arrow_forward,()=>advance(6)),
          ],
          if(step==6)...[
            Icon(Icons.check_circle_outline,color:_accentInk,size:48),
            Text(tr(professional?'Professional calibration applied':'Standard calibration applied'),style:theme.titleMedium),
            Text(tr(validated?'Independent validation reviewed.':'Independent validation not completed.')),
            const SizedBox(height:12),
            action('Save calibration profile',Icons.bookmark_add_outlined,()=>finish(save:true),primary:true),
            action('Finish without saving a profile',Icons.done,()=>finish()),
          ],
          if(step>0&&step<5)Padding(padding:const EdgeInsets.only(top:16),child:Text(tr('You can leave and resume this session later.'),
            style:theme.bodySmall)),
        ])),
      ]))));
  }
}
