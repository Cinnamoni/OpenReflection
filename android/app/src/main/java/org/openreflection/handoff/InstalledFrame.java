// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import java.io.InputStream;
import java.security.MessageDigest;

/** Only the known public package asset is read. No package code or private storage. */
final class InstalledFrame {
    private static final String PACKAGE="com.feibi.frame";
    private static final String ASSET="Spectra6_Render_LUT_6color_Default_v2.bin";
    private static final String SHA256="2714cda9c1cfc48461f3766ffed2dd47eb5234d783b7f1ab82c59e120d9dc113";

    static Intent launcher(Context context){
        return context.getPackageManager().getLaunchIntentForPackage(PACKAGE);
    }

    static Panel load(Context context){
        PackageManager pm=context.getPackageManager();
        try{
            if(!pm.getApplicationInfo(PACKAGE,0).enabled)return null;
            try(InputStream input=pm.getResourcesForApplication(PACKAGE).getAssets().open(ASSET)){
                byte[] bytes=new byte[50+4*262144];
                new java.io.DataInputStream(input).readFully(bytes);
                if(input.read()!=-1)return null;
                byte[] hash=MessageDigest.getInstance("SHA-256").digest(bytes);
                if(!String.format(java.util.Locale.ROOT,"%064x",new java.math.BigInteger(1,hash)).equals(SHA256))return null;
                return Panel.fromEI41(bytes);
            }
        }catch(Exception unavailable){
            return null;
        }
    }
}
