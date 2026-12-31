# SPDX-License-Identifier: GPL-3.0-only
"""Compile the Windows JVM host from the same editor recipes as Android.

Only the host/platform adapters differ. Explicit boundaries fail closed if
the Android bridge is reorganised; no copied LUT or renderer is maintained.
"""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
ANDROID = ROOT / 'android/app/src/main/java'
PACKAGE = 'org/openreflection/handoff'
DESKTOP = ROOT / 'desktop/java'
JSON_URL = 'https://repo.maven.apache.org/maven2/org/json/json/20240303/json-20240303.jar'
JSON_HASH = '3cf6cd6892e32e2b4c1c39e0f52f5248a2f5b37646fdfbb79a66b46b618414ed'

def section(source, start, end):
    if source.count(start) != 1:
        raise ValueError(f'Expected one shared boundary: {start}')
    at = source.index(start)
    return source[at:source.index(end, at+len(start))]

def generate(out):
    out.mkdir(parents=True, exist_ok=True)
    m = (ANDROID / PACKAGE / 'Main.java').read_text(encoding='utf-8')
    h = (ANDROID / PACKAGE / 'FlutterHome.java').read_text(encoding='utf-8')
    # Native Classic Studio marks aren't exposed in Flutter. A desktop
    # invocation of that Android-only path fails rather than silently diverges.
    main = '''package org.openreflection.handoff;
import android.graphics.*;
import java.util.*;
final class Main {
 private static final int PANEL=6;
 static final String[] labels=SpectraLooks.labels();
 private static class Mark {
  Mark copy(){throw new UnsupportedOperationException("Classic Studio");}
  void draw(Canvas c){throw new UnsupportedOperationException("Classic Studio");}
 }
'''
    main += section(m, ' static String modeName(', ' private static class Mark')
    main += section(m, ' static class State extends Look', ' private void remember()')
    main += section(m, ' static int[] resize(', ' private byte[] process(')
    main += section(m, ' static byte[] process(State v,Bitmap input,int[] p,Bitmap canvas,Canvas c,int ticket,java.util.function.IntSupplier current,boolean calibrated,int[] paper,Panel[] profiles){', ' private final Handler screen')
    main += section(m, ' private static void matWhite(', ' private final android.util.LruCache')
    (out / 'Main.java').write_text(main+'}\n', encoding='utf-8')
    shared = ''
    def add(start,end):
        nonlocal shared
        shared += section(h,start,end)
    add('    private static final class DisplayBitmap', '    @Override public void configureFlutterEngine')
    add('    private List<String> modes(', '    private SharedPreferences prefs()')
    add('    private final java.util.concurrent.atomic.AtomicReferenceArray<byte[]> lab', '    private int libraryExport(')
    add('    private int[] resized()', '    @Override void sent()')
    add('    private byte[] png(', '    private Object openBook(')
    add('    private synchronized void installCalibration(', '    private Object action(')
    # The regular settings, projects, library and report methods are shared.
    actions = section(h,'    private Object action(', '        case "resume":')
    actions = actions.replace(section(actions,'        case "manual":','        case "refreshBudget":'),
        '        case "releaseScan":scanPixels=null;sampled=null;sampledPage=-1;return true;\n        case "sheet":return sheet(m);\n')
    shared += actions + '''
        default: return desktopAction(m);
        }
    }
'''
    add('    private Object refreshProof(', '    // Temporary route cleanup')
    add('    private final PreviewCache labCache=', '    private void resetEditorSurfaces()')
    shared=shared.replace('Main.stamp(raw,i,','stamp(raw,i,')
    # Android asks for frame setup when hardware is missing; Windows
    # needs a paper simulation default, but must not persist that default
    # before an explicit choice or workspace restore.
    hardware_read='opts.put("hardware",prefs().getString("hardware",""));'
    if shared.count(hardware_read)!=1:
        raise ValueError('Expected one shared hardware settings read')
    shared=shared.replace(hardware_read,'opts.put("hardware",prefs().getString("hardware","skipper"));',1)
    # Keep the settings read one round trip. The host's existing budget
    # refresh above applies the native cap before reporting it.
    budget_read='opts.put("constrained",refreshBudget());'
    if shared.count(budget_read)!=1:
        raise ValueError('Expected one shared budget settings read')
    shared=shared.replace(budget_read,budget_read+'\n            opts.put("desktopCpuBudget",desktopCpuStatus());',1)
    shared=shared.replace(budget_read,budget_read+'\n            opts.put("desktopRecoveryStatus",storage==null?"":storage.recoveryStatus);',1)
    # Use desktop storage for generated previews without changing the Android worker.
    def desktop_only(old,new):
        nonlocal shared
        if shared.count(old)!=1:
            raise ValueError('Expected one shared cache hook: '+old)
        shared=shared.replace(old,new,1)
    desktop_only(budget_read,budget_read+'\n            opts.put("desktopDiskGiB",artwork.budget());')
    desktop_only('case "thumb":return savedThumbnail(Studio.read(item(m)));',
                 'case "thumb":return cachedSavedThumbnail(item(m));')
    desktop_only('FileMemo disk=option','DesktopArtworkCache.Entry disk=option')
    desktop_only('new FileMemo(getCacheDir(),','artwork.option(')
    desktop_only('RenderDisk persistent=null;', 'DesktopArtworkCache.Entry persistent=null;')
    desktop_only('new RenderDisk(getCacheDir(),','artwork.render(')
    desktop_only('library().trash("project",id);','desktopTrash("project",id);')
    desktop_only('library().trash("project",(String)m.arguments);','desktopTrash("project",(String)m.arguments);')
    desktop_only('case "libraryTrash":return library().trash(', 'case "libraryTrash":return desktopTrash(')
    desktop_only('case "remove":return library().trash(', 'case "remove":return desktopTrash(')
    # These Android values affect caches/diagnostics only.
    # An installed update retains the JAR path. Use the content fingerprint
    # for the catalogue/Auto identity and persistent render recipe.
    desktop_only('getApplicationInfo().sourceDir.hashCode()', 'DesktopArtworkCache.engineIdentity()')
    desktop_only('getApplicationInfo().sourceDir', 'DesktopArtworkCache.engineIdentity()')
    template=(DESKTOP / PACKAGE / 'DesktopHost.java').read_text(encoding='utf-8')
    if template.count('// SHARED_EDITOR')!=1:
        raise ValueError('Missing shared editor insertion point')
    (out/'DesktopHost.java').write_text(template.replace('// SHARED_EDITOR',shared),encoding='utf-8')

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--output',type=Path,default=ROOT/'build/desktop')
    parser.add_argument('--json-jar',type=Path)
    args=parser.parse_args()
    out=args.output.resolve()
    out.mkdir(parents=True,exist_ok=True)
    jar=out/'json.jar'
    if args.json_jar:
        shutil.copyfile(args.json_jar,jar)
    elif not jar.exists():
        with urllib.request.urlopen(JSON_URL,timeout=60) as response:
            jar.write_bytes(response.read())
    if hashlib.sha256(jar.read_bytes()).hexdigest()!=JSON_HASH:
        raise SystemExit('JSON dependency checksum failed')
    generated=out/'generated'/PACKAGE
    generate(generated)
    classes=out/'classes'
    shutil.rmtree(classes,ignore_errors=True)
    classes.mkdir()
    import os
    java_home=Path(os.environ.get('JAVA_HOME',''))
    javac=str(java_home/'bin/javac') if (java_home/'bin/javac').exists() else 'javac'
    jar_tool=str(java_home/'bin/jar') if (java_home/'bin/jar').exists() else 'jar'
    path=os.pathsep.join(map(str,[out/'generated',DESKTOP,ANDROID]))
    subprocess.run(([javac] if shutil.which(javac) else ['java','-m','jdk.compiler/com.sun.tools.javac.Main'])+['-encoding','UTF-8','-source','17','-target','17','-cp',str(jar),'-sourcepath',path,'-d',str(classes),str(generated/'DesktopHost.java')],check=True)
    subprocess.run(([jar_tool] if shutil.which(jar_tool) else ['java','-m','jdk.jartool/sun.tools.jar.Main'])+['--create','--file',str(out/'openreflection-desktop.jar'),'-C',str(classes),'.','-C',str(ROOT/'android/app/src/main/resources'),'.'],check=True)
if __name__=='__main__':
    main()
