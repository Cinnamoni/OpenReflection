// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.*;
import android.database.*;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import java.io.*;

/** Private, read-only, narrowly scoped grant to Android's package installer. */
public final class UpdateApkProvider extends ContentProvider {
    static Uri uri(Context c,String name){return Uri.parse("content://"+c.getPackageName()+".updates/"+name);}
    private File file(Uri u)throws FileNotFoundException{
        String name=u.getLastPathSegment();
        if(name==null||!name.matches("OpenReflection-[1-9][0-9]{0,7}\\.[0-9]{2}-arm64\\.apk")
            ||!uri(getContext(),name).equals(u))throw new FileNotFoundException();
        File file=new File(ReleaseUpdater.directory(getContext()),name);
        if(!file.isFile())throw new FileNotFoundException();
        return file;
    }
    @Override public boolean onCreate(){return true;}
    @Override public String getType(Uri u){return "application/vnd.android.package-archive";}
    @Override public ParcelFileDescriptor openFile(Uri u,String mode)throws FileNotFoundException{
        if(!"r".equals(mode))throw new FileNotFoundException();
        return ParcelFileDescriptor.open(file(u),ParcelFileDescriptor.MODE_READ_ONLY);
    }
    @Override public Cursor query(Uri u,String[] projection,String selection,String[] args,String sort){
        try{
            File f=file(u);
            String[] cols=projection==null?new String[]{OpenableColumns.DISPLAY_NAME,OpenableColumns.SIZE}:projection;
            MatrixCursor c=new MatrixCursor(cols);
            Object[] row=new Object[cols.length];
            for(int i=0;i<cols.length;i++){
                if(OpenableColumns.DISPLAY_NAME.equals(cols[i]))row[i]=f.getName();
                if(OpenableColumns.SIZE.equals(cols[i]))row[i]=f.length();
            }
            c.addRow(row);return c;
        }catch(FileNotFoundException e){return null;}
    }
    @Override public int delete(Uri u,String s,String[] a){throw new UnsupportedOperationException();}
    @Override public int update(Uri u,ContentValues v,String s,String[] a){throw new UnsupportedOperationException();}
    @Override public Uri insert(Uri u,ContentValues v){throw new UnsupportedOperationException();}
}
