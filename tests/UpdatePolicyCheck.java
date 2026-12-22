// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.net.URI;
final class UpdatePolicyCheck {
    public static void main(String[] args){
        assert UpdatePolicy.code("v2.09")==209;
        assert UpdatePolicy.code("v2.10")==210;
        assert UpdatePolicy.code("v10.00")==1000;
        for(String bad:new String[]{"v2.1","v2.10-beta","v0.01","v02.01","v99999999.99","2.10","v2.100","v2.10/"})
            assert UpdatePolicy.code(bad)==-1:bad;
        assert UpdatePolicy.checkError(200).isEmpty();
        assert UpdatePolicy.checkError(404).equals("releaseUnavailable");
        assert UpdatePolicy.checkError(401).equals("authenticationFailed");
        assert UpdatePolicy.checkError(403).equals("checkFailed");
        assert UpdatePolicy.checkFailure("releaseUnavailable");
        assert !UpdatePolicy.checkFailure("downloadFailed");
        assert UpdatePolicy.validCredential("github_pat_"+"a".repeat(64));
        assert !UpdatePolicy.validCredential("ghp_"+"a".repeat(64));
        assert !UpdatePolicy.validCredential("github_pat_short");
        assert UpdatePolicy.assetApi(123).toString().equals(UpdatePolicy.API+"releases/assets/123");
        assert !UpdatePolicy.downloadHost(UpdatePolicy.assetApi(123));
        URI privateAsset=UpdatePolicy.assetApi(123);
        assert UpdatePolicy.authorizeAsset(privateAsset,privateAsset);
        assert !UpdatePolicy.authorizeAsset(UpdatePolicy.assetApi(456),privateAsset);
        assert !UpdatePolicy.authorizeAsset(URI.create("https://release-assets.githubusercontent.com/asset"),privateAsset);
        assert !UpdatePolicy.authorizeAsset(URI.create("https://api.github.com.evil.com/repos/Cinnamoni/OpenReflection/releases/assets/123"),privateAsset);
        assert !UpdatePolicy.authorizeAsset(privateAsset,null);
        assert UpdatePolicy.due(1000,0);
        assert UpdatePolicy.due(1000,2000);
        assert !UpdatePolicy.due(2000,1000);
        assert UpdatePolicy.due(1000+UpdatePolicy.DAY,1000);
        assert !UpdatePolicy.newer(210,210,210);
        assert !UpdatePolicy.newer(210,211,212);
        assert UpdatePolicy.newer(210,212,212);
        String tag="v2.12",name=UpdatePolicy.asset(tag),url=UpdatePolicy.REPO+tag+"/"+name;
        assert UpdatePolicy.validAsset(tag,name,url,100,"");
        assert UpdatePolicy.validAsset(tag,name,url,100,"sha256:"+"a".repeat(64));
        assert !UpdatePolicy.validAsset(tag,name,url,100,"sha512:"+"a".repeat(64));
        assert !UpdatePolicy.validAsset(tag,name,url,UpdatePolicy.MAX_APK+1,"");
        assert !UpdatePolicy.validAsset(tag,name,url+"?x=1",100,"");
        assert !UpdatePolicy.validAsset(tag,"candidate.apk",url,100,"");
        assert UpdatePolicy.downloadHost(URI.create("https://release-assets.githubusercontent.com/asset?q=x"));
        assert UpdatePolicy.downloadHost(URI.create(url));
        for(String bad:new String[]{"http://github.com/a","https://github.com.evil.com/a","https://github.com@evil.com/a",
            "https://evil@github.com/a","https://github.com:444/a","file:///tmp/app.apk"})
            assert !UpdatePolicy.downloadHost(URI.create(bad)):bad;
        System.out.println("Release tags, version checks, daily scheduling, APK selection and redirect restrictions passed");
    }
}
