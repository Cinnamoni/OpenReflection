// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.*;
import android.database.*;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import java.io.*;

/** Unexported provider grants temporary read access to exactly one prepared PNG. */
public final class ShareImageProvider extends ContentProvider {
    static File directory(Context c){return new File(c.getCacheDir(),"review-share");}
    static Uri uri(Context c,String name){return Uri.parse("content://"+c.getPackageName()+".share/"+name);}
    private File file(Uri u)throws FileNotFoundException{
        String name=u.getLastPathSegment();
        if(!ReviewShareFile.validName(name)||!uri(getContext(),name).equals(u))throw new FileNotFoundException();
        try{return ReviewShareFile.resolve(directory(getContext()),name);}
        catch(IOException e){throw new FileNotFoundException();}
    }
    @Override public boolean onCreate(){return true;}
    @Override public String getType(Uri u){
        try{file(u);return "image/png";}catch(FileNotFoundException e){return null;}
    }
    @Override public ParcelFileDescriptor openFile(Uri u,String mode)throws FileNotFoundException{
        if(!"r".equals(mode))throw new FileNotFoundException();
        return ParcelFileDescriptor.open(file(u),ParcelFileDescriptor.MODE_READ_ONLY);
    }
    @Override public Cursor query(Uri u,String[] projection,String selection,String[] args,String sort){
        try{
            File f=file(u);
            String[] cols=projection==null?new String[]{OpenableColumns.DISPLAY_NAME,OpenableColumns.SIZE}:projection;
            MatrixCursor cursor=new MatrixCursor(cols);
            Object[] row=new Object[cols.length];
            for(int i=0;i<cols.length;i++){
                if(OpenableColumns.DISPLAY_NAME.equals(cols[i]))row[i]="OpenReflection.png";
                if(OpenableColumns.SIZE.equals(cols[i]))row[i]=f.length();
            }
            cursor.addRow(row);return cursor;
        }catch(FileNotFoundException e){return null;}
    }
    @Override public int delete(Uri u,String s,String[] args){throw new UnsupportedOperationException();}
    @Override public int update(Uri u,ContentValues v,String s,String[] args){throw new UnsupportedOperationException();}
    @Override public Uri insert(Uri u,ContentValues v){throw new UnsupportedOperationException();}
}
