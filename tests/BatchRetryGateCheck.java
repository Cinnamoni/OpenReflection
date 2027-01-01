// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class BatchRetryGateCheck {
    public static void main(String[] args)throws Exception{
        BatchRetryGate gate=new BatchRetryGate();
        assert gate.awaiting()==0;
        assert !gate.retry(1);
        var first=gate.begin();
        long firstId=gate.awaiting();
        assert firstId!=0;
        assert gate.retry(firstId);
        assert first.get();
        assert gate.awaiting()==0;
        assert !gate.retry(firstId);
        gate.finish(first);
        var next=gate.begin();
        long nextId=gate.awaiting();
        assert nextId!=firstId;
        gate.finish(first);
        // A second tap on the old, still-visible Retry must not approve
        // the new failure, even if it arrived before a fresh status poll.
        assert !gate.retry(firstId);
        assert !next.isDone();
        assert gate.awaiting()==nextId;
        assert gate.retry(nextId);
        assert next.get();
        gate.finish(next);
        var cancelled=gate.begin();
        long cancelId=gate.awaiting();
        gate.cancel();
        assert !cancelled.get();
        assert !gate.retry(cancelId);
        gate.finish(cancelled);
        assert gate.awaiting()==0;
        System.out.println("Batch retry identity and cancellation passed");
    }
}
