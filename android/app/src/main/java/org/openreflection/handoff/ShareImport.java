// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import java.util.ArrayList;
import java.util.LinkedHashSet;

/** Android share target. Each share gets its own modern editor session. */
public final class ShareImport extends Activity {
    static final String ACTION="org.openreflection.handoff.IMPORT_SHARED";
    static final int MAX_PHOTOS=12;

    // A new, non-exported host owns the renderer and the temporary URI grants.
    // Never forward sender-supplied Flutter extras, task flags or arbitrary data.
    public static final class Editor extends FlutterHome {}

    static ArrayList<Uri> images(Intent intent){
        LinkedHashSet<Uri> photos=new LinkedHashSet<>();
        if(intent==null)return new ArrayList<>();
        try{
            String action=intent.getAction();
            if(!Intent.ACTION_SEND.equals(action)&&!Intent.ACTION_SEND_MULTIPLE.equals(action))return new ArrayList<>();
            ClipData clip=intent.getClipData();
            if(clip!=null)for(int i=0;i<clip.getItemCount()&&photos.size()<=MAX_PHOTOS;i++)
                add(photos,clip.getItemAt(i).getUri());
            add(photos,intent.getData());
            if(Intent.ACTION_SEND.equals(action)){
                Object stream=intent.getParcelableExtra(Intent.EXTRA_STREAM);
                if(stream instanceof Uri)add(photos,(Uri)stream);
            }else{
                ArrayList<?> streams=intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM);
                if(streams!=null)for(Object stream:streams){
                    if(photos.size()>MAX_PHOTOS)break;
                    if(stream instanceof Uri)add(photos,(Uri)stream);
                }
            }
        }catch(RuntimeException malformed){return new ArrayList<>();}
        return new ArrayList<>(photos);
    }
    private static void add(LinkedHashSet<Uri> photos,Uri uri){
        if(photos.size()<=MAX_PHOTOS&&uri!=null&&"content".equals(uri.getScheme()))photos.add(uri);
    }
    @Override protected void onCreate(Bundle state){
        super.onCreate(state);
        open(this,getIntent());
    }
    // Old explicit shares addressed to Classic Studio use the same path.
    static void open(Activity from,Intent intent){
        try{
            ArrayList<Uri> images=images(intent);
            Intent editor=new Intent(from,Editor.class).setAction(ACTION);
            // Preserve the over-limit sentinel without granting or reading photos.
            if(images.size()>MAX_PHOTOS)editor.putExtra("tooMany",true);
            else if(!images.isEmpty()){
                ClipData clip=ClipData.newRawUri("Shared photos",images.get(0));
                for(int i=1;i<images.size();i++)clip.addItem(new ClipData.Item(images.get(i)));
                editor.setClipData(clip);
                editor.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            }
            try{from.startActivity(editor);}
            catch(SecurityException unreadable){
                from.startActivity(new Intent(from,Editor.class).setAction(ACTION));
            }
        }finally{from.finish();}
    }
}
