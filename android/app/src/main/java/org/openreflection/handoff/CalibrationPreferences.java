// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.Context;
import android.content.SharedPreferences;

final class CalibrationPreferences {
    static synchronized SharedPreferences read(Context context) {
        SharedPreferences prefs = context.getSharedPreferences("Main", Context.MODE_PRIVATE);
        // Preserve the choice of users upgrading an existing installation.
        String old = "officialOff";
        if (prefs.contains(old)) {
            boolean off = prefs.getBoolean("calibrationOff", prefs.getBoolean(old, false));
            prefs.edit().putBoolean("calibrationOff", off).remove(old).apply();
        }
        return prefs;
    }
}
