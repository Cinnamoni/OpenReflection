// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.net.*;
import java.util.Arrays;
import java.util.concurrent.*;
import javax.crypto.AEADBadTagException;

public class TapLinkTest {
    static final byte[] ID = {1, 2, 3, 4, 5, 6};
    static Socket connect(ServerSocket server) throws Exception {
        Socket socket = new Socket(server.getInetAddress(), server.getLocalPort());
        socket.setSoTimeout(3000);
        return socket;
    }
    static FutureTask<byte[]> receive(ServerSocket server, String key) {
        FutureTask<byte[]> task = new FutureTask<>(() -> {
            try (Socket pc = server.accept()) {
                pc.setSoTimeout(3000);
                return TapLink.receive(pc, key);
            }
        });
        new Thread(task).start();
        return task;
    }
    static void rejected(FutureTask<byte[]> task) throws Exception {
        try { task.get(); throw new AssertionError("Invalid tap accepted"); }
        catch (ExecutionException e) { if (!(e.getCause() instanceof AEADBadTagException)) throw e; }
    }
    public static void main(String[] args) throws Exception {
        String key = TapLink.newKey();
        try (ServerSocket server = new ServerSocket(0, 1, InetAddress.getLoopbackAddress())) {
            server.setSoTimeout(3000);
            var valid = receive(server, key);
            try (Socket phone = connect(server)) { TapLink.send(phone, key, ID); }
            if (!Arrays.equals(ID, valid.get())) throw new AssertionError();
            var wrong = receive(server, key);
            try (Socket phone = connect(server)) { TapLink.send(phone, TapLink.newKey(), ID); }
            catch (java.io.IOException expected) {}
            rejected(wrong);
            byte[] recorded;
            try (Socket phone = connect(server); Socket pc = server.accept()) {
                pc.getOutputStream().write(TapLink.random(32));
                pc.getOutputStream().write(1);
                TapLink.send(phone, key, ID);
                recorded = TapLink.read(pc, 34);
            }
            var replay = receive(server, key);
            try (Socket phone = connect(server)) {
                TapLink.read(phone, 32);
                phone.getOutputStream().write(recorded);
            }
            rejected(replay);
        }
        System.out.println("Tap selection, wrong key and replay checks passed");
    }
}
