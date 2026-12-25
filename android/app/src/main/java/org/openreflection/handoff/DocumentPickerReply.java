// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Method-channel cancellation differs for a single photo and nullable documents. */
final class DocumentPickerReply {
    static final int PHOTO=721;
    private DocumentPickerReply(){}
    static Object cancelled(int request){
        return request==PHOTO?Boolean.FALSE:null;
    }
}
