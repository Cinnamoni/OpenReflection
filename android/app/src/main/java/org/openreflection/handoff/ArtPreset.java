// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Stable editor-only recipe identity. Art uses standard preparation and
 * the chosen calibrated serpentine renderer, not a new Profile enum slot. */
final class ArtPreset {
    static final String NAME="Art";
    static final int ID=MonochromePreset.BIT_PROFILE+1;

    private ArtPreset(){}
}
