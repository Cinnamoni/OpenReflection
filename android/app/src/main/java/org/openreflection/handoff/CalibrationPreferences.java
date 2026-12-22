// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.Context;
import android.content.SharedPreferences;

final class CalibrationPreferences {
    static int count(SharedPreferences prefs){
        int n=prefs.getInt("measurementCount",prefs.getBoolean("mix51",false)?51:6);
        return CalibrationSheet.validLength(n)?n:6;
    }
    static synchronized SharedPreferences read(Context context) {
        SharedPreferences prefs = context.getSharedPreferences("Main", Context.MODE_PRIVATE);
        // Preserve the choice of users upgrading an existing installation.
        String old = "officialOff";
        if (prefs.contains(old)) {
            boolean off = prefs.getBoolean("calibrationOff", prefs.getBoolean(old, false));
            prefs.edit().putBoolean("calibrationOff", off).remove(old).apply();
        }
        if(prefs.contains("officialSupport")||prefs.contains("startOfficial"))
            prefs.edit().remove("officialSupport").remove("startOfficial").apply();
        return prefs;
    }
}
