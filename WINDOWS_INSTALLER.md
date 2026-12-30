# Optional Windows installer (Phase 8)

The Windows x64 edition remains available as a portable ZIP. The optional
Setup EXE installs the **same tested application payload** into
`%LOCALAPPDATA%\Programs\OpenReflection` by default and creates an
OpenReflection shortcut in the current user's Start menu. No administrator
rights are required. Installed programs includes an uninstall entry.

Close OpenReflection before upgrading. Running a newer numbered installer
uses the same application ID and previous installation path. Uninstall
removes installer-managed files and the shortcut, not the separate workspace
in `%LOCALAPPDATA%\OpenReflection`. Back up the workspace before major
upgrades, and use the existing backup and restore workflow for transfers.
The portable ZIP is still an independent choice.

Windows packages are unsigned. Verify the SHA-256 in the numbered release
before running either package. Routine pull request and main-branch CI
builds do not upload downloadable installers or ZIPs; deliberate numbered
releases alone publish them.

## Build and verify

With Flutter, JDK 17, Python 3.11+ and Visual Studio configured as described
in [Windows build instructions](docs/windows.md), and Inno Setup 6.3+:

```powershell
python scripts/build_windows.py --version 2.00.0
python scripts/build_windows_installer.py --version 2.00
```

The second command uses the existing Release directory, not a separately
compiled app. It requires the complete x64 payload, including bundled Java
runtime, notices and assets. It generates a temporary Inno Setup script
and outputs `OpenReflection-Windows-x64-Setup.exe`. Neither the compiler
nor generated installer is stored in source control.

Windows CI also invokes `--verify-install` on its disposable runner. The
test installs and reinstalls the exact executable, compares every installed
file's SHA-256 against the portable source, verifies the current user's
shortcut and uninstall registration, runs the installed backend's headless
smoke check, and proves uninstallation preserves a workspace marker.
It refuses to operate over an existing installation. Interactive wizard,
SmartScreen, and physical Windows 10/11 validation remain outstanding.

Installer technology: [Inno Setup](https://jrsoftware.org/isinfo.php),
by Jordan Russell and Martijn Laan, used without modifications as a
build-time tool.

The installer advertises OpenReflection as an optional Open with choice for
PNG, JPEG, BMP, GIF, .orlook and .orlut through distinct per-user image,
look and LUT ProgIDs and OpenWithProgids entries.
It never edits the default handler or Explorer UserChoice. The CI install
check verifies the quoted open command, all supported extensions, unchanged
existing file defaults and removal of OpenReflection’s own entries.

The Start menu shortcut and all three registered file types share the runner's
AppUserModelID for the OS-managed taskbar Recent Jump List. CI verifies the
shortcut property and registered IDs; Windows controls Recent visibility.


## Verification evidence

[Windows CI run 52628103021](https://github.com/Cinnamoni/OpenReflection/actions/runs/52628103021)
tested the PR #631 head with installer version 3.67. The Windows build job
completed the silent install/reinstall/uninstall smoke test, including payload
hashes, shortcut and registration checks and workspace marker preservation.

For an interactive release check on physical Windows 10 and 11:

- Install to the default location and launch from the Start menu. Verify
  file-picker foreground focus and the application icon at different DPI scales.
- Reinstall over the previous release with a backed-up test workspace; verify
  projects, favourites and settings remain accessible.
- Uninstall and confirm the workspace remains usable by the portable ZIP.
- Check the unsigned-package SmartScreen experience and compare release hashes.

The CI test uses a disposable runner and silent installation. These manual
checks remain outstanding.

## Private releases on Windows

In **Settings → Software updates → Read-only GitHub access**, choose **Set up private release access**.
Create a [fine-grained GitHub token](https://github.com/settings/personal-access-tokens/new)
restricted to Cinnamoni/OpenReflection with read-only Contents permission and an expiration date.
Paste it into the masked field and save. Saving triggers a check unless an installer is already pending.

The generic Windows Credential Manager entry is shared by installed and portable copies
running under the same Windows user on this computer. It stays outside the workspace.
Use **Replace GitHub token** to rotate it or **Remove GitHub access** to delete the local
entry. Revoke it separately in GitHub. Removing access does not cancel an already scheduled
installation. Turn off automatic updates to cancel it.

Installed builds can check and download privately. Portable copies still update manually.
Browser downloads require a separate GitHub sign-in. For older versions, first download the
current Windows build from [Releases](https://github.com/Cinnamoni/OpenReflection/releases)
while signed in.
