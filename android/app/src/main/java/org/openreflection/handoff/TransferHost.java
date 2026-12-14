package org.openreflection.handoff;
import android.app.Activity;
import android.view.*;
import android.bluetooth.*;
import android.bluetooth.le.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.graphics.*;
import android.nfc.*;
import android.nfc.tech.Ndef;
import android.os.*;
import android.widget.*;
import java.util.*;
import static android.Manifest.permission.*;

abstract class TransferHost extends io.flutter.embedding.android.FlutterActivity {
 private final Handler ui=new Handler(Looper.getMainLooper());
 private NfcAdapter nfc;
 private TapGate readerGate;
 private final Runnable releaseReader=()->{
  TapGate old=readerGate;
  if(old==null)return;
  old.close();readerGate=null;
  try{nfc.disableReaderMode(this);}catch(RuntimeException ignored){}
 };
 private BluetoothAdapter bt;
 private BluetoothLeScanner scanner;
 private ScanCallback scan;
 private BluetoothGatt link;


 private int run;
 private boolean active;
 private byte[] image,message;
 private int part=-1,fragment;
 private final Runnable stalled=()->finishTest("Upload timed out at part "+(part+1)+", fragment "+fragment+".");
 private boolean fastRequested,fastLink,quickWrite,measuring;
 private int fastCount,checkedCount;
 private long transferStarted;
 private boolean preferFast(){return getSharedPreferences("Main",MODE_PRIVATE).getBoolean("fast",true);}
 private void preferFast(boolean value){getSharedPreferences("Main",MODE_PRIVATE).edit().putBoolean("fast",value).apply();}

 private final StringBuilder log=new StringBuilder();
 private boolean accepted,waiting;
 private String label="";
 private int shown=-1;
 abstract void sent();
 final boolean sending(){return active||waiting;}
 final void transmit(byte[] encoded){if(!sending()){image=encoded;begin();}}
 final void cancelTransfer(){waiting=false;if(active)finishTest("Stopped.");}
 final Map<String,Object> transferState(){
   Map<String,Object> out=new HashMap<>();
   out.put("busy",sending());out.put("percent",shown);
   out.put("text",label);out.put("accepted",accepted);out.put("log",log.toString());
   return out;
 }
 private void status(String s){label=s;}
 private void showPercent(int value){shown=value;}
 private void sendPart(BluetoothGatt g){
  int count=Photo.count(image);
  message=Photo.message(image,part);fragment=0;response=null;ack=false;
  init=new Init();init.expectReply();reply=new Reply(true);
  String label=part==count?"Confirming upload":"Sending part "+(part+1)+" of "+count;
  if(part==0){showPercent(0);status("Keep your phone nearby");}
  if(part==count){status("Waiting for the frame");}
  note(label);
  writeNext(g);
 }
 private void writeNext(BluetoothGatt g){
  try{
   quickWrite=Speed.quick(fastLink,fragment,message.length,probe.limit());
   byte[] p=Photo.fragment(message,fragment++,probe.limit());
   if(!write(g,p)){
    if(!quickWrite){finishTest("Android declined fragment "+fragment);return;}
    // Only retry a request that Android refused to enqueue.
    quickWrite=false;fastLink=false;note("Fast write unavailable. Using acknowledged writes.");
    if(!write(g,p)){finishTest("Android declined fragment "+fragment);return;}
   }
   ui.removeCallbacks(stalled);ui.postDelayed(stalled,30000);
  }catch(RuntimeException e){finishTest("Could not write photo fragment.");}
 }
 private boolean write(BluetoothGatt g,byte[] p){
  int type=part>=0&&quickWrite?BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE:BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT;
  if(Build.VERSION.SDK_INT>=33)return g.writeCharacteristic(channel,p,type)==0;
  channel.setWriteType(type);return channel.setValue(p)&&g.writeCharacteristic(channel);
 }
 private void note(String s){log.append(s+"\n\n");}
 private void begin(){
  if(active)return;
  accepted=false;shown=-1;log.setLength(0);
  nfc=NfcAdapter.getDefaultAdapter(this);
  BluetoothManager manager=getSystemService(BluetoothManager.class);
  bt=manager==null?null:manager.getAdapter();
  if(nfc==null||!nfc.isEnabled()){status("Enable NFC and try again.");note("Enable NFC and try again.");return;}
  if(checkSelfPermission(BLUETOOTH_SCAN)!=PackageManager.PERMISSION_GRANTED||checkSelfPermission(BLUETOOTH_CONNECT)!=PackageManager.PERMISSION_GRANTED){
   waiting=true;status("Allow nearby devices");requestPermissions(new String[]{BLUETOOTH_SCAN,BLUETOOTH_CONNECT},3);return;
  }
  if(bt==null||!bt.isEnabled()){status("Enable Bluetooth and try again.");note("Enable Bluetooth and try again.");return;}
  fastRequested=preferFast();fastLink=measuring=quickWrite=false;fastCount=checkedCount=0;
  part=-1;message=null;status("Tap the NFC corner of your frame");auth=false;probe=new Probe();init=new Init();reply=new Reply();frameId=null;channel=null;active=true;int token=++run;
  note("1 / Hold the back of your phone against the NFC corner of the frame.");
  try{
   ui.removeCallbacks(releaseReader);
   if(readerGate!=null)readerGate.close();
   final TapGate gate=new TapGate();readerGate=gate;
   nfc.enableReaderMode(this,tag->{
    if(!gate.enter())return;
    byte[] result=null;int length=-1;
    try{
     Ndef tech=Ndef.get(tag);
     if(tech!=null){
      NdefMessage msg=tech.getCachedNdefMessage();
      if(msg==null){try{tech.connect();msg=tech.getNdefMessage();}finally{tech.close();}}
      if(msg!=null&&msg.getRecords().length>0){
       byte[] payload=msg.getRecords()[0].getPayload();length=payload.length;result=Identity.read(payload);
      }
     }
    }catch(Exception ignored){}
    if(!gate.complete(result!=null))return;
    final byte[] id=result;final int len=length;
    ui.post(()->{if(run!=token||scan!=null||link!=null)return;
     if(id==null){
      status("Lift the phone, then tap the frame again");
      note(len<0?"No readable NFC record. Waiting for another tap.":"Unrecognized NFC record. Waiting for another tap.");
      return;
     }
     // Keep foreground NFC ownership while BLE runs. The closed gate drops
     // all rediscoveries without opening the tag or starting another scan.
     confirmTap();
     try{listen(id,token);}catch(RuntimeException e){finishTest("Bluetooth unavailable. Check permissions.");}
    });
   },NfcAdapter.FLAG_READER_NFC_A|NfcAdapter.FLAG_READER_NFC_B|NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS,null);
   ui.postDelayed(()->{if(run==token&&scan==null&&link==null)finishTest("No valid NFC tap within 45 seconds.");},45000);
  }catch(RuntimeException e){finishTest("NFC reader unavailable.");}
 }
 public void onRequestPermissionsResult(int req,String[] names,int[] grants){
  super.onRequestPermissionsResult(req,names,grants);
  if(req==3&&waiting){waiting=false;if(grants.length==2&&grants[0]==0&&grants[1]==0)begin();else status("Nearby devices permission is required.");}
 }
 private void confirmTap(){
  try{
   Vibrator motor=getSystemService(VibratorManager.class).getDefaultVibrator();
   if(motor.hasVibrator()){
    motor.vibrate(VibrationEffect.createOneShot(65,VibrationEffect.DEFAULT_AMPLITUDE));
    return;
   }
  }catch(RuntimeException unavailable){}
  try{getWindow().getDecorView().performHapticFeedback(HapticFeedbackConstants.CONFIRM);}catch(RuntimeException ignored){}
 }
 private void listen(byte[] id,int token){
  status("Move your phone away from the NFC corner");
  note("NFC identifier read. You can move the phone away.\n2 / Waiting for matching Bluetooth data…");
  scanner=bt.getBluetoothLeScanner();
  scan=new ScanCallback(){
   public void onScanFailed(int error){ui.post(()->{if(run==token&&scan==this)finishTest("Scan error "+error);});}
   public void onScanResult(int type,ScanResult result){
    ScanRecord rec=result.getScanRecord();
    if(rec==null||!result.isConnectable())return;
    android.util.SparseArray<byte[]> data=rec.getManufacturerSpecificData();
    if(data==null||data.size()==0||!Identity.matches(id,data.valueAt(0)))return;
    ui.post(()->{if(run!=token||scan!=this)return;
     extended=data.valueAt(0).length>6;frameId=id.clone();note("Manufacturer data length "+data.valueAt(0).length+" bytes.");stopScan();status("Keep your phone nearby");note("Frame matched.\n3 / Connecting and reading service descriptions…");
     try{link=result.getDevice().connectGatt(TransferHost.this,false,callback,BluetoothDevice.TRANSPORT_LE);
      if(link==null){finishTest("Connection unavailable.");return;}
      ui.postDelayed(()->{if(run==token&&probe.phase==Probe.Phase.DISCOVERY)finishTest("GATT discovery timed out.");},15000);
     }catch(RuntimeException e){finishTest("Bluetooth connection unavailable.");}
    });
   }
  };
  scanner.startScan(Collections.emptyList(),new ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(),scan);
  ui.postDelayed(()->{if(run==token&&scan!=null)finishTest("No connectable advertisement matched within 15 seconds.");},15000);
 }
 private final BluetoothGattCallback callback=new BluetoothGattCallback(){
  public void onConnectionStateChange(BluetoothGatt g,int status,int state){
   ui.post(()->{if(g!=link)return;
    if(status!=0||state==BluetoothProfile.STATE_DISCONNECTED){finishTest("Disconnected during "+probe.phase+". GATT status "+status+". "+probe.summary());return;}
    if(state==BluetoothProfile.STATE_CONNECTED&&fastRequested){
     try{note("High priority requested: "+g.requestConnectionPriority(BluetoothGatt.CONNECTION_PRIORITY_HIGH));}
     catch(RuntimeException ignored){note("Using normal connection priority.");}
    }
    try{if(state==BluetoothProfile.STATE_CONNECTED&&!g.discoverServices())finishTest("Discovery could not start.");}
    catch(RuntimeException e){finishTest("Discovery unavailable.");}
   });
  }
  public void onServicesDiscovered(BluetoothGatt g,int status){
   ui.post(()->{
    if(g!=link||!probe.advance(Probe.Phase.DISCOVERY,Probe.Phase.MTU))return;
    if(status!=0){finishTest("Service discovery error "+status);return;}
    try{
     BluetoothGattService service=g.getService(SERVICE);
     channel=service==null?null:service.getCharacteristic(CHANNEL);
     if(channel==null){finishTest("E13 channel missing.");return;}
     int flags=channel.getProperties();
     note("E13 channel found. Properties 0x"+Integer.toHexString(flags));
     if((flags&BluetoothGattCharacteristic.PROPERTY_NOTIFY)==0){finishTest("Notifications unavailable.");return;}
     if(!g.requestMtu(517)){note("MTU request declined. Using default.");subscribe(g);}
     else timeout(g,Probe.Phase.MTU,"MTU request");
    }catch(RuntimeException e){finishTest("Channel setup failed.");}
   });
  }
  public void onMtuChanged(BluetoothGatt g,int mtu,int status){
   ui.post(()->{
    if(g!=link||probe.phase!=Probe.Phase.MTU)return;
    if(status==0&&mtu>=23&&mtu<=517)probe.mtu=mtu;
    else note("MTU status "+status+". Using default.");
    subscribe(g);
   });
  }
  public void onDescriptorWrite(BluetoothGatt g,BluetoothGattDescriptor d,int status){
   ui.post(()->{
    if(g!=link||!CCCD.equals(d.getUuid())||!CHANNEL.equals(d.getCharacteristic().getUuid())||probe.phase!=Probe.Phase.SUBSCRIBE)return;
    if(status!=0){finishTest("Notification descriptor rejected. GATT status "+status);return;}
    probe.advance(Probe.Phase.SUBSCRIBE,Probe.Phase.LISTEN);
    note("Notifications enabled.");
    startSession(g);
   });
  }
  public void onCharacteristicWrite(BluetoothGatt g,BluetoothGattCharacteristic c,int status){
   ui.post(()->{
    if(g!=link||!CHANNEL.equals(c.getUuid())||probe.phase!=Probe.Phase.LISTEN)return;
    if(status!=0){finishTest("Write failed. GATT status "+status);return;}
    if(part>=0&&part<Photo.count(image)){if(quickWrite)fastCount++;else checkedCount++;}
    if(part>=0&&!quickWrite&&part<Photo.count(image))showPercent(TransferProgress.percent(image.length,part,message.length,fragment,probe.limit()));
    if(part>=0&&fragment*(probe.limit()-1)<message.length){
     if(response!=null){finishTest("Early reply. "+response);return;}
     writeNext(g);return;
    }
    if(part<0)note("GATT write acknowledged.");ack=true;advanceSession(g);
   });
  }
  public void onCharacteristicChanged(BluetoothGatt g,BluetoothGattCharacteristic c,byte[] value){
   received(g,c,value);
  }
  public void onCharacteristicChanged(BluetoothGatt g,BluetoothGattCharacteristic c){
   received(g,c,c.getValue());
  }
 };
 private boolean ack,auth;
 private String response;
 private void advanceSession(BluetoothGatt g){
  if(response==null||!ack)return;
  if(part>=0){
   ui.removeCallbacks(stalled);
   if(!reply.success){finishTest("Transfer stopped. "+response.replace("Open authentication","Upload"));return;}
   if(part==Photo.count(image)){accepted=true;finishTest("Upload completion accepted. Check the frame for the new picture.");return;}
   part++;sendPart(g);return;
  }
  note(response);
  if(auth){
   if(!reply.success){finishTest("No upload. Open authentication was not confirmed.");return;}
   fastLink=fastRequested&&(channel.getProperties()&BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE)!=0;
   note((fastLink?"Fast":"Standard")+" transfer · "+image.length+" bytes");
   transferStarted=SystemClock.elapsedRealtime();measuring=true;
   part=0;sendPart(g);return;
  }
  if(!reply.eligible){finishTest("Open authentication skipped. "+probe.summary());return;}
  auth=true;reply=new Reply(true);init=new Init();startSession(g);
 }
 private Reply reply;
 private Init init;
 private byte[] frameId;
 private boolean extended;
 private void startSession(BluetoothGatt g){
  if((channel.getProperties()&BluetoothGattCharacteristic.PROPERTY_WRITE)==0){
   finishTest("Acknowledged writes unavailable.");return;
  }
  try{
   ack=false;response=null;
   byte[] request=auth?init.openRequest():init.begin(frameId,extended?java.time.LocalDateTime.now():null);
   note((auth?"Open authentication":extended?"Extended":"Basic")+" request · "+request.length+" bytes");
   boolean queued=write(g,request);
   if(!queued){finishTest("Android declined the write.");return;}
   note(auth?"6 / Open authentication queued once.":"5 / Session start queued once.");
   final Reply pending=reply;
   ui.postDelayed(()->{if(g==link&&reply==pending)finishTest((ack?"Reply timeout. ":"Write acknowledgement timeout. ")+probe.summary());},10000);
  }catch(RuntimeException e){finishTest("Session write unavailable.");}
 }
 private static final UUID SERVICE=UUID.fromString("ee8e0001-8a02-4918-919d-e974aebff0a9"),
 CHANNEL=UUID.fromString("ee8e0003-8a02-4918-919d-e974aebff0a9"),
 CCCD=UUID.fromString("00002902-0000-1000-8000-00805f9b34fb");
 private Probe probe=new Probe();
 private BluetoothGattCharacteristic channel;
 private void timeout(BluetoothGatt g,Probe.Phase phase,String what){
  ui.postDelayed(()->{if(link==g&&probe.phase==phase)finishTest(what+" timed out.");},10000);
 }
 private void received(BluetoothGatt g,BluetoothGattCharacteristic c,byte[] value){
  if(!CHANNEL.equals(c.getUuid())||value==null||value.length==0)return;
  final int length=value.length;
  final byte[] packet=value.clone();
  ui.post(()->{
   if(g!=link||probe.phase!=Probe.Phase.LISTEN)return;
   if(response!=null){finishTest("Additional reply before write confirmation.");return;}
   probe.received(length);
   String result=init.accept(packet[0],length);
   if(result==null||result.startsWith("Final")){
    String decoded=reply.add(packet);
    if(decoded!=null)result=(result==null?"":result+"\n")+decoded+"\n";
   }
   Arrays.fill(packet,(byte)0);
   if(result!=null){
    if(!result.startsWith("Final")){finishTest(result+" "+probe.summary());return;}
    if(part>=0)result=result.replace("Open authentication","Upload");response=result;advanceSession(g);
   }
  });
 }
 private void subscribe(BluetoothGatt g){
  if(!probe.advance(Probe.Phase.MTU,Probe.Phase.SUBSCRIBE))return;
  note("4 / MTU "+probe.mtu+" · ATT value ceiling "+probe.limit()+" bytes.");
  try{
   BluetoothGattDescriptor d=channel.getDescriptor(CCCD);
   if(d==null){finishTest("No notification descriptor.");return;}
   if(!g.setCharacteristicNotification(channel,true)){finishTest("Local notification setup failed.");return;}
   byte[] enable=BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE;
   boolean started;
   if(Build.VERSION.SDK_INT>=33)started=g.writeDescriptor(d,enable)==0;
   else started=d.setValue(enable)&&g.writeDescriptor(d);
   if(!started){finishTest("Could not start notification subscription.");return;}
   timeout(g,Probe.Phase.SUBSCRIBE,"Notification subscription");
  }catch(RuntimeException e){finishTest("Subscription unavailable.");}
 }
 private void stopScan(){ScanCallback old=scan;scan=null;if(old!=null)try{scanner.stopScan(old);}catch(RuntimeException ignored){}}
 private void finishTest(String message){
  if(measuring){
   long elapsed=SystemClock.elapsedRealtime()-transferStarted;
   if(accepted)note(Speed.stats(image.length,elapsed,fastCount,checkedCount));
   else{
    note("Stopped after "+elapsed+" ms. Fast writes: "+fastCount+". Checked: "+checkedCount+".");
    if((quickWrite||fastCount>0)&&!message.equals("Stopped.")&&!message.startsWith("Paused.")){
     preferFast(false);note("Fast mode turned off for the next attempt.");
    }
   }
   measuring=false;
  }
  if(reply!=null)reply.clear();if(frameId!=null)Arrays.fill(frameId,(byte)0);frameId=null;probe.phase=Probe.Phase.DONE;run++;active=false;ui.removeCallbacksAndMessages(null);stopScan();
  if(readerGate!=null){
   readerGate.close();
   if(accepted)ui.postDelayed(releaseReader,4000);
   else releaseReader.run();
  }
  BluetoothGatt g=link;link=null;
  if(g!=null){try{g.disconnect();}catch(RuntimeException ignored){}try{g.close();}catch(RuntimeException ignored){}}
  note(message);
  if(accepted){

    showPercent(100);status("Your frame is refreshing.");sent();
  }else status(TransferProgress.outcome(message));
  this.message=null;
 }
 @Override protected void onPause(){
   if(active)finishTest("Paused. Start again when ready.");
   ui.removeCallbacks(releaseReader);releaseReader.run();
   super.onPause();
 }
}
