// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.SharedPreferences;
import java.io.File;
import java.util.Arrays;

/** Run against the desktop Android storage adapters with a fresh temp directory. */
public final class WindowsPhotoTest {
    public static void main(String[] args) throws Exception {
        File home = java.nio.file.Files.createTempDirectory("windows-photo").toFile();
        var prefs = new SharedPreferences(new File(home, "settings"));
        var store = new LibraryStore(home, prefs);
        var projects = new Projects(home);
        byte[] raw = Studio.chart();
        if (WindowsPhoto.save(home, prefs, raw, (p,id)->{}) != TapLink.BOTH) throw new AssertionError();
        var sent = store.list(false);
        if (sent.length != 1 || !Arrays.equals(raw, Studio.read(sent[0]))) throw new AssertionError();
        String id = LibraryStore.read(LibraryStore.meta(sent[0])).getString("project");
        if (projects.thumbnail(id).length == 0 || projects.open(id).getWidth() != Photo.W ||
                projects.list(false).size() != 1) throw new AssertionError();
        prefs.edit().putBoolean("keep", false).commit();
        if (WindowsPhoto.save(home, prefs, raw, (p,i)->{}) != TapLink.RECENT ||
                store.list(false).length != 1 || projects.list(false).size() != 2) throw new AssertionError();
        System.out.println("Linked Recent and Sent, byte parity, thumbnail, reopen and history opt-out passed");
    }
}
