package org.openreflection.handoff;
import android.content.*;
import android.database.*;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import java.io.*;
public final class Capture extends ContentProvider {
 static Uri uri(Context c){return Uri.parse("content://"+c.getPackageName()+".capture/chart.jpg");}
 static File file(Context c){return new File(c.getCacheDir(),"chart.jpg");}
 public boolean onCreate(){return true;}
 public String getType(Uri u){return "image/jpeg";}
 public ParcelFileDescriptor openFile(Uri u,String mode)throws FileNotFoundException{
  if(!uri(getContext()).equals(u))throw new FileNotFoundException();
  return ParcelFileDescriptor.open(file(getContext()),ParcelFileDescriptor.parseMode(mode));
 }
 public Cursor query(Uri u,String[] projection,String selection,String[] args,String sort){
  if(!uri(getContext()).equals(u))return null;
  MatrixCursor cursor=new MatrixCursor(new String[]{"_display_name","_size"});
  cursor.addRow(new Object[]{"chart.jpg",file(getContext()).length()});return cursor;
 }
 public int delete(Uri u,String s,String[] a){return 0;}
 public int update(Uri u,ContentValues v,String s,String[] a){return 0;}
 public Uri insert(Uri u,ContentValues v){return null;}
}
