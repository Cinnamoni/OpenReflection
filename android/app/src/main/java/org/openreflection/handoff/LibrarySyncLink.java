// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.net.Socket;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import javax.crypto.Cipher;
import javax.crypto.spec.*;

/** Versioned, mutually authenticated, encrypted frames on a separate LAN port.
 * Fresh challenges and direction/sequence/length AAD prevent replay, reflection
 * and reordering. No library metadata is sent until both peers authenticate. */
final class LibrarySyncLink {
    static final int PORT=43874, CHUNK=64*1024, MAX_FRAME=256*1024;
    private static final byte[] DOMAIN="OpenReflection Library Sync v1".getBytes(StandardCharsets.US_ASCII);
    private final DataInputStream in;
    private final DataOutputStream out;
    private final SecretKeySpec key;
    private final byte[] context;
    private final byte direction;
    private long sent, received;
    LibrarySyncLink(Socket socket,String pairing,boolean server)throws Exception{
        byte[] secret=java.util.Base64.getUrlDecoder().decode(pairing);
        if(secret.length!=16)throw new IOException("Invalid pairing");
        key=new SecretKeySpec(secret,"AES");
        in=new DataInputStream(new BufferedInputStream(socket.getInputStream()));
        out=new DataOutputStream(new BufferedOutputStream(socket.getOutputStream()));
        byte[] local=TapLink.random(32), remote=new byte[32];
        out.write(DOMAIN);out.write(local);out.flush();
        byte[] domain=new byte[DOMAIN.length];in.readFully(domain);
        if(!java.util.Arrays.equals(domain,DOMAIN))throw new IOException("Incompatible sync version");
        in.readFully(remote);
        context=ByteBuffer.allocate(DOMAIN.length+64).put(DOMAIN)
            .put(server?local:remote).put(server?remote:local).array();
        direction=(byte)(server?1:2);
        // Explicit proof in both directions before either side publishes data.
        if(server){expectProof();send(new byte[]{1});}
        else{send(new byte[]{1});expectProof();}
    }
    private void expectProof()throws Exception{
        if(!java.util.Arrays.equals(read(),new byte[]{1}))throw new IOException("Invalid peer proof");
    }
    private byte[] crypt(int mode,byte side,long sequence,int length,byte[] nonce,byte[] bytes)throws Exception{
        Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(mode,key,new GCMParameterSpec(128,nonce));
        cipher.updateAAD(ByteBuffer.allocate(context.length+13).put(context).put(side).putLong(sequence).putInt(length).array());
        return cipher.doFinal(bytes);
    }
    void send(byte[] bytes)throws Exception{
        if(bytes.length>MAX_FRAME)throw new IOException("Sync frame too large");
        byte[] nonce=TapLink.random(12);
        byte[] sealed=crypt(Cipher.ENCRYPT_MODE,direction,sent++,bytes.length,nonce,bytes);
        out.writeInt(bytes.length);out.write(nonce);out.write(sealed);out.flush();
    }
    byte[] read()throws Exception{
        int length=in.readInt();
        if(length<0||length>MAX_FRAME)throw new IOException("Invalid sync frame length");
        byte[] nonce=new byte[12], sealed=new byte[length+16];
        in.readFully(nonce);in.readFully(sealed);
        return crypt(Cipher.DECRYPT_MODE,(byte)(3-direction),received++,length,nonce,sealed);
    }
}
