#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Apply the tested, image-derived blush/rose/over-red correction to Skipper.

This is a signed RGB-target delta on the independent Skipper base, fitted to
rendered colour averages (not vendor LUT nodes). No palette or selector changes.
Require the exact base revision: an unrelated camera table must not receive it.
"""
import argparse
import gzip
import hashlib
from pathlib import Path

BASE_SHA256 = "8296833add00e824f4abe63a15bbd8311c9aa5bf47082907febba7108562f32c"
RESULT_SHA256 = "9967798e663a4819f6a5a4932c69dbc662bf1cfc4c9f5bf73b0e8931a2915d71"
TARGET_START = 50
TARGET_LENGTH = 3 * 64**3
TARGET_END = TARGET_START + TARGET_LENGTH

def apply(base: bytes) -> bytes:
    if hashlib.sha256(base).hexdigest() != BASE_SHA256:
        raise ValueError("Expected the exact independent Skipper base revision")
    delta = gzip.decompress(Path(__file__).with_name("skipper-rose-delta.gz").read_bytes())
    if len(delta) != TARGET_LENGTH:
        raise ValueError("Invalid target correction length")
    corrected = bytearray(base)
    for i, code in enumerate(delta, TARGET_START):
        signed = code if code < 128 else code - 256
        value = base[i] + signed
        if not 0 <= value <= 255:
            raise ValueError("Target correction outside byte range")
        corrected[i] = value
    if hashlib.sha256(corrected).hexdigest() != RESULT_SHA256:
        raise ValueError("Corrected Skipper revision checksum mismatch")
    return bytes(corrected)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.write_bytes(apply(args.base.read_bytes()))
