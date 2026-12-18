# Release signing

Production signing uses one long-lived PKCS12 key. The production credential is only requested by the signing job for a manual publish run on main. It stays outside the checkout, build job and uploaded files. A normal push uses a disposable certificate to exercise signing and skips publication. Pull requests only build and test. Review workflow changes before merging because maintainers who can change workflows can affect secret handling.

## First setup on a trusted computer

Use Python 3.11+, JDK 17 (including keytool) and GitHub CLI. Sign in as an administrator of Cinnamoni/OpenReflection. In a terminal at the repository root, run the following commands. Windows users can replace python3 with py -3.

```sh
gh auth login
python3 scripts/setup_signing.py
```

Choose a long unique password and store it in a password manager. The script creates an encrypted file under your home directory at `.openreflection-signing/release.p12`. Keep a second secure backup separately. Record the printed SHA-256 certificate fingerprint. Type YES to store the signing bundle in the repository's Actions secret ANDROID_SIGNING_BUNDLE. The script refuses to overwrite an existing secret. If an upload fails, rerun it with the same local key.

Never commit this key or its password. Losing both the secret and backup breaks update continuity. If the secret needs restoring, recover the original local backup first and verify its fingerprint against the last release.

## Publish a reviewed commit

Open Actions → Test and release Android → Run workflow. Select main and enable the publish checkbox. The workflow increments the highest vM.nn release tag, tests the project and verifies the APK version and signing certificate. It then publishes the APK, signature report, matching source, notices and checksums. Check the signing certificate fingerprint against the local record.

The first new release after 1.00 is 1.01 (Android version code 101). The 1.00 key was temporary. Back up anything you need before removing 1.00. Later versions using the same signing key and application ID can update in place.

To reproduce a later version number when building locally, set OR_VERSION_NAME to the tag without the v and OR_VERSION_CODE to the integer formed by removing the dot, for example 1.02 and 102.
