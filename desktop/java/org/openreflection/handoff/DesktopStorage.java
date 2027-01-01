// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import android.util.WorkspaceJournal;
import java.nio.channels.*;
import java.nio.file.*;
import java.nio.file.attribute.BasicFileAttributes;
import java.util.*;

/**
 * Windows-only bootstrap preferences, deliberately outside the portable
 * workspace format. Workspace migration is copy-on-next-start, while both
 * old and new paths are idle. The original is never removed or overwritten.
 */
final class DesktopStorage implements AutoCloseable {
    private static final String DATA="OpenReflection-data", CACHE="OpenReflection-cache",
        SESSION=".openreflection-session.lock";
    private final Path defaultHome,appRoot,config,pending,marker;
    private final FileChannel bootstrapChannel;
    private final FileLock bootstrapLock;
    private FileChannel workspaceChannel;
    private FileLock workspaceLock;
    Path home,cache;
    boolean portable, freshDefaultHome;
    String migrationStatus="",recoveryStatus="";

    java.io.File collageParent(){return defaultHome.toFile();}
    private DesktopStorage(Path defaultHome,Path appRoot)throws IOException{
        Path requested=defaultHome.toAbsolutePath().normalize();
        this.appRoot=appRoot.toRealPath();
        Path parent=requested.getParent();
        Files.createDirectories(parent);
        parent=existingDirectory(parent);
        this.defaultHome=parent.resolve(requested.getFileName());
        config=parent.resolve("OpenReflection-storage.properties");
        pending=parent.resolve("OpenReflection-storage-pending.properties");
        marker=this.appRoot.resolve("OpenReflection-portable.properties");
        bootstrapChannel=FileChannel.open(parent.resolve("OpenReflection-storage.lock"),
                StandardOpenOption.CREATE,StandardOpenOption.WRITE);
        try{
            bootstrapLock=lock(bootstrapChannel);
        }catch(IOException|RuntimeException e){bootstrapChannel.close();throw e;}
    }

    static DesktopStorage open(Path defaultHome,Path appRoot)throws IOException{
        var storage=new DesktopStorage(defaultHome,appRoot);
        try{
            storage.resolve();storage.lockWorkspace();
            var recovery=WorkspaceJournal.recover(storage.home);
            if(recovery.retained()>0){
                storage.recoveryStatus="Interrupted workspace writes need review. Existing files and recovery data were retained.";
                if(present(storage.pending))storage.migrationStatus="Storage change paused until interrupted writes are reviewed.";
            }else{
                if(recovery.recovered()>0)storage.recoveryStatus="Recovered interrupted workspace writes.";
                storage.applyPending();
            }
            return storage;
        }catch(IOException|RuntimeException e){storage.close();throw e;}
    }

    private static FileLock lock(FileChannel channel)throws IOException{
        try{
            FileLock lock=channel.tryLock();
            if(lock==null)throw new IOException("Another OpenReflection session owns storage");
            return lock;
        }catch(OverlappingFileLockException e){throw new IOException("Another OpenReflection session owns storage",e);}
    }

    private static boolean present(Path p)throws IOException{
        if(Files.exists(p,LinkOption.NOFOLLOW_LINKS))return true;
        if(Files.notExists(p,LinkOption.NOFOLLOW_LINKS))return false;
        throw new IOException("Storage path unavailable");
    }
    private static Properties read(Path p)throws IOException{
        var out=new Properties();
        if(!present(p))return out;
        if(!Files.isRegularFile(p,LinkOption.NOFOLLOW_LINKS)||Files.size(p)>32768)
            throw new IOException("Invalid storage configuration");
        try(var in=Files.newInputStream(p)){out.load(in);}
        if(!"1".equals(out.getProperty("version")))throw new IOException("Invalid storage configuration version");
        return out;
    }
    private static void write(Path p,Properties values)throws IOException{
        values.setProperty("version","1");
        Path temp=Files.createTempFile(p.getParent(),".or-storage-",".tmp");
        try{
            try(var out=new FileOutputStream(temp.toFile())){values.store(out,null);out.getFD().sync();}
            Files.move(temp,p,StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
        }finally{Files.deleteIfExists(temp);}
    }
    private static void rejectLink(Path path)throws IOException{
        BasicFileAttributes attrs=Files.readAttributes(path,BasicFileAttributes.class,LinkOption.NOFOLLOW_LINKS);
        // On Windows junctions/reparse points can also report isDirectory().
        if(attrs.isSymbolicLink()||attrs.isOther())throw new IOException("Storage links are not supported");
    }
    private static Path existingDirectory(Path path)throws IOException{
        if(!path.isAbsolute()||!Files.isDirectory(path,LinkOption.NOFOLLOW_LINKS))
            throw new IOException("Configured storage folder is unavailable");
        // Windows canonicalizes legitimate 8.3 aliases, including the hosted
        // runner temporary directory. Compare two canonical names, then check
        // every component without following links; never mistake a short name
        // for a link or allow a junction to redirect a storage migration.
        Path named=path.toRealPath(LinkOption.NOFOLLOW_LINKS),real=path.toRealPath();
        if(!real.equals(named))throw new IOException("Storage links are not supported");
        for(Path component=named;component!=null;component=component.getParent())rejectLink(component);
        return real;
    }
    // The shared archive format is unchanged. The desktop entry points must
    // apply the same link policy as workspace migration and atomic writes:
    // linked media folders can otherwise redirect restore or backup outside
    // the selected workspace. Regular hard-linked history records are valid.
    static void validateArchivePaths(Path workspace,List<String> groups,boolean saving)throws IOException{
        Path root=existingDirectory(workspace.toAbsolutePath().normalize());
        for(String name:WorkspaceArchive.folders){
            if(!saving&&!groups.contains(name))continue;
            Path folder=root.resolve(name);
            if(!present(folder))continue;
            existingDirectory(folder);
            if(saving)try(var entries=Files.newDirectoryStream(folder)){
                for(Path entry:entries)if(WorkspaceArchive.valid(name+"/"+entry.getFileName()))
                    rejectLink(entry);
            }
        }
        for(String group:List.of("settings","lut")){
            if(!saving&&!groups.contains(group))continue;
            Path file=root.resolve(group.equals("settings")?"preferences.json":PlusPack.NAME);
            if(present(file))rejectLink(file);
        }
    }
    private static Path path(String value)throws IOException{
        if(value==null||value.isBlank())throw new IOException("Missing storage path");
        try{return Path.of(value);}
        catch(InvalidPathException e){throw new IOException("Invalid storage path");}
    }
    private static void writable(Path p)throws IOException{
        Path probe=Files.createTempFile(p,".or-write-check-",".tmp");
        Files.delete(probe);
    }
    private void resolve()throws IOException{
        portable=present(marker);
        if(portable){
            if(!"true".equals(read(marker).getProperty("portable")))
                throw new IOException("Invalid portable marker");
            home=existingDirectory(appRoot.resolve(DATA));
            cache=home.resolve("cache");
        }else{
            Properties options=read(config);
            String workspace=options.getProperty("workspace");
            if(workspace==null){
                freshDefaultHome=Files.notExists(defaultHome,LinkOption.NOFOLLOW_LINKS);
                Files.createDirectories(defaultHome);
                home=existingDirectory(defaultHome);
            }else home=existingDirectory(path(workspace));
            cache=options.containsKey("cache")?existingDirectory(path(options.getProperty("cache"))):home.resolve("cache");
        }
        if(cache.equals(home.resolve("cache")))Files.createDirectories(cache);
        cache=existingDirectory(cache);
        writable(home);writable(cache);
    }
    private void lockWorkspace()throws IOException{
        workspaceChannel=FileChannel.open(home.resolve(SESSION),StandardOpenOption.CREATE,StandardOpenOption.WRITE);
        try{workspaceLock=lock(workspaceChannel);}
        catch(IOException|RuntimeException e){workspaceChannel.close();workspaceChannel=null;throw e;}
    }
    private void unlockWorkspace()throws IOException{
        if(workspaceLock!=null){workspaceLock.release();workspaceLock=null;}
        if(workspaceChannel!=null){workspaceChannel.close();workspaceChannel=null;}
    }

    private static boolean overlap(Path a,Path b){return a.startsWith(b)||b.startsWith(a);}
    private Path target(String mode,String selected)throws IOException{
        Path parent;
        if(mode.equals("portable")){
            if(portable)throw new IOException("Portable mode is already active");
            parent=appRoot;
        }else{
            if(!mode.equals("workspace")&&!mode.equals("cache"))throw new IOException("Invalid storage operation");
            if(portable&&mode.equals("cache"))throw new IOException("Portable cache stays with portable data");
            parent=existingDirectory(path(selected));writable(parent);
        }
        Path target=parent.resolve(mode.equals("cache")?CACHE:DATA);
        if(overlap(target,home)||overlap(target,cache)||(!mode.equals("portable")&&overlap(target,appRoot)))
            throw new IOException("Choose a separate storage folder");
        if(present(target))throw new IOException("Destination already exists; choose a different folder");
        writable(parent);
        return target;
    }

    synchronized void schedule(String mode,String selected)throws IOException{
        Path destination=target(mode,selected);
        var p=new Properties();
        p.setProperty("mode",mode);p.setProperty("destination",destination.toString());
        p.setProperty("source",home.toString());p.setProperty("app",appRoot.toString());
        write(pending,p);migrationStatus="";
    }
    synchronized void cancel()throws IOException{
        Files.deleteIfExists(pending);migrationStatus="";
    }
    synchronized Map<String,Object> info()throws IOException{
        var out=new HashMap<String,Object>();
        out.put("workspace",home.toString());out.put("cache",cache.toString());
        out.put("portable",portable);out.put("status",migrationStatus);out.put("recoveryStatus",recoveryStatus);
        if(present(pending)){
            try{
                var p=read(pending);out.put("pending",p.getProperty("mode",""));
                out.put("destination",p.getProperty("destination",""));
            }catch(IOException|RuntimeException invalid){out.put("pending","invalid");}
        }
        return out;
    }

    private void applyPending()throws IOException{
        if(!present(pending))return;
        try{
            var request=read(pending);
            String mode=request.getProperty("mode","");
            Path dest=path(request.getProperty("destination")).normalize();
            if(("cache".equals(mode)&&cache.equals(dest))||
                    (!"cache".equals(mode)&&home.equals(dest))){
                // Commit completed on a previous startup; only the intent
                // cleanup was interrupted.
                cancel();return;
            }
            if(!home.toString().equals(request.getProperty("source"))||
                    !appRoot.toString().equals(request.getProperty("app")))
                throw new IOException("Storage source changed");
            Path verified=target(mode,dest.getParent().toString());
            if(!verified.equals(dest))throw new IOException("Storage destination changed");
            if("cache".equals(mode)){
                Files.createDirectory(dest);
                var options=read(config);options.setProperty("workspace",home.toString());
                options.setProperty("cache",dest.toString());write(config,options);
            }else{
                Path stage=Files.createTempDirectory(dest.getParent(),".or-workspace-copy-");
                copyWorkspace(home,stage);
                // Same-filesystem directory move without replacement.
                // A collision or incomplete copy never changes the active
                // pointer. Leave any orphaned copy for explicit inspection.
                Files.move(stage,dest);
                if("portable".equals(mode)){
                    var options=new Properties();options.setProperty("portable","true");
                    write(marker,options);
                }else{
                    var options=new Properties();options.setProperty("workspace",dest.toString());
                    write(config,options);
                    if(portable)Files.delete(marker);
                }
            }
            // Commit point: from here either the old or explicitly selected
            // new copy is authoritative. Failure to resolve must stop startup.
        }catch(IOException|RuntimeException failure){
            // Before committing a pointer the original remains authoritative.
            // Resolve again because a crash/error might follow pointer commit.
            unlockWorkspace();resolve();lockWorkspace();
            migrationStatus="Storage change could not be completed. The original was retained; review the destination before retrying.";
            return;
        }
        unlockWorkspace();resolve();lockWorkspace();cancel();
        migrationStatus="Storage change completed. The previous workspace was retained.";
    }

    private static void copyWorkspace(Path source,Path stage)throws IOException{
        Files.walkFileTree(source,new SimpleFileVisitor<Path>(){
            private void check(Path entry)throws IOException{
                rejectLink(entry);
                if(!entry.toRealPath().equals(entry.toRealPath(LinkOption.NOFOLLOW_LINKS)))
                    throw new IOException("Workspace contains a link");
            }
            @Override public FileVisitResult preVisitDirectory(Path dir,BasicFileAttributes attrs)throws IOException{
                if(dir.equals(source.resolve("cache")))return FileVisitResult.SKIP_SUBTREE;
                check(dir);
                if(!dir.equals(source))Files.createDirectory(stage.resolve(source.relativize(dir)));
                return FileVisitResult.CONTINUE;
            }
            @Override public FileVisitResult visitFile(Path file,BasicFileAttributes attrs)throws IOException{
                if(file.equals(source.resolve(SESSION)))return FileVisitResult.CONTINUE;
                check(file);
                if(!attrs.isRegularFile())throw new IOException("Workspace contains an unsupported file");
                Path copy=stage.resolve(source.relativize(file));
                Files.copy(file,copy);
                try(var channel=FileChannel.open(copy,StandardOpenOption.WRITE)){channel.force(true);}
                Files.setLastModifiedTime(copy,attrs.lastModifiedTime());
                return FileVisitResult.CONTINUE;
            }
        });
    }

    static void selfTest(Path root)throws IOException{
  Path base=Files.createTempDirectory(root,"or-storage-test"),local=Files.createDirectory(base.resolve("local")),
    app=Files.createDirectory(base.resolve("app")),destination=Files.createDirectory(base.resolve("destination")),
    cacheParent=Files.createDirectory(base.resolve("cache-parent")),leave=Files.createDirectory(base.resolve("leave"));
  Path original=local.resolve("OpenReflection");
  try(var s=DesktopStorage.open(original,app)){
    if(!s.home.equals(original.toRealPath()))throw new AssertionError("Canonical default workspace");
    Files.createDirectories(s.home.resolve("projects"));
    Files.writeString(s.home.resolve("projects/photo"),"original");
    Files.writeString(s.cache.resolve("discard"),"cache");
    s.schedule("workspace",destination.toString());
    Files.writeString(s.home.resolve("projects/photo"),"last edit");
    Path prefs=s.home.resolve("preferences.json");
    Files.writeString(prefs,"{\"saved\":false}");
    Path prepared=Files.createTempFile(s.home,".openreflection-",".tmp");
    try(var out=new FileOutputStream(prepared.toFile())){
        out.write("{\"saved\":true}".getBytes(java.nio.charset.StandardCharsets.UTF_8));out.getFD().sync();
    }
    WorkspaceJournal.prepare(s.home,prefs,prepared);
    try{var second=DesktopStorage.open(original,app);second.close();throw new AssertionError("Lock not enforced");}catch(IOException expected){}
  }
  Path copied=destination.resolve("OpenReflection-data");
  try(var s=DesktopStorage.open(original,app)){
    if(!s.home.equals(copied.toRealPath())||!Files.readString(s.home.resolve("projects/photo")).equals("last edit")||
       !Files.readString(original.resolve("projects/photo")).equals("last edit")||Files.exists(s.cache.resolve("discard"))||
       !Files.readString(s.home.resolve("preferences.json")).equals("{\"saved\":true}")||
       !Files.readString(original.resolve("preferences.json")).equals("{\"saved\":true}")||
       !s.recoveryStatus.equals("Recovered interrupted workspace writes."))
     throw new AssertionError("Migration");
    s.schedule("cache",cacheParent.toString());
  }
  try(var s=DesktopStorage.open(original,app)){
    if(!s.cache.equals(cacheParent.resolve("OpenReflection-cache").toRealPath()))throw new AssertionError("Cache location");
    s.schedule("portable",null);
  }
  try(var s=DesktopStorage.open(original,app)){
    if(!s.portable||!s.home.equals(app.resolve("OpenReflection-data").toRealPath())||!Files.exists(s.home.resolve("projects/photo")))
      throw new AssertionError("Portable migration");
    s.schedule("workspace",leave.toString());
    Files.createDirectory(leave.resolve("OpenReflection-data"));
  }
  try(var s=DesktopStorage.open(original,app)){
    if(!s.portable||!s.info().containsKey("pending")||s.migrationStatus.isEmpty())throw new AssertionError("Failed migration did not retain source");
    s.cancel();
  }
        try(var s=DesktopStorage.open(original,app)){
            try{s.schedule("workspace",base.resolve("missing").toString());throw new AssertionError("Missing path accepted");}
            catch(IOException expected){}
            try{s.schedule("cache",cacheParent.toString());throw new AssertionError("Portable external cache accepted");}
            catch(IOException expected){}
        }
        // Recovery conflicts must leave the active workspace and pending
        // migration untouched rather than copying over a newer preference.
        Path conflictLocal=Files.createDirectory(base.resolve("conflict-local")),
            conflictApp=Files.createDirectory(base.resolve("conflict-app")),
            conflictDest=Files.createDirectory(base.resolve("conflict-dest")),
            conflictHome=conflictLocal.resolve("OpenReflection");
        Path ready;
        try(var s=DesktopStorage.open(conflictHome,conflictApp)){
            Path prefs=s.home.resolve("preferences.json");Files.writeString(prefs,"{}");
            Path temp=Files.createTempFile(s.home,".openreflection-",".tmp");
            try(var out=new FileOutputStream(temp.toFile())){
                out.write("{\"pending\":true}".getBytes(java.nio.charset.StandardCharsets.UTF_8));out.getFD().sync();
            }
            ready=WorkspaceJournal.prepare(s.home,prefs,temp);
            Files.writeString(prefs,"{\"newer\":true}");
            s.schedule("workspace",conflictDest.toString());
        }
        try(var s=DesktopStorage.open(conflictHome,conflictApp)){
            if(!s.home.equals(conflictHome.toRealPath())||!s.info().containsKey("pending")||
               !Files.readString(s.home.resolve("preferences.json")).equals("{\"newer\":true}")||
               !Files.exists(ready)||Files.exists(conflictDest.resolve(DATA))||
               !s.recoveryStatus.startsWith("Interrupted workspace writes")||
               !s.migrationStatus.startsWith("Storage change paused"))throw new AssertionError("Recovery conflict lost original or migrated");
        }
        // Reject a linked parent even when the link leads to a legitimate
        // directory and the user selected a nested ordinary directory.
        Path realParent=Files.createDirectory(base.resolve("real-parent"));
        Path nested=Files.createDirectory(realParent.resolve("nested"));
        Path link=base.resolve("linked-parent");
        try{
            Files.createSymbolicLink(link,realParent.toAbsolutePath());
        }catch(IOException|UnsupportedOperationException unavailable){
            if(!System.getProperty("os.name","").startsWith("Windows"))throw unavailable;
            try{
                Process junction=new ProcessBuilder("cmd.exe","/c","mklink","/J",link.toString(),realParent.toString())
                    .redirectErrorStream(true).start();
                junction.getInputStream().readAllBytes();
                if(junction.waitFor()!=0)throw new IOException("Could not create test junction",unavailable);
            }catch(InterruptedException e){Thread.currentThread().interrupt();throw new IOException(e);}
        }
        try{
            if(!Files.isSameFile(link.resolve("nested"),nested))throw new AssertionError("Invalid link fixture");
            try{existingDirectory(link.resolve("nested").toAbsolutePath());throw new AssertionError("Linked parent accepted");}
            catch(IOException expected){}
        }finally{Files.delete(link);}
        // A configured external workspace unavailable at startup must
        // never silently create a new/default workspace.
        Path brokenLocal=Files.createDirectory(base.resolve("broken-local"));
        var broken=new Properties();broken.setProperty("workspace",base.resolve("missing").toString());
        write(brokenLocal.resolve("OpenReflection-storage.properties"),broken);
        Path separateApp=Files.createDirectory(base.resolve("separate-app"));
        try{
            var unexpected=DesktopStorage.open(brokenLocal.resolve("OpenReflection"),separateApp);
            unexpected.close();throw new AssertionError("Unavailable workspace opened");
        }catch(IOException expected){}
        if(Files.exists(brokenLocal.resolve("OpenReflection")))throw new AssertionError("Silent fallback workspace");
        // A portable folder moved as a unit remains authoritative even with
        // no preferences in the new account's local app-data directory.
        Path moved=base.resolve("moved-app"),newLocal=Files.createDirectory(base.resolve("new-local"));
        Files.move(app,moved);
        try(var s=DesktopStorage.open(newLocal.resolve("OpenReflection"),moved)){
            if(!s.portable||!Files.readString(s.home.resolve("projects/photo")).equals("last edit"))
                throw new AssertionError("Moved portable workspace");
        }
    }

    @Override public void close()throws IOException{
        try{unlockWorkspace();}
        finally{try{bootstrapLock.release();}finally{bootstrapChannel.close();}}
    }
}
