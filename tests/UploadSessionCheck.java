// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.time.LocalDateTime;
import java.util.Arrays;

class UploadSessionCheck {
    static final byte[] HELLO = {0,3,2,0,0,4,6,10,4,8,3,40,0};
    static final byte[] OK = {0,3,2,0,0};
    static final byte[] IMAGE = new byte[60001];

    static UploadSession create(int limit) {
        return new UploadSession(IMAGE, new byte[6], limit >= 36 ? LocalDateTime.now() : null, limit, true);
    }
    static void reject(Runnable action) {
        try { action.run(); throw new AssertionError("Expected rejection"); }
        catch (IllegalStateException expected) {}
    }
    static void transfer(int limit) {
        UploadSession s = create(limit);
        byte[] start = s.send();
        assert start.length == (limit >= 36 ? 36 : 15);
        s.receive(new byte[]{32,3,2,0,0});
        s.receive(new byte[]{1,4,6,10,4,8,3,40,0});
        assert !s.ready();
        s.written();
        assert Arrays.equals(s.send(), new Init().openRequest());
        s.written();
        assert !s.ready();
        s.receive(OK);
        int progress = 0;
        boolean fast = false;
        for (int part = 0; part <= Photo.count(IMAGE); part++) {
            byte[] message = Photo.message(IMAGE, part);
            for (int i = 0; i * (limit - 1) < message.length; i++) {
                fast |= s.quick();
                assert Arrays.equals(s.send(), Photo.fragment(message, i, limit));
                assert !s.ready();
                s.written();
                assert s.percent() >= progress && s.percent() < 100;
                progress = s.percent();
            }
            assert !s.ready();
            s.receive(OK);
        }
        assert fast && s.percent() == 100 && s.stage() == UploadSession.Stage.ACCEPTED;
        reject(s::send);
    }
    public static void main(String[] args) {
        transfer(509);
        transfer(20);
        UploadSession s = create(509);
        reject(s::written);
        s.send();
        reject(s::send);
        byte[] locked = HELLO.clone();
        locked[12] = 1;
        reject(() -> s.receive(locked));
        s.close();
        reject(s::send);
        UploadSession denied = create(509);
        denied.send();
        denied.written();
        denied.receive(HELLO);
        denied.send();
        denied.written();
        reject(() -> denied.receive(new byte[]{0,3,2,0,5}));
        assert !denied.ready();
        UploadSession bad = create(509);
        bad.send();
        reject(() -> bad.receive(new byte[]{1,3,2,0,0}));
        bad.close();
        reject(bad::written);
    }
}
