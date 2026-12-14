package org.openreflection.handoff;

public final class FrameReview extends Main {
    static final java.util.concurrent.atomic.AtomicReference<byte[]> pending =
        new java.util.concurrent.atomic.AtomicReference<>();
    @Override public void onCreate(android.os.Bundle saved) {
        super.onCreate(saved);
        byte[] raw = pending.getAndSet(null);
        if (raw == null) finish();
        else review(raw);
    }
}
