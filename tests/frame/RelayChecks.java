// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.net.*;
import java.util.Arrays;
import java.util.concurrent.atomic.AtomicInteger;
import org.openreflection.Checks;

/** Real paired socket, synthetic Android Bluetooth outcomes. */
public final class RelayChecks {
    static void check(boolean condition) {
        if (!condition) throw new AssertionError();
    }
    static void transfer(int result, boolean invalid, boolean cancel) throws Exception {
        WindowsTap tap = new WindowsTap();
        byte[] raw = new byte[TapLink.RASTER_BYTES];
        Arrays.fill(raw, (byte)(invalid ? 0xff : 0x12));
        AtomicInteger saves = new AtomicInteger();
        try (ServerSocket server = new ServerSocket(0, 1, InetAddress.getLoopbackAddress())) {
            tap.startListener(raw, server, "AAAAAAAAAAAAAAAAAAAAAA", InetAddress::isLoopbackAddress,
                false, false, bytes -> {
                    check(Arrays.equals(raw, bytes));
                    saves.incrementAndGet();
                }, true);
            String outcome = Checks.relayPhone(server.getLocalSocketAddress(), invalid ? null : raw, result, () -> {
                check(tap.status().equals("Sending photo · 42%") && saves.get() == 0);
                if (cancel) tap.stop();
            });
            boolean success = !invalid && !cancel && result == 100;
            if (!cancel) check(outcome.equals(success ? "accepted" : invalid ? "handoff_failed" : "relay_failed"));
            String prefix = cancel ? "Stopped" : success ? "Frame accepted" : "Transfer stopped";
            for (int i = 0; i < 200 && !tap.status().startsWith(prefix); i++) Thread.sleep(10);
            check(tap.status().startsWith(prefix));
            check(saves.get() == (success ? 1 : 0));
        } finally { tap.shutdown(); }
    }
    public static void main(String[] args) throws Exception {
        WindowsTap.selfTest();
        transfer(100, false, false);
        transfer(-2, false, false);
        transfer(100, true, false);
        transfer(100, false, true);
        System.out.println("PASS: paired Wi-Fi relay, progress, acceptance, failure, invalid raster and cancellation");
    }
}
