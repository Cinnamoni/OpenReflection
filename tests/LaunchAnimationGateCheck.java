// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.concurrent.atomic.AtomicInteger;

public final class LaunchAnimationGateCheck {
    public static void main(String[] args) throws Exception {
        LaunchAnimationGate cold = new LaunchAnimationGate();
        assert cold.claim(false);
        assert !cold.claim(false); // another Flutter engine in the same process
        assert !cold.claim(true);
        LaunchAnimationGate restored = new LaunchAnimationGate();
        assert !restored.claim(true); // background task restored after process death
        assert !restored.claim(false);
        assert new LaunchAnimationGate().claim(false); // fresh cold process
        LaunchAnimationGate parallel = new LaunchAnimationGate();
        AtomicInteger winners = new AtomicInteger();
        Thread[] threads = new Thread[8];
        for (int i=0;i<threads.length;i++) {
            threads[i] = new Thread(() -> { if (parallel.claim(false)) winners.incrementAndGet(); });
            threads[i].start();
        }
        for (Thread t : threads) t.join();
        assert winners.get() == 1;
        System.out.println("Cold process, restored task and concurrent launch claims passed");
    }
}
