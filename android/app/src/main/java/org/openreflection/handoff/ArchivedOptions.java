// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
import java.util.List;

// Stable recipe keys, scoped by category. Keep the underlying render slots
// populated so old projects, shared looks and history retain their output.
final class ArchivedOptions {
    private ArchivedOptions() {}
    static final List<String> PROFILES = Arrays.asList(
        "Anime", "Cel Shade", "People", "Nature", "Seascape", "Manga",
        "Golden Hour", "Woodland", "Blossom", "Backlight", "Graphic Art",
        "Skipper Stronger Fills", "Skipper Anime", "Neon Balance", "Pastel Balance");
    static final List<String> COLORS = Arrays.asList(
        "Amber Light", "Leaf Green", "Petal Pink", "Shadow Detail", "Poster Colour");
}
