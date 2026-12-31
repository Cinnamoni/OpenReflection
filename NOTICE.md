# OpenReflection

OpenReflection contributors, 2026. Project code is distributed under [GPL-3.0-only](LICENSE), without warranty. Each release includes matching build scripts and tests in its source archive.

The earlier Alpha 15 distribution used 0BSD. Its [original terms](https://github.com/Cinnamoni/OpenReflection/blob/24918c6d9700a169bacbae77912d2dc0b01a00a0/LICENSE) remain available. This release includes modified versions of that work, including a new protocol implementation and a revised colour model, December 2026.

Flutter, its engine and bundled third-party software have separate terms. See [third-party notices](THIRD_PARTY.txt). The Gradle wrapper is build tooling under [Apache-2.0](docs/Apache-2.0.txt). See [Gradle notice](docs/Gradle-NOTICE.txt). Android and Flutter SDKs are external build requirements.

Reflection Frame and E Ink Spectra 6 identify compatible hardware. OpenReflection is independent of the manufacturers. No official application, firmware or manufacturer colour profiles are included.

The bundled Skipper colour table is derived from a contributor’s OpenReflection camera calibration of their own panel and is distributed as part of OpenReflection. It is not extracted from a vendor application; the original camera export and photographs are not bundled.

## Localization dependencies

The Flutter SDK localization package is covered by the Flutter BSD license reproduced in THIRD_PARTY.txt. The SDK localization package depends on intl 0.19.0, whose notice and terms follow.

Copyright 2013, the Dart project authors.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are
met:

    * Redistributions of source code must retain the above copyright
      notice, this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above
      copyright notice, this list of conditions and the following
      disclaimer in the documentation and/or other materials provided
      with the distribution.
    * Neither the name of Google LLC nor the names of its
      contributors may be used to endorse or promote products derived
      from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
"AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

The Skipper Warm profile uses an independently regenerated colour table derived from the project camera calibration. See [generation and benchmark details](SKIPPER_WARM.md). The generator and generated table are distributed under GPL-3.0-only.
