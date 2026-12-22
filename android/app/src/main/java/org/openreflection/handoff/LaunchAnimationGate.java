// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.concurrent.atomic.AtomicBoolean;

/** The branded Flutter intro belongs to a cold app process, not every Activity. */
final class LaunchAnimationGate {
    private final AtomicBoolean claimed = new AtomicBoolean();

    boolean claim(boolean restoredActivity) {
        // A restored activity also consumes this process's claim. Android may
        // re-create the engine after reclaiming a background task.
        boolean alreadyClaimed = claimed.getAndSet(true);
        return !restoredActivity && !alreadyClaimed;
    }
}
