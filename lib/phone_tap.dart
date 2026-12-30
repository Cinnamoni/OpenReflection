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
  bool fast=true,paired=false,running=false,busy=false,polling=false;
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
    // A busy desktop worker can take longer than the polling interval.
    // Avoid queuing obsolete status reads ahead of an explicit Stop.
    if(!mounted||!running||polling)return;
    polling=true;
    try {
      final text=await bridge.invokeMethod<String>('tapStatus');
      if(mounted&&running&&text!=null&&message!=text)setState(()=>message=text);
    } catch(_){
      const error='Connection lost. Close and retry.';
      if(mounted&&running&&message!=error)setState(()=>message=error);
    }finally{polling=false;}
  }
  Future<void> scan() async {
    String? raw;
    try {
      raw=await bridge.invokeMethod<String>('tapScan');
    } catch (_) {
      message='Camera unavailable. Enter the address and code manually.';
      return;
    }
    if(!mounted || raw==null)return;
    final pair=parseTapPairing(raw);
    if(pair==null){
      message='Invalid QR code. Scan the code shown by OpenReflection on Windows.';
      return;
    }
    address.text=pair.$1;
    code.text=pair.$2;
    message='Code scanned. Choose Wait for tap on the PC, then Start NFC here.';
  }
  Future<void> start() async {
    await bridge.invokeMethod<bool>(_desktop&&fast?'tapStartFast':'tapStart',_desktop?selected:{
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
      parseTapPairing(tapPairingQr(address.text.trim(),code.text.trim()))!=null;
    return AlertDialog(
      title:Text(_desktop?'Send to Skipper':'Windows NFC remote'),
      scrollable:true,
      content:SizedBox(width:380,child:Column(mainAxisSize:MainAxisSize.min,
        crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Experimental · Use a trusted private Wi-Fi network.'),
        const SizedBox(height:12),
        if(!running&&_desktop)...[
          const Text('Windows sends the current photo over Bluetooth after one phone tap.'),
          SwitchListTile(contentPadding:EdgeInsets.zero,
            title:const Text('Fast Bluetooth transfer'),
            subtitle:const Text('Turn off if the transfer stalls or fails.'),
            value:fast,onChanged:busy?null:(value)=>setState(()=>fast=value)),
          if(addresses.isEmpty)const Text('Connect to a private IPv4 network and reopen.')
          else DropdownButton<String>(value:selected,isExpanded:true,
            items:[for(final ip in addresses)DropdownMenuItem(value:ip,child:Text('PC address · $ip'))],
            onChanged:busy?null:(ip)=>setState(()=>selected=ip!)),
          if(!paired&&selected.isNotEmpty)FilledButton(onPressed:busy?null:()=>perform(()async{
            secret=await bridge.invokeMethod<String>('tapPair')??'';
            paired=secret.isNotEmpty;
          }),child:const Text('Create pairing QR code')),
          if(secret.isNotEmpty)...[
            const Text('On Android, open Windows NFC remote and scan this private QR code before choosing Wait for tap.'),
            Center(child:QrImageView(data:tapPairingQr(selected,secret),size:224,
              padding:const EdgeInsets.all(24),backgroundColor:Colors.white,
              semanticsLabel:'Private Wi-Fi pairing code')),
            ExpansionTile(title:const Text('Manual pairing code'),children:[
              SelectableText(secret,style:const TextStyle(fontFamily:'monospace')),
            ]),
          ],
          if(paired)const Text('Choose Wait for tap here, then Start NFC on your phone.'),
        ] else if(!running&&!paired)...[
          const Text('Connect both devices to the same Wi-Fi. On Windows, choose Send to Skipper via phone NFC and create a pairing QR code.'),
          FilledButton.icon(onPressed:busy?null:()=>perform(scan),
            icon:const Icon(Icons.qr_code_scanner),label:const Text('Scan pairing QR code')),
          const Text('Or enter the details manually'),
          TextField(controller:address,onChanged:(_)=>setState(()=>message=''),
            decoration:const InputDecoration(labelText:'PC address')),
          TextField(controller:code,autocorrect:false,enableSuggestions:false,obscureText:true,
            onChanged:(_)=>setState(()=>message=''),decoration:const InputDecoration(labelText:'Pairing code')),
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
