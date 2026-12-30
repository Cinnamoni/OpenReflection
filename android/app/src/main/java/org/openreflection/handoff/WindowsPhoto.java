// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.SharedPreferences;
import android.graphics.Bitmap;
import java.io.*;
import java.util.function.BiConsumer;
import org.json.JSONObject;

/** Save a flattened project and link the exact accepted raster to its local ID. */
final class WindowsPhoto {
    static int save(File home, SharedPreferences prefs, byte[] raw,
                    BiConsumer<Projects, String> prune) throws Exception {
        Projects projects = new Projects(home);
        long number = System.currentTimeMillis() * 1000L;
        String id;
        do { id = Long.toString(number++); }
        while (projects.file(id, ".json").exists() || projects.file(id, ".png").exists());
        JSONObject edit = new JSONObject().put("Profile", 0).put("Color", 0);
        JSONObject state = new JSONObject().put("edit", edit).put("origin", "Windows");
        Bitmap image = Bitmap.createBitmap(Studio.preview(raw, Photo.palette),
            Photo.W, Photo.H, Bitmap.Config.ARGB_8888);
        try {
            Bitmap thumbnail = Bitmap.createScaledBitmap(image, 180, 240, true);
            try {
                ByteArrayOutputStream bytes = new ByteArrayOutputStream();
                if (!thumbnail.compress(Bitmap.CompressFormat.PNG, 100, bytes))
                    throw new IOException("Cannot save thumbnail");
                projects.save(id, image, state.toString(), bytes.toByteArray());
            } finally { thumbnail.recycle(); }
        } catch (Exception failed) {
            projects.delete(id);
            throw failed;
        } finally { image.recycle(); }
        prune.accept(projects, id);
        if (!prefs.getBoolean("keep", true)) return TapLink.RECENT;
        try {
            new LibraryStore(home, prefs).record(false, raw, state.put("frame", "skipper").put("project", id));
            return TapLink.BOTH;
        } catch (Exception failed) { return TapLink.PARTIAL; }
    }
}
