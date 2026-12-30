// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Local NFC read acknowledgement, not a successful photo upload signal. */
final class NfcTapFeedback {
    static final String KEY = "nfcTapVibration";
    static final String DEFAULT = "medium";
    record Pulse(int duration, int amplitude) {}

    private NfcTapFeedback() {}

    static boolean valid(Object value) {
        return "off".equals(value) || "gentle".equals(value)
            || "medium".equals(value) || "strong".equals(value);
    }
    static String normalize(Object value) {
        return valid(value) ? (String) value : DEFAULT;
    }
    static Pulse pulse(Object value, boolean amplitudeControl) {
        return switch (normalize(value)) {
            case "off" -> null;
            // Supported hardware varies amplitude and length; other phones
            // use the default amplitude with distinct, bounded lengths.
            case "gentle" -> new Pulse(45, amplitudeControl ? 80 : -1);
            case "strong" -> new Pulse(180, amplitudeControl ? 255 : -1);
            default -> new Pulse(90, amplitudeControl ? 160 : -1);
        };
    }
}
