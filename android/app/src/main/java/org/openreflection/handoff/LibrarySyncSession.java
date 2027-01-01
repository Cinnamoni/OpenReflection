// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.net.*;
import java.util.*;
import java.util.concurrent.*;
import org.json.*;
import static java.nio.charset.StandardCharsets.UTF_8;

/** One manual or scheduled paired session. Blocking socket operations
 * never occupy the shared studio worker. All active storage changes do. */
final class LibrarySyncSession {
    private final ExecutorService worker;
    private final LibrarySyncStore store;
    private volatile String phase="idle";
    private volatile int imported,conflicts,skipped,sent;
    private volatile long lastSuccess;
    private String reason="";
    private long generation;
    private Thread running;
    interface Binding {void bind(Socket socket)throws IOException;}
    private boolean automatic;
    private Binding binding;
    synchronized boolean automaticRunning(){return automatic&&running!=null;}
    synchronized void stopAutomatic(){if(automaticRunning())stop();}
    synchronized void stopManual(){if(!automatic)stop();}
    synchronized boolean automatic(boolean server,InetAddress ip,String key,Binding network)throws Exception{
        if(!ip.isSiteLocalAddress())throw new IOException("Private Wi-Fi required");
        return automatic(server,ip,key,network,LibrarySyncLink.PORT);
    }
    synchronized boolean automatic(boolean server,InetAddress ip,String key,Binding network,int port)throws Exception{
        if(running!=null)return false;
        automatic=true;binding=network;
        try{start(server,ip,key,port);return true;}
        catch(Exception e){automatic=false;binding=null;throw e;}
    }
    private Socket socket;
    private ServerSocket listener;
    LibrarySyncSession(ExecutorService worker,LibrarySyncStore store){this.worker=worker;this.store=store;}
    synchronized Map<String,Object> status(){
        Map<String,Object> data=new LinkedHashMap<>();
        data.put("automatic",automaticRunning());data.put("phase",phase);data.put("imported",imported);data.put("conflicts",conflicts);
        data.put("reason",reason);data.put("skipped",skipped);data.put("sent",sent);data.put("lastSuccess",lastSuccess);return data;
    }
    private synchronized boolean active(long ticket){return ticket==generation&&running!=null;}
    private synchronized void setPhase(long ticket,String value)throws IOException{
        if(!active(ticket))throw new IOException("Sync cancelled");
        phase=value;
    }
    private <T> T local(long ticket,Callable<T> task)throws Exception{
        if(!active(ticket))throw new IOException("Sync cancelled");
        // Never mutate the library after cancellation while waiting in queue.
        return worker.submit(()->{
            if(!active(ticket))throw new IOException("Sync cancelled");
            return task.call();
        }).get();
    }
    private synchronized void register(long ticket,Socket peer)throws IOException{
        if(!active(ticket)){peer.close();throw new IOException("Sync cancelled");}
        socket=peer;
    }
    synchronized void start(boolean server,InetAddress address,String pairing)throws Exception{
        if(running!=null)throw new IOException("Sync already running");
        if(!address.isSiteLocalAddress())throw new IOException("Private Wi-Fi required");
        start(server,address,pairing,LibrarySyncLink.PORT);
    }
    // Loopback-only test entry with an ephemeral port.
    synchronized void start(boolean server,InetAddress address,String pairing,int port)throws Exception{
        if(running!=null)throw new IOException("Sync already running");
        if(!address.isSiteLocalAddress()&&!address.isLoopbackAddress())throw new IOException("Private Wi-Fi required");
        if(java.util.Base64.getUrlDecoder().decode(pairing).length!=16)throw new IOException("Invalid pairing");
        long ticket=++generation;
        imported=conflicts=skipped=sent=0;
        if(server){
            listener=new ServerSocket(port,1,address);
            listener.setSoTimeout(automatic?0:90000);
        }
        ServerSocket acceptor=listener;
        reason="";phase=server?"waiting":"connecting";
        running=new Thread(()->run(ticket,server,address,pairing,port,acceptor),"LibrarySync");
        running.setDaemon(true);running.start();
    }
    synchronized int port(){return listener==null?-1:listener.getLocalPort();}
    synchronized void stop(){
        if(running==null)return;
        generation++;
        close(socket);close(listener);
        // Keep the worker reservation and busy phase until all in-flight
        // storage commits and terminal logging finish. An already-started
        // item is allowed to finish atomically.
    }
    private static void close(Closeable value){if(value!=null)try{value.close();}catch(IOException ignored){}}
    private void run(long ticket,boolean server,InetAddress address,String key,int port,ServerSocket acceptor){
        Socket peer=null;
        String outcome="error",problem="";
        try{

            if(server){
                peer=acceptor.accept();
                register(ticket,peer);
                close(acceptor);
                if(!peer.getInetAddress().isSiteLocalAddress()&&
                    !(address.isLoopbackAddress()&&peer.getInetAddress().isLoopbackAddress()))
                    throw new IOException("Peer outside private LAN");
            }else{
                peer=new Socket();register(ticket,peer);
                if(binding!=null)binding.bind(peer);
                peer.connect(new InetSocketAddress(address,port),5000);
            }
            peer.setSoTimeout(5000);
            LibrarySyncLink link=new LibrarySyncLink(peer,key,server);
            peer.setSoTimeout(180000);
            local(ticket,()->{store.recover();store.cleanupStages();store.log("started","","","");return null;});
            setPhase(ticket,"syncing");
            if(server){receive(ticket,link);send(ticket,link);}
            else{send(ticket,link);receive(ticket,link);}
            // Both receivers have acknowledged their final batch before success.
            local(ticket,()->{store.log("success","","","");return null;});
            outcome="success";
        }catch(Exception failure){
            problem=failure instanceof SocketTimeoutException?"timeout":
                failure instanceof SocketException||failure instanceof EOFException?"connection":
                failure instanceof ExecutionException?"storage":"session";
            try{worker.submit(()->{store.log("failed","","","");return null;}).get();}
            catch(Exception ignored){}
        }finally{
            close(peer);close(acceptor);
            synchronized(this){
                // Publish a terminal result only when the reservation,
                // sockets and storage/log operations have been released.
                if(ticket!=generation)outcome="cancelled";
                if(outcome.equals("success"))lastSuccess=System.currentTimeMillis();
                socket=null;listener=null;running=null;automatic=false;binding=null;
                reason="error".equals(outcome)?problem:"";phase=outcome;
            }
        }
    }
    private static void json(LibrarySyncLink link,JSONObject message)throws Exception{
        link.send(message.toString().getBytes(UTF_8));
    }
    private static JSONObject json(LibrarySyncLink link)throws Exception{
        return LibrarySyncStore.parseJson(link.read());
    }
    private static final byte[] SKIP={2}, ACK={3}, SAME={4};
    private static boolean is(byte[] a,byte[] b){return Arrays.equals(a,b);}
    private void send(long ticket,LibrarySyncLink link)throws Exception{
        List<String> keys=local(ticket,store::keys);
        for(String key:keys){
            try(LibrarySyncStore.Snapshot snap=local(ticket,()->store.snapshot(key))){
                if(snap==null)continue;
                JSONObject offer=LibrarySyncStore.describe(snap);
                LibrarySyncStore.validateOffer(offer);
                json(link,offer);
                byte[] answer=link.read();
                if(is(answer,SKIP)||is(answer,SAME)){
                    if(is(answer,SAME))local(ticket,()->{store.remember(key,offer.getString("version"));return null;});
                    skipped++;continue;
                }
                if(answer.length!=2||answer[0]!=1)throw new IOException("Unexpected sync response");
                JSONArray sizes=offer.getJSONArray("sizes");
                int mask=Byte.toUnsignedInt(answer[1]);
                if(mask>=(1<<sizes.length()))throw new IOException("Invalid requested parts");
                for(int i=0;i<sizes.length();i++){
                    if(sizes.getLong(i)==-1||(mask&(1<<i))==0)continue;
                    try(InputStream in=new FileInputStream(snap.file(i))){
                        byte[] data=new byte[LibrarySyncLink.CHUNK];int n;
                        while((n=in.read(data))!=-1){
                            if(!active(ticket))throw new IOException("Sync cancelled");
                            link.send(n==data.length?data:Arrays.copyOf(data,n));
                        }
                    }
                }
                if(!is(link.read(),ACK))throw new IOException("Sync item not acknowledged");
                sent++;
                local(ticket,()->{
                    store.remember(key,offer.getString("version"));
                    store.log("sent",offer.getString("lineage"),offer.getString("version"),key);return null;
                });
            }
        }
        json(link,new JSONObject().put("done",true));
        if(!is(link.read(),ACK))throw new IOException("Sync batch not acknowledged");
    }
    private void receive(long ticket,LibrarySyncLink link)throws Exception{
        Map<String,Map<String,String>> known=new HashMap<>();
        Map<String,LibrarySyncStore.Payload> payloads=new HashMap<>();
        // Hash staging outside the editor worker. A large library does not
        // materialize all images or thumbnails in memory.
        for(String key:local(ticket,store::keys)){
            try(LibrarySyncStore.Snapshot snap=local(ticket,()->store.snapshot(key))){
                if(snap==null)continue;
                JSONObject offer=LibrarySyncStore.describe(snap);
                known.computeIfAbsent(offer.getString("lineage"),ignored->new HashMap<>()).put(offer.getString("version"),key);
                store.indexPayload(offer,key,payloads);
            }
        }
        for(int count=0;count<=LibrarySyncStore.MAX_RECORDS;count++){
            JSONObject offer=json(link);
            if(offer.length()==1&&offer.optBoolean("done")){link.send(ACK);return;}
            if(count==LibrarySyncStore.MAX_RECORDS)throw new IOException("Too many records");
            String key=LibrarySyncStore.validateOffer(offer),version=offer.getString("version");
            if(!local(ticket,()->store.wanted(offer,known))){
                boolean suppressed=local(ticket,()->store.suppressedOffer(offer));
                local(ticket,()->{store.log(suppressed?"suppressed":"skipped",key,version,"");return null;});
                boolean same=!suppressed&&known.getOrDefault(key,Collections.emptyMap()).containsKey(version);
                if(same)local(ticket,()->{store.remember(known.get(key).get(version),version);return null;});
                link.send(same?SAME:SKIP);skipped++;continue;
            }
            try(LibrarySyncStore.Snapshot snap=new LibrarySyncStore.Snapshot(local(ticket,store::stage),offer)){
                JSONArray sizes=offer.getJSONArray("sizes");
                int payload=key.startsWith("project/")?0:1;
                String hash=offer.getJSONArray("hashes").getString(payload);
                boolean reused=local(ticket,()->store.reuse(payloads.get(hash),snap.file(payload)));
                if(reused&&(snap.file(payload).length()!=sizes.getLong(payload)||!LibrarySyncStore.digest(snap.file(payload)).equals(hash))){
                    java.nio.file.Files.delete(snap.file(payload).toPath());reused=false;
                }
                int mask=(1<<sizes.length())-1;
                if(reused)mask&=~(1<<payload);
                if(key.startsWith("project/")&&sizes.getLong(1)==-1)mask&=~2;
                link.send(new byte[]{1,(byte)mask});
                for(int i=0;i<sizes.length();i++){
                    long left=sizes.getLong(i);
                    if(left==-1||(mask&(1<<i))==0)continue;
                    try(FileOutputStream out=new FileOutputStream(snap.file(i))){
                        while(left>0){
                            byte[] data=link.read();
                            if(data.length==0||data.length>LibrarySyncLink.CHUNK||data.length>left)
                                throw new IOException("Invalid sync chunk");
                            out.write(data);left-=data.length;
                        }
                        out.getFD().sync();
                    }
                }
                LibrarySyncStore.verify(snap);
                String result=local(ticket,()->store.install(snap,known));
                if(!result.equals("skipped"))store.indexPayload(offer,known.get(key).get(version),payloads);
                if(result.equals("conflict"))conflicts++;
                else if(result.equals("imported")||result.equals("updated"))imported++;
                else skipped++;
                link.send(ACK);
            }
        }
    }
}
