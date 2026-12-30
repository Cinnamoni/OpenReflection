// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

Future<void> _showPhoneTap(BuildContext context) async {
  try {
    await showDialog<void>(context:context,barrierDismissible:false,
      builder:(_)=>const _PhoneTapDialog());
  } finally {
    try { await bridge.invokeMethod<bool>('tapStop'); } catch (_) {}
  }
}

class _PhoneTapDialog extends StatefulWidget {
  const _PhoneTapDialog();
  @override
  State<_PhoneTapDialog> createState()=>_PhoneTapDialogState();
}

class _PhoneTapDialogState extends State<_PhoneTapDialog> {
  final address=TextEditingController(),code=TextEditingController();
  List<String> addresses=[];
  String selected='',secret='',message='';
  bool paired=false,running=false,busy=false;
  Timer? poll;
  @override
  void initState(){
    super.initState();
    perform(() async {
      paired=await bridge.invokeMethod<bool>('tapPaired')==true;
      if(_desktop){
        final ips=await bridge.invokeMethod<String>('tapAddresses')??'';
        addresses=ips.isEmpty?[]:ips.split(', ');
        if(addresses.isNotEmpty)selected=addresses.first;
      }
    });
  }
  @override
  void dispose(){
    poll?.cancel();
    address.dispose();
    code.dispose();
    super.dispose();
  }
  Future<void> perform(Future<void> Function() task) async {
    if(busy)return;
    setState(()=>busy=true);
    try { await task(); }
    catch(_){message=_desktop?'Check the private network and try again.':'Check NFC, PC address and pairing code.';}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> refresh() async {
    try {
      final text=await bridge.invokeMethod<String>('tapStatus');
      if(mounted&&running&&text!=null&&message!=text)setState(()=>message=text);
    } catch(_){
      if(mounted)setState(()=>message='Connection lost. Close and retry.');
    }
  }
  Future<void> start() async {
    await bridge.invokeMethod<bool>('tapStart',_desktop?selected:{
      'ip':address.text.trim(),'code':code.text.trim()});
    if(!mounted)return;
    paired=true;
    running=true;
    secret='';
    code.clear();
    await refresh();
    if(mounted)poll=Timer.periodic(const Duration(milliseconds:600),(_)=>refresh());
  }
  @override
  Widget build(BuildContext context){
    final canStart=_desktop?paired&&selected.isNotEmpty:paired||
      (code.text.trim().length==22&&address.text.trim().isNotEmpty);
    return AlertDialog(
      title:Text(_desktop?'Send to Skipper':'Windows NFC remote'),
      scrollable:true,
      content:SizedBox(width:380,child:Column(mainAxisSize:MainAxisSize.min,
        crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Experimental · Use a trusted private Wi-Fi network.'),
        const SizedBox(height:12),
        if(!running&&_desktop)...[
          const Text('Windows sends the current photo over Bluetooth after one phone tap.'),
          if(addresses.isEmpty)const Text('Connect to a private IPv4 network and reopen.')
          else DropdownButton<String>(value:selected,isExpanded:true,
            items:[for(final ip in addresses)DropdownMenuItem(value:ip,child:Text('PC address · $ip'))],
            onChanged:busy?null:(ip)=>setState(()=>selected=ip!)),
          if(!paired)FilledButton(onPressed:busy?null:()=>perform(()async{
            secret=await bridge.invokeMethod<String>('tapPair')??'';
            paired=secret.isNotEmpty;
          }),child:const Text('Create pairing code')),
          if(secret.isNotEmpty)...[
            const Text('Enter this private code and PC address in Android Settings → Transfer → Windows NFC remote.'),
            SelectableText(secret,style:const TextStyle(fontFamily:'monospace')),
          ],
          if(paired)const Text('Choose Wait for tap here, then Start NFC on your phone.'),
        ] else if(!running&&!paired)...[
          const Text('On Windows, choose Send to Skipper via phone NFC and create a pairing code.'),
          TextField(controller:address,onChanged:(_)=>setState((){}),
            decoration:const InputDecoration(labelText:'PC address')),
          TextField(controller:code,autocorrect:false,enableSuggestions:false,obscureText:true,
            onChanged:(_)=>setState((){}),decoration:const InputDecoration(labelText:'Pairing code')),
        ] else if(!running)const Text('Choose Wait for tap on the paired PC first.'),
        if(message.isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),
          child:Text(message,semanticsLabel:message)),
      ])),
      actions:[
        if(paired&&!running)TextButton(onPressed:busy?null:()=>perform(()async{
          await bridge.invokeMethod<bool>('tapForget');
          paired=false;
          secret='';
          message='';
        }),child:const Text('Forget pairing')),
        TextButton(onPressed:()=>Navigator.pop(context),child:Text(running?'Stop and close':'Close')),
        if(!running)FilledButton(onPressed:busy||!canStart?null:()=>perform(start),
          child:Text(_desktop?'Wait for tap':'Start NFC')),
      ]);
  }
}
