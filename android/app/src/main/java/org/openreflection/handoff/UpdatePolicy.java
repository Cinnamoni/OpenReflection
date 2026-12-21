// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.net.URI;

final class UpdatePolicy {
    static final String REPO="https://github.com/Cinnamoni/OpenReflection/releases/download/";
    static final long DAY=86400000L, MAX_APK=150L*1024*1024;
    static int code(String tag){
        if(tag==null||!tag.matches("v[1-9][0-9]{0,7}\\.[0-9]{2}"))return -1;
        long value=Long.parseLong(tag.substring(1).replace(".",""));
        return value<=2100000000L?(int)value:-1;
    }
    static boolean due(long now,long last){return last<=0||now<last||now-last>=DAY;}
    static String asset(String tag){return "OpenReflection-"+tag.substring(1)+"-arm64.apk";}
    static boolean validAsset(String tag,String name,String url,long size,String digest){
        return code(tag)>0&&asset(tag).equals(name)&&url.equals(REPO+tag+"/"+name)
            &&size>0&&size<=MAX_APK&&(digest.isEmpty()||digest.matches("sha256:[0-9a-fA-F]{64}"));
    }
    static boolean downloadHost(URI uri){
        String host=uri.getHost();
        return "https".equalsIgnoreCase(uri.getScheme())&&uri.getUserInfo()==null
            &&(uri.getPort()==-1||uri.getPort()==443)
            &&("github.com".equalsIgnoreCase(host)||"release-assets.githubusercontent.com".equalsIgnoreCase(host)
                ||"objects.githubusercontent.com".equalsIgnoreCase(host));
    }
    static boolean newer(long installed,long archive,int expected){
        return expected>installed&&archive==expected;
    }
    private UpdatePolicy(){}
}
