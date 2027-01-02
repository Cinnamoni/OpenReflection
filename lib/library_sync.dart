// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// Explicit, foreground sync using the existing phone pairing. No NFC read or
/// frame send is triggered. A dismissed dialog closes the LAN session.
Future<String?> showLibrarySync(BuildContext context,{required bool conserveMotion}) async {
  final route=_motionDialogRoute<String>(context,(_)=>_LibrarySyncDialog(conserveMotion),
    conserveMotion:conserveMotion,barrierDismissible:false);
  try{return await Navigator.of(context,rootNavigator:true).push<String>(route);}
  finally{
    try{await bridge.invokeMethod<bool>('librarySyncDismiss');}catch(_){}
    await route.completed;
  }
}

class _LibrarySyncDialog extends StatefulWidget {
  final bool conserveMotion;
  const _LibrarySyncDialog(this.conserveMotion);
  @override State<_LibrarySyncDialog> createState()=>_LibrarySyncDialogState();
}

class _LibrarySyncDialogState extends State<_LibrarySyncDialog> with WidgetsBindingObserver {
  bool loading=true,paired=false,pending=false,unavailable=false;
  List<String> addresses=[];
  String selected='',phase='idle';
  Map status={};
  List<Map> history=[];
  Timer? timer;
  bool get running=>const ['waiting','connecting','syncing'].contains(phase);

  @override void initState(){
    super.initState();WidgetsBinding.instance.addObserver(this);
    load();
  }
  int idleTicks=0;
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    if(state==AppLifecycleState.resumed&&!loading&&!unavailable)unawaited(poll(force:true));
  }
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);timer?.cancel();super.dispose();}
  Future<void> load()async{
    try{
      paired=await bridge.invokeMethod<bool>('tapPaired')==true;
      if(_desktop){
        final text=await bridge.invokeMethod<String>('tapAddresses')??'';
        addresses=text.split(', ').where((s)=>s.isNotEmpty).toSet().toList();
        if(!addresses.contains(selected))selected=addresses.isEmpty?'':addresses.first;
      }
      await readStatus();
      await readHistory();
      if(mounted)timer=Timer.periodic(const Duration(milliseconds:750),(_)=>poll());
    }catch(_){unavailable=true;}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> readStatus()async{
    final next=await bridge.invokeMethod<Map>('librarySyncStatus')??{};
    if(!mounted)return;
    status=next;phase=next['phase'] as String? ?? 'idle';
  }
  Future<void> readHistory()async{
    final raw=await bridge.invokeMethod<String>('librarySyncHistory')??'[]';
    final rows=jsonDecode(raw) as List;
    if(mounted)history=rows.whereType<Map>().toList();
  }
  Future<void> poll({bool force=false})async{
    // The exit transition may leave this state mounted after the native
    // session has been dismissed. Never poll a closing or covered route.
    if(!mounted||(_desktop&&ModalRoute.of(context)?.isCurrent!=true)||pending||
        WidgetsBinding.instance.lifecycleState==AppLifecycleState.paused)return;
    if(!force&&!running&&++idleTicks<6)return;
    idleTicks=0;
    final previous=status,oldPhase=phase;
    pending=true;
    try{
      await readStatus();
      if(mounted&&(!_desktop||ModalRoute.of(context)?.isCurrent==true)&&!running&&
          (force||phase!=oldPhase||!mapEquals(status,previous)))await readHistory();
    }catch(_){phase='error';}
    finally{pending=false;if(mounted&&(force||phase!=oldPhase||!mapEquals(status,previous)))setState((){});}
  }
  Future<void> start()async{
    if(pending||running||!paired)return;
    setState(()=>pending=true);
    try{
      if(await bridge.invokeMethod<bool>('librarySyncStart',_desktop?selected:null)!=true)
        throw StateError('Sync unavailable');
      await readStatus();
    }catch(_){phase='error';}
    finally{if(mounted)setState(()=>pending=false);}
  }
  Future<void> cancel()async{
    if(pending)return;
    setState(()=>pending=true);
    try{await bridge.invokeMethod<bool>('librarySyncStop');await readStatus();await readHistory();}
    catch(_){phase='error';}
    finally{if(mounted)setState(()=>pending=false);}
  }
  String get statusLabel=>switch(phase){
    'waiting'=>'Waiting for Android',
    'connecting'=>'Connecting',
    'syncing'=>'Synchronizing Library…',
    'success'=>'Sync complete',
    'cancelled'=>'Cancelled',
    'error'=>switch(status['reason']){
      'connection'=>'Cannot reach the paired device. Check Wi-Fi and open OpenReflection on both devices.',
      'interrupted'=>'Android interrupted the sync.',
      'timeout'=>'Sync timed out. Check the connection and try again.',
      'address'=>'Pair with Windows again to update the PC address.',
      'storage'=>'Could not update the Library. Check available storage.',
      _=>'Sync failed. Check pairing, private Wi-Fi and free space.',
    },
    _=>paired?'Paired device':'Not paired',
  };
  String outcome(Object? value)=>switch(value){
    'started'=>'Sync started','success'=>'Sync complete','failed'=>'Sync failed',
    'imported'=>'Imported','updated'=>'Updated','recovered'=>'Recovered','conflict'=>'Conflict copy','sent'=>'Sent to paired device',
    'skipped'=>'Skipped','suppressed'=>'Kept deleted locally','reimport allowed'=>'Reimport allowed',_=>'History',
  };

  Future<void> allowReimport(String key)async{
    final accepted=await _motionActionDialog<bool>(context,(ctx){
      final actions=<Widget>[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Allow reimport'))),
      ];
      final content=Text(tr('The next sync may restore this record from the paired device.'));
      return _desktop?DesktopFormDialog(title:tr('Allow reimport?'),content:content,actions:actions):
        AlertDialog(title:Text(tr('Allow reimport?')),content:content,actions:actions);
    },conserveMotion:widget.conserveMotion);
    if(accepted!=true||!mounted||ModalRoute.isCurrentOf(context)!=true)return;
    setState(()=>pending=true);
    try{
      if(await bridge.invokeMethod<bool>('librarySyncAllowReimport',key)!=true)throw StateError('Reimport unavailable');
      await readHistory();
    }catch(_){phase='error';}
    finally{if(mounted)setState(()=>pending=false);}
  }

  Widget? historyAction(Map r)=>r['outcome']=='conflict'&&r['local'] is String&&!running?
    IconButton(tooltip:tr('Review copy'),icon:const _StudioIcon(Icons.open_in_new),
      onPressed:()=>Navigator.pop(context,r['local'] as String)):
    r['outcome']=='suppressed'&&r['lineage'] is String&&!running?
      TextButton(onPressed:pending?null:()=>allowReimport(r['lineage'] as String),child:Text(tr('Allow reimport'))):null;

  String historyDetail(Map r)=>[
    if(r['date'] is int)_dateLabel(r['date'] as int),
    if(r['outcome']=='conflict')'${r['lineage']} → ${r['local']}',
    if(r['outcome']=='suppressed'||r['outcome']=='reimport allowed')'${r['lineage']}'
  ].join('\n');

  Widget desktopHistoryRow(Map r){
    final theme=Theme.of(context),action=historyAction(r);
    // DesktopFormDialog can use intrinsic measurement. Its bounded
    // content width is known without a LayoutBuilder inside the dialog.
    final width=math.min(560.0,MediaQuery.sizeOf(context).width-56);
    final stacked=width<380||MediaQuery.textScalerOf(context).scale(16)>20.8;
    final conflict=r['outcome']=='conflict';
    final hasSource=conflict||r['outcome']=='suppressed'||r['outcome']=='reimport allowed';
    Widget identifier(String label,String value,String role)=>Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(tr(label),style:theme.textTheme.bodySmall?.copyWith(
          color:theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height:_WinSpace.micro),
        SelectableText(value,key:ValueKey('windows-library-sync-${r['outcome']}-$role'),
          textDirection:TextDirection.ltr,style:theme.textTheme.bodyMedium?.copyWith(
            fontFeatures:const [ui.FontFeature.tabularFigures()])),
      ]);
    final source=identifier('Source','${r['lineage']}','source');
    final copy=identifier('Conflict copy','${r['local']}','copy');
    final text=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(tr(outcome(r['outcome'])),style:theme.textTheme.titleSmall),
      if(r['date'] is int)...[
        const SizedBox(height:_WinSpace.micro),
        SelectableText(_dateLabel(r['date'] as int),style:theme.textTheme.bodySmall),
      ],
      if(hasSource)...[
        const SizedBox(height:_WinSpace.related),
        if(conflict&&!stacked&&width>=500)
          Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Expanded(child:source),const SizedBox(width:_WinSpace.related),Expanded(child:copy),
          ])
        else ...[
          source,if(conflict)...[const SizedBox(height:_WinSpace.related),copy],
        ],
      ],
    ]);
    return Padding(padding:const EdgeInsets.symmetric(vertical:_WinSpace.related),
      child:stacked?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        text,if(action!=null)...[
          const SizedBox(height:_WinSpace.related),
          Align(alignment:AlignmentDirectional.centerEnd,child:action),
        ],
      ]):Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Expanded(child:text),if(action!=null)...[const SizedBox(width:_WinSpace.related),action],
      ]));
  }

  Widget desktopStatus(String? last){
    final theme=Theme.of(context);
    final icon=switch(phase){
      'success'=>Icons.check_circle_outline,
      'cancelled'=>Icons.cancel_outlined,
      'error'=>Icons.error_outline,
      'waiting'||'connecting'||'syncing'=>Icons.sync,
      _=>paired?Icons.link:Icons.link_off,
    };
    return Container(key:const ValueKey('windows-library-sync-status'),
      padding:_WinSpace.panelInsets,
      decoration:BoxDecoration(borderRadius:_desktopPanelRadius,
        border:Border.all(color:theme.colorScheme.outlineVariant)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          _StudioIcon(icon),const SizedBox(width:_WinSpace.related),
          Expanded(child:Text(tr(statusLabel),style:theme.textTheme.titleMedium)),
        ]),
        if(running)...[const SizedBox(height:_WinSpace.related),const LinearProgressIndicator()],
        if(phase!='idle')...[
          const SizedBox(height:_WinSpace.related),Text(syncCounts(),style:theme.textTheme.bodyMedium),
        ],
        if(last!=null)...[const SizedBox(height:_WinSpace.related),Text(last,style:theme.textTheme.bodySmall)],
      ]));
  }
  String syncCounts()=>trFormat('{imported} imported · {sent} sent · {skipped} skipped · {conflicts} conflicts',{
    'imported':status['imported']??0,'sent':status['sent']??0,
    'skipped':status['skipped']??0,'conflicts':status['conflicts']??0
  });

  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    final successes=history.where((r)=>r['outcome']=='success'&&r['date'] is int);
    final success=successes.isEmpty?null:successes.first;
    final stamp=math.max((status['lastSuccess'] as int?)??0,(success?['date'] as int?)??0);
    final last=stamp==0?null:'${tr('Last successful sync')}: ${_dateLabel(stamp)}';
    final conflictCount=history.where((r)=>r['outcome']=='conflict').length;
    final content=Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
      if(loading)const LinearProgressIndicator()
      else if(unavailable)Text(tr('Library sync is unavailable on this version.'))
      else ...[
        if(_desktop)desktopStatus(last)
        else Text(tr(statusLabel),style:theme.textTheme.titleMedium),
        const SizedBox(height:8),
        if(!paired)Text(tr('Pair Android and Windows using the NFC remote first.'))
        else Text(tr(_desktop?'Start Sync on this PC, then start Sync on Android.':'Start Sync on Windows first. Both devices must be on the same private Wi-Fi.'),
          style:_desktop?theme.textTheme.bodyMedium:null),
        if(_desktop&&paired&&addresses.isNotEmpty)...[
          const SizedBox(height:_WinSpace.group),
          DropdownButtonFormField<String>(key:const ValueKey('windows-library-sync-address'),
            decoration:InputDecoration(labelText:tr('PC address')),
            isExpanded:true,value:selected,onChanged:running||pending?null:(v){if(v!=null)setState(()=>selected=v);},
            items:[for(final address in addresses)DropdownMenuItem(value:address,
              child:Text(address,textDirection:TextDirection.ltr))]),
        ],
        SizedBox(height:_desktop?_WinSpace.group:8),
        Text(tr('Deletions stay local. Different versions are kept as separate copies.'),
          style:_desktop?theme.textTheme.bodySmall:null),
        if(!_desktop)...[
          if(running)...[const SizedBox(height:12),const LinearProgressIndicator()],
          if(phase!='idle')...[const SizedBox(height:12),Text(syncCounts())],
          if(status['retryAt'] is int&&!running)
            Text('${tr('Estimated retry')} · ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(status['retryAt'] as int)).format(context)}'),
          if(last!=null)Padding(padding:const EdgeInsets.only(top:8),child:Text(last)),
        ],
        if(history.isNotEmpty)...[
          if(_desktop)...[
            const SizedBox(height:_WinSpace.group),const Divider(height:1),
            const SizedBox(height:_WinSpace.related),
          ]else const Divider(height:24),
          Text('${tr('History')} · ${trFormat('{count} conflicts',{'count':conflictCount})}',
            style:theme.textTheme.titleSmall),
          for(final r in history.take(100))
            if(_desktop)desktopHistoryRow(r)
            else ListTile(dense:true,contentPadding:EdgeInsets.zero,
              title:Text(tr(outcome(r['outcome']))),
              subtitle:Text(historyDetail(r)),trailing:historyAction(r)),
        ],
      ],
    ]);
    final actions=<Widget>[
      TextButton(onPressed:pending?null:()=>Navigator.pop(context),child:Text(tr('Close'))),
      if(running)TextButton(onPressed:pending?null:cancel,child:Text(tr('Cancel')))
      else FilledButton(onPressed:loading||pending||unavailable||!paired||_desktop&&addresses.isEmpty?null:start,
        child:Text(tr('Sync now'))),
    ];
    return _desktop?DesktopFormDialog(title:tr('Library sync'),width:560,content:content,actions:actions):
      AlertDialog(title:Text(tr('Library sync')),scrollable:true,
        content:SizedBox(width:460,child:content),actions:actions);
  }
}
