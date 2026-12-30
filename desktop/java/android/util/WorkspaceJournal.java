// SPDX-License-Identifier: GPL-3.0-only
package android.util;

import java.io.*;
import java.nio.file.*;
import java.nio.file.attribute.BasicFileAttributes;
import java.security.*;
import java.util.*;

/** Recovery only for flushed, explicitly prepared internal workspace writes.
 * The caller holds the exclusive desktop workspace lock. No external paths,
 * anonymous partial temporaries, or changed destinations are replayed. */
public final class WorkspaceJournal {
    private static final String DIRECTORY=".openreflection-write-journal";
    private static final String ABSENT="-";
    private WorkspaceJournal(){}
    public record Result(int recovered,int retained){}
    static boolean present(Path path)throws IOException{
        if(Files.exists(path,LinkOption.NOFOLLOW_LINKS))return true;
        if(Files.notExists(path,LinkOption.NOFOLLOW_LINKS))return false;
        throw new IOException("Workspace recovery path unavailable");
    }
    private static void safeDirectory(Path root,Path dir)throws IOException{
        if(!dir.startsWith(root)||!Files.isDirectory(dir,LinkOption.NOFOLLOW_LINKS)||
           !dir.toRealPath().equals(dir.toRealPath(LinkOption.NOFOLLOW_LINKS)))
            throw new IOException("Invalid workspace recovery directory");
        for(Path p=dir;p!=null&&p.startsWith(root);p=p.getParent()){
            var attrs=Files.readAttributes(p,BasicFileAttributes.class,LinkOption.NOFOLLOW_LINKS);
            if(!attrs.isDirectory()||attrs.isSymbolicLink()||attrs.isOther())
                throw new IOException("Workspace recovery links are unsupported");
        }
    }
    private static Path journal(Path root,boolean create)throws IOException{
        Path journal=root.resolve(DIRECTORY);
        if(!present(journal)){
            if(!create)return null;
            Files.createDirectory(journal);
        }
        safeDirectory(root,journal);
        return journal;
    }
    private static boolean internal(Path relative){
        // Only known app-owned AtomicFile destinations. Even a malformed
        // recovery record cannot turn an export or arbitrary file into one.
        if(relative.getNameCount()==1){
            String name=relative.toString();
            return name.equals("preferences.json")||name.matches("desktop-[a-z-]+\\.(json|txt)");
        }
        if(relative.getNameCount()!=2&&relative.getNameCount()!=3)return false;
        String folder=relative.getName(0).toString(),name=relative.getFileName().toString();
        return relative.getNameCount()==2&&(
            folder.equals("projects")&&name.matches("[0-9]{12,20}\\.(png|json|thumb)")||
            (folder.equals("favourites")||folder.equals("sent"))&&name.matches("[a-f0-9-]+\\.e13\\.meta"))||
            relative.getNameCount()==3&&folder.equals("recently-deleted")&&
            relative.getName(1).toString().matches("[a-f0-9-]+")&&name.equals("manifest");
    }
    private static Path destination(Path root,String value)throws IOException{
        if(value==null||value.isBlank())throw new IOException("Missing workspace recovery destination");
        Path relative=Path.of(value);
        if(relative.isAbsolute()||!relative.normalize().equals(relative)||!internal(relative))
            throw new IOException("Invalid workspace recovery destination");
        Path target=root.resolve(relative);
        safeDirectory(root,target.getParent());
        return target;
    }
    private record Fingerprint(String sha,String modified){}
    private static Fingerprint fingerprint(Path file)throws IOException{
        if(!present(file))return new Fingerprint(ABSENT,ABSENT);
        var attrs=Files.readAttributes(file,BasicFileAttributes.class,LinkOption.NOFOLLOW_LINKS);
        if(!attrs.isRegularFile()||attrs.isSymbolicLink()||attrs.isOther())
            throw new IOException("Invalid workspace recovery file");
        MessageDigest hash;
        try{hash=MessageDigest.getInstance("SHA-256");}
        catch(NoSuchAlgorithmException impossible){throw new AssertionError(impossible);}
        try(var in=Files.newInputStream(file,LinkOption.NOFOLLOW_LINKS)){
            byte[] buffer=new byte[65536];
            for(int n;(n=in.read(buffer))!=-1;)hash.update(buffer,0,n);
        }
        var after=Files.readAttributes(file,BasicFileAttributes.class,LinkOption.NOFOLLOW_LINKS);
        if(!after.isRegularFile()||after.isSymbolicLink()||after.isOther()||attrs.size()!=after.size()||
            !attrs.lastModifiedTime().equals(after.lastModifiedTime())||
            !Objects.equals(attrs.fileKey(),after.fileKey()))throw new IOException("Workspace recovery file changed during verification");
        return new Fingerprint(HexFormat.of().formatHex(hash.digest()),attrs.lastModifiedTime().toString());
    }
    private static String digest(Path file)throws IOException{return fingerprint(file).sha();}
    private static boolean temporary(String name){
        return name!=null&&name.matches("\\.openreflection-[0-9]+\\.tmp");
    }
    static boolean tracks(Path root,Path target){
        return root!=null&&target.startsWith(root)&&internal(root.relativize(target));
    }
    static void createParent(Path root,Path target)throws IOException{
        Path ancestor=target.getParent();
        while(!present(ancestor))ancestor=ancestor.getParent();
        safeDirectory(root,ancestor);
        Files.createDirectories(target.getParent());
        validate(root,target);
    }
    static void validate(Path root,Path target)throws IOException{
        destination(root,root.relativize(target).toString());
        // Refuse a link or unsupported destination before creating a temp.
        if(present(target)){
            var attrs=Files.readAttributes(target,BasicFileAttributes.class,LinkOption.NOFOLLOW_LINKS);
            if(!attrs.isRegularFile()||attrs.isSymbolicLink()||attrs.isOther())
                throw new IOException("Invalid workspace write destination");
        }
    }
    public static Path prepare(Path root,Path target,Path temp)throws IOException{
        validate(root,target);
        if(!target.getParent().equals(temp.getParent())||!temporary(temp.getFileName().toString()))
            throw new IOException("Invalid workspace write temporary");
        String next=digest(temp);
        if(ABSENT.equals(next))throw new IOException("Missing prepared workspace write");
        var data=new Properties();
        data.setProperty("version","1");data.setProperty("destination",root.relativize(target).toString());
        data.setProperty("temporary",temp.getFileName().toString());
        Fingerprint previous=fingerprint(target);
        data.setProperty("previous",previous.sha());data.setProperty("previousModified",previous.modified());
        data.setProperty("prepared",next);
        Path dir=journal(root,true),stage=Files.createTempFile(dir,".preparing-",".tmp"),
            ready=dir.resolve(UUID.randomUUID()+".ready");
        try{
            try(var out=new FileOutputStream(stage.toFile())){data.store(out,null);out.getFD().sync();}
            Files.move(stage,ready,StandardCopyOption.ATOMIC_MOVE);
            return ready;
        }finally{Files.deleteIfExists(stage);}
    }
    static void cleanup(Path ready){
        if(ready!=null)try{Files.deleteIfExists(ready);}catch(IOException ignored){
            // A completed move leaves no temporary payload to replay.
        }
    }
    private static Properties read(Path ready)throws IOException{
        var attrs=Files.readAttributes(ready,BasicFileAttributes.class,LinkOption.NOFOLLOW_LINKS);
        if(!attrs.isRegularFile()||attrs.isSymbolicLink()||attrs.isOther()||attrs.size()>8192)
            throw new IOException("Invalid workspace recovery record");
        var data=new Properties();
        try(var in=Files.newInputStream(ready,LinkOption.NOFOLLOW_LINKS)){data.load(in);}
        if(data.size()!=6||!"1".equals(data.getProperty("version")))throw new IOException("Invalid workspace recovery record");
        return data;
    }
    public static Result recover(Path root)throws IOException{
        Path dir=journal(root,false);
        if(dir==null)return new Result(0,0);
        int recovered=0,retained=0;
        // A single writer may have left at most one ready record per target
        // in normal operation. Never infer order between conflicting records.
        Map<Path,List<Path>> groups=new HashMap<>();
        try(var partial=Files.newDirectoryStream(dir,".preparing-*.tmp")){
            for(Path ignored:partial)retained++; // preserve uncommitted descriptors, never replay
        }
        try(var records=Files.newDirectoryStream(dir,"*.ready")){
            for(Path ready:records){
                try{
                    var p=read(ready);
                    Path target=destination(root,p.getProperty("destination"));
                    groups.computeIfAbsent(target,unused->new ArrayList<>()).add(ready);
                }catch(IOException|RuntimeException invalid){retained++;}
            }
        }
        for(var group:groups.entrySet()){
            if(group.getValue().size()!=1){retained+=group.getValue().size();continue;}
            Path target=group.getKey(),ready=group.getValue().get(0);
            try{
                var p=read(ready);
                String previous=p.getProperty("previous"),prepared=p.getProperty("prepared"),
                    previousModified=p.getProperty("previousModified"),name=p.getProperty("temporary");
                if(!temporary(name)||previous==null||!previous.matches("-|[0-9a-f]{64}")||
                   previousModified==null||previousModified.isBlank()||previousModified.length()>64||
                   (ABSENT.equals(previous)!=ABSENT.equals(previousModified))||
                   prepared==null||!prepared.matches("[0-9a-f]{64}"))throw new IOException("Invalid workspace recovery record");
                Path temp=target.resolveSibling(name);
                Fingerprint current=fingerprint(target);String staged=digest(temp);
                if(current.sha().equals(prepared)&&ABSENT.equals(staged)){
                    cleanup(ready);continue; // rename committed; only marker cleanup remained
                }
                if(!current.sha().equals(previous)||!current.modified().equals(previousModified)||!staged.equals(prepared)){
                    retained++;continue; // never overwrite a changed destination or use partial data
                }
                Path relative=root.relativize(target);
                if(relative.getNameCount()==2&&relative.getName(0).toString().equals("projects")&&
                    !target.getFileName().toString().endsWith(".png")){
                    String nameWithoutExtension=target.getFileName().toString().replaceFirst("\\.[^.]+$","");
                    if(ABSENT.equals(digest(target.resolveSibling(nameWithoutExtension+".png")))){
                        retained++;continue; // never expose an edit with no complete source
                    }
                }
                Files.move(temp,target,StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
                recovered++;cleanup(ready);
            }catch(IOException|RuntimeException invalid){retained++;}
        }
        return new Result(recovered,retained);
    }
    private static Path staged(Path target,String text)throws IOException{
        Path temp=Files.createTempFile(target.getParent(),".openreflection-",".tmp");
        try(var out=new FileOutputStream(temp.toFile())){
            out.write(text.getBytes(java.nio.charset.StandardCharsets.UTF_8));out.getFD().sync();
        }
        return temp;
    }
    private static void check(boolean condition,String message){
        if(!condition)throw new AssertionError(message);
    }
    public static void selfTest(Path base)throws IOException{
        Path root=Files.createTempDirectory(base,"workspace-journal-").toRealPath();
        Path preferences=root.resolve("preferences.json");
        Files.writeString(preferences,"{\"old\":true}");
        Path prepared=staged(preferences,"{\"new\":true}");
        Path ready=prepare(root,preferences,prepared);
        check(Files.readString(preferences).contains("old"),"Preparation overwrote existing preferences");
        check(recover(root).equals(new Result(1,0))&&Files.readString(preferences).contains("new")&&
            !Files.exists(ready)&&!Files.exists(prepared),"Prepared replacement did not recover exactly once");
        check(recover(root).equals(new Result(0,0)),"Recovery was not idempotent");
        Path projects=Files.createDirectory(root.resolve("projects"));
        Path image=projects.resolve("1234567890123456.png"),state=projects.resolve("1234567890123456.json");
        Path source=staged(image,"complete source");prepare(root,image,source);
        check(recover(root).equals(new Result(1,0))&&Files.readString(image).equals("complete source"),"Missing source creation not recovered");
        Path metadata=staged(state,"{\"edit\":{}}");prepare(root,state,metadata);
        check(recover(root).equals(new Result(1,0))&&Files.readString(state).equals("{\"edit\":{}}"),"Prepared project state not recovered");
        Path anonymous=staged(preferences,"uncommitted and incomplete");
        check(recover(root).equals(new Result(0,0))&&Files.exists(anonymous)&&Files.readString(preferences).contains("new"),
            "Anonymous incomplete write was replayed");
        Path already=staged(preferences,"{\"committed\":true}");Path alreadyReady=prepare(root,preferences,already);
        Files.move(already,preferences,StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
        check(recover(root).equals(new Result(0,0))&&!Files.exists(alreadyReady),"Committed write was replayed");
        Path conflict=staged(preferences,"{\"older\":true}"),conflictReady=prepare(root,preferences,conflict);
        Files.writeString(preferences,"{\"newer\":true}");
        check(recover(root).equals(new Result(0,1))&&Files.readString(preferences).contains("newer")&&Files.exists(conflict)&&Files.exists(conflictReady),
            "Recovery overwrote newer preferences");
        Path layout=root.resolve("desktop-layout.json"),truncated=staged(layout,"complete");Path truncatedReady=prepare(root,layout,truncated);
        Files.writeString(truncated,"partial");
        check(recover(root).equals(new Result(0,2))&&!Files.exists(layout)&&Files.exists(truncatedReady),"Damaged staged payload replayed");
        Path bad=root.resolve(DIRECTORY).resolve("invalid.ready");Files.writeString(bad,"version=1\ndestination=../external.json\n");
        check(recover(root).equals(new Result(0,3))&&Files.exists(bad),"Malformed recovery record discarded");
        Path noSource=projects.resolve("9999999999999999.json"),noSourceTemp=staged(noSource,"{\"edit\":{}}");
        Path noSourceReady=prepare(root,noSource,noSourceTemp);
        check(recover(root).equals(new Result(0,4))&&!Files.exists(noSource)&&Files.exists(noSourceReady),"Orphan project exposed without source");
        Path ambiguous=root.resolve("desktop-visual.json");
        Path one=prepare(root,ambiguous,staged(ambiguous,"one")),two=prepare(root,ambiguous,staged(ambiguous,"two"));
        check(recover(root).equals(new Result(0,6))&&!Files.exists(ambiguous)&&Files.exists(one)&&Files.exists(two),"Ambiguous recovery was replayed");
        // Fully formed but escaping descriptor cannot modify a sibling even
        // with otherwise valid checksums and a real temporary.
        Path sibling=root.getParent().resolve("outside-"+UUID.randomUUID()+".json");
        Files.writeString(sibling,"untouched");
        Path escape=staged(sibling,"do not install");
        var forged=new Properties();forged.setProperty("version","1");
        forged.setProperty("destination","../"+sibling.getFileName().toString());
        forged.setProperty("temporary",escape.getFileName().toString());
        forged.setProperty("previous",digest(sibling));forged.setProperty("previousModified",fingerprint(sibling).modified());
        forged.setProperty("prepared",digest(escape));
        Path forgedReady=root.resolve(DIRECTORY).resolve("escape.ready");
        try(var out=new FileOutputStream(forgedReady.toFile())){forged.store(out,null);out.getFD().sync();}
        check(recover(root).equals(new Result(0,7))&&Files.readString(sibling).equals("untouched")&&Files.exists(escape)&&Files.exists(forgedReady),
            "Workspace recovery followed an escaping descriptor");
        Path blocked=root.resolve("desktop-blocked.json"),blockedTemp=staged(blocked,"prepared");
        Path blockedReady=prepare(root,blocked,blockedTemp);Files.createDirectory(blocked);
        check(recover(root).equals(new Result(0,8))&&Files.isDirectory(blocked)&&Files.exists(blockedReady)&&Files.exists(blockedTemp),
            "Unavailable replacement target was destroyed");
        // A rewrite with identical bytes is still a newer destination.
        // Coarse timestamp filesystems are handled with an unambiguous gap.
        Path same=root.resolve("desktop-identical.json");Files.writeString(same,"same");
        Path sameTemp=staged(same,"older prepared state"),sameReady=prepare(root,same,sameTemp);
        Files.setLastModifiedTime(same,java.nio.file.attribute.FileTime.fromMillis(
            Files.getLastModifiedTime(same).toMillis()+10000));
        check(recover(root).equals(new Result(0,9))&&Files.readString(same).equals("same")&&
            Files.exists(sameReady)&&Files.exists(sameTemp),"Newer identical bytes were overwritten");
        // Normal, failed and explicitly untracked writes must leave no new
        // ready record. A subsequent restart preserves the last good value.
        AtomicFile.setWorkspace(root);
        try{
            Path cpu=root.resolve("desktop-cpu-limit.txt");
            AtomicFile f=new AtomicFile(cpu.toFile());
            var out=f.startWrite();out.write('2');f.finishWrite(out);
            out=f.startWrite();out.write('3');f.failWrite(out);
            check(Files.readString(cpu).equals("2"),"Failed write changed previous value");
            Path external=root.resolve("desktop-external.json");
            f=new AtomicFile(external.toFile(),false);
            out=f.startWrite();out.write('x');f.finishWrite(out);
            check(Files.readString(external).equals("x"),"Explicit external write behavior changed");
        }finally{AtomicFile.setWorkspace(null);}
        check(recover(root).equals(new Result(0,9)),"Normal/failed writes left unintended recovery records");
        System.out.println("Workspace recovery: prepared/restart, exact parity, absent target, conflict, truncated, malformed, orphan, ambiguous, committed and aborted writes passed");
    }

}
