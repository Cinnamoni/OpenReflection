// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.Context;
import android.content.SharedPreferences;
import org.json.JSONObject;
import java.io.*;
import java.nio.charset.StandardCharsets;

/** Native camera controls use the same bundled translation asset as Flutter. */
final class NativeLanguage {
    private final JSONObject strings;
    final boolean rtl;
    private NativeLanguage(JSONObject strings,boolean rtl){this.strings=strings;this.rtl=rtl;}
    static NativeLanguage load(Context context){
        SharedPreferences prefs=CalibrationPreferences.read(context);
        String code=prefs.getString("languageCode",prefs.getBoolean("norwegian",false)?"nb":"en");
        if(code.matches("[a-z]{2,3}(?:-[A-Za-z]{2,4})?")){
            try(InputStream in=context.getAssets().open("flutter_assets/assets/languages/"+code+".json")){
                ByteArrayOutputStream out=new ByteArrayOutputStream();
                byte[] buf=new byte[8192];int n;
                while((n=in.read(buf))!=-1){
                    if(out.size()+n>1024*1024)throw new IOException("Language pack too large");
                    out.write(buf,0,n);
                }
                JSONObject pack=new JSONObject(new String(out.toByteArray(),StandardCharsets.UTF_8));
                if(!code.equals(pack.getString("code")))throw new IOException("Invalid language code");
                return new NativeLanguage(pack.getJSONObject("strings"),pack.optBoolean("rtl",false));
            }catch(Exception ignored){/* English fallback if a pack cannot be loaded. */}
        }
        return new NativeLanguage(new JSONObject(),false);
    }
    String text(String english){return strings.optString(english,english);}
}
