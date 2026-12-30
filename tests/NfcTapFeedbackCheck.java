// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

public final class NfcTapFeedbackCheck {
    public static void main(String[] args) {
        for (boolean amplitudeControl : new boolean[]{true, false}) {
            assert NfcTapFeedback.pulse("off", amplitudeControl) == null;
            var gentle = NfcTapFeedback.pulse("gentle", amplitudeControl);
            var medium = NfcTapFeedback.pulse("medium", amplitudeControl);
            var strong = NfcTapFeedback.pulse("strong", amplitudeControl);
            assert gentle.duration() > 0 && gentle.duration() < medium.duration();
            assert medium.duration() < strong.duration() && strong.duration() <= 200;
            if (amplitudeControl) {
                assert gentle.amplitude() > 0 && gentle.amplitude() < medium.amplitude();
                assert medium.amplitude() < strong.amplitude() && strong.amplitude() <= 255;
            } else {
                assert gentle.amplitude() == -1 && medium.amplitude() == -1 && strong.amplitude() == -1;
            }
            for (Object invalid : new Object[]{null, "", "invalid", 0, true}) {
                assert !NfcTapFeedback.valid(invalid);
                assert NfcTapFeedback.normalize(invalid).equals("medium");
                assert NfcTapFeedback.pulse(invalid, amplitudeControl).equals(medium);
            }
        }
        for (String valid : new String[]{"off","gentle","medium","strong"}) {
            assert NfcTapFeedback.valid(valid);
            assert NfcTapFeedback.normalize(valid).equals(valid);
        }
        System.out.println("NFC tap feedback: default, off, bounded strength and duration fallback passed.");
    }
}
