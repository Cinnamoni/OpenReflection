package org.openreflection.handoff;

final class Vision {
    static int ink(byte[] raw,int i){
        int code=(raw[i/2]>>((1-i%2)*4))&15;
        return code>=5?code-1:code;
    }
}
