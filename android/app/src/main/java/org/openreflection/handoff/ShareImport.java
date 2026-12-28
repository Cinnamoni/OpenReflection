// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.os.Build;
import java.util.AbstractList;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Collections;

/** Android share target. Each share gets its own modern editor session. */
public final class ShareImport extends FlutterHome {
    static final String ACTION="org.openreflection.handoff.IMPORT_SHARED";
    static final int MAX_PHOTOS=SharedPhotoSelection.MAX_PHOTOS;
    private final ArrayDeque<Intent> incomingEditors=new ArrayDeque<>();

    private boolean resumed;

    // A separate non-exported host is retained for old explicit shares
    // addressed to Classic Studio and a new share sent to an existing host.
    public static final class Editor extends FlutterHome {}

    private static boolean sharing(Intent intent){
        if(intent==null)return false;
        String action=intent.getAction();
        return Intent.ACTION_SEND.equals(action)||Intent.ACTION_SEND_MULTIPLE.equals(action);
    }
    static ArrayList<Uri> images(Intent intent){
        if(!sharing(intent))return new ArrayList<>();
        boolean multiple=Intent.ACTION_SEND_MULTIPLE.equals(intent.getAction());
        return SharedPhotoSelection.select(multiple,
            ()->{
                if(Build.VERSION.SDK_INT>=33){
                    return multiple?intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM,Uri.class):
                        Collections.singletonList(intent.getParcelableExtra(Intent.EXTRA_STREAM,Uri.class));
                }
                return multiple?intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM):
                    Collections.singletonList(intent.getParcelableExtra(Intent.EXTRA_STREAM));
            },
            ()->{
                ClipData clip=intent.getClipData();
                return clip==null?Collections.emptyList():new AbstractList<Uri>(){
                    @Override public Uri get(int i){return clip.getItemAt(i).getUri();}
                    @Override public int size(){return clip.getItemCount();}
                };
            },
            ()->Collections.singletonList(intent.getData()),
            value->value instanceof Uri&&"content".equals(((Uri)value).getScheme())?(Uri)value:null);
    }
    private static Intent editorIntent(Activity from,Intent incoming,Class<? extends Activity> target){
        ArrayList<Uri> images=images(incoming);
        Intent editor=new Intent(from,target).setAction(ACTION);
        // Preserve the over-limit sentinel without granting or reading photos.
        if(images.size()>MAX_PHOTOS)editor.putExtra("tooMany",true);
        else if(!images.isEmpty()){
            ClipData clip=ClipData.newRawUri("Shared photos",images.get(0));
            for(int i=1;i<images.size();i++)clip.addItem(new ClipData.Item(images.get(i)));
            editor.setClipData(clip);
            editor.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        }
        return editor;
    }
    @Override protected void onCreate(Bundle state){
        // Keep the actual receiving Activity alive for the whole import;
        // Android's temporary read grant belongs to that Activity stack.
        // Strip all sender-controlled Flutter extras, flags and arbitrary
        // data before FlutterActivity reads its launch Intent.
        setIntent(editorIntent(this,getIntent(),ShareImport.class));
        if(state!=null){
            ArrayList<Intent> pending=state.getParcelableArrayList("queuedSharedEditors");
            if(pending!=null)incomingEditors.addAll(pending);
        }
        super.onCreate(state);
    }
    @Override public void onSaveInstanceState(Bundle state){
        super.onSaveInstanceState(state);
        // Only the sanitized internal intents can enter this queue.
        if(!incomingEditors.isEmpty())
            state.putParcelableArrayList("queuedSharedEditors",new ArrayList<>(incomingEditors));
    }
    @Override public void onNewIntent(Intent intent){
        // A sender may request singleTop. Never replace the active edit or
        // hand arbitrary external intent extras to Flutter's embedding.
        Intent initial=getIntent();
        super.onNewIntent(new Intent(this,ShareImport.class));
        // Preserve the original sanitized launch when the embedding handles
        // another incoming Intent; the new image receives its own editor.
        setIntent(initial);
        if(sharing(intent)){
            incomingEditors.addLast(editorIntent(this,intent,Editor.class));
            dispatchPendingShares();
        }
    }
    @Override protected void onPause(){
        resumed=false;
        super.onPause();
    }
    @Override public void onPostResume(){
        super.onPostResume();
        resumed=true;
        dispatchPendingShares();
    }
    // Normal shares have a fresh document task. If Android delivers to the
    // existing host, drain on either arrival or resume, whichever comes last.
    private void dispatchPendingShares(){
        if(!resumed||isFinishing()||isDestroyed())return;
        while(!incomingEditors.isEmpty())startEditor(this,incomingEditors.removeFirst());
    }
    private static void launchEditor(Activity from,Intent incoming){
        startEditor(from,editorIntent(from,incoming,Editor.class));
    }
    private static void startEditor(Activity from,Intent editor){
        try{from.startActivity(editor);}
        catch(SecurityException unreadable){
            from.startActivity(new Intent(from,Editor.class).setAction(ACTION));
        }
    }
    // Old explicit shares addressed to Classic Studio use the same path.
    static void open(Activity from,Intent intent){
        try{launchEditor(from,intent);}
        finally{from.finish();}
    }
}
