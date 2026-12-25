// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class DocumentPickerReplyCheck {
    public static void main(String[] args){
        // The Flutter photo picker distinguishes false (user cancellation)
        // from null (missing document/failed result, offering Retry).
        assert Boolean.FALSE.equals(DocumentPickerReply.cancelled(DocumentPickerReply.PHOTO));
        // Other document operations return nullable bytes, lists or strings;
        // keep their existing cancellation protocol.
        for(int request=722;request<=730;request++)
            assert DocumentPickerReply.cancelled(request)==null;
        System.out.println("Single-photo cancellation and nullable document replies passed");
    }
}
