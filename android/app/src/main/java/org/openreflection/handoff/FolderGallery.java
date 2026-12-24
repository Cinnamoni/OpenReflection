// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.ContentResolver;
import android.database.Cursor;
import android.net.Uri;
import android.provider.DocumentsContract;
import java.io.IOException;
import java.util.*;

/** A transient, read-only index of the user-selected document tree. */
final class FolderGallery {
    static final class Entry {
        final String name;
        final Uri uri;
        Entry(String name, Uri uri){this.name=name;this.uri=uri;}
    }
    final int session;
    final String title;
    final List<Entry> entries;
    private FolderGallery(int session,String title,List<Entry> entries){
        this.session=session;this.title=title;this.entries=Collections.unmodifiableList(entries);
    }
    static FolderGallery read(ContentResolver resolver,Uri tree,int session)throws IOException{
        String id=DocumentsContract.getTreeDocumentId(tree);
        String docId=DocumentsContract.Document.COLUMN_DOCUMENT_ID;
        String name=DocumentsContract.Document.COLUMN_DISPLAY_NAME;
        String mime=DocumentsContract.Document.COLUMN_MIME_TYPE;
        Uri root=DocumentsContract.buildDocumentUriUsingTree(tree,id);
        String title="Artwork";
        try(Cursor c=resolver.query(root,new String[]{name},null,null,null)){
            if(c!=null&&c.moveToFirst()&&!c.isNull(0))title=c.getString(0);
        }
        List<Entry> entries=new ArrayList<>();
        Uri children=DocumentsContract.buildChildDocumentsUriUsingTree(tree,id);
        try(Cursor c=resolver.query(children,new String[]{docId,name,mime},null,null,null)){
            if(c==null)throw new IOException("Could not read folder");
            while(c.moveToNext()){
                String child=c.getString(0),label=c.getString(1),type=c.getString(2);
                if(child==null||label==null||DocumentsContract.Document.MIME_TYPE_DIR.equals(type))continue;
                String lower=label.toLowerCase(Locale.ROOT);
                boolean image=type!=null&&type.startsWith("image/");
                if(!image&&!lower.matches(".*\\.(jpe?g|png|webp|gif|bmp|heic|heif|avif|tiff?|dng)$"))continue;
                entries.add(new Entry(label,DocumentsContract.buildDocumentUriUsingTree(tree,child)));
            }
        }
        entries.sort(Comparator.comparing((Entry e)->e.name,String.CASE_INSENSITIVE_ORDER)
            .thenComparing(e->e.name).thenComparing(e->e.uri.toString()));
        return new FolderGallery(session,title,entries);
    }
    Map<String,Object> metadata(){
        List<String> names=new ArrayList<>(entries.size());
        for(Entry e:entries)names.add(e.name);
        Map<String,Object> out=new HashMap<>();
        out.put("session",session);out.put("title",title);out.put("photos",names);
        return out;
    }
    Uri photo(int index){
        if(index<0||index>=entries.size())throw new IllegalArgumentException("Artwork unavailable");
        return entries.get(index).uri;
    }
}
