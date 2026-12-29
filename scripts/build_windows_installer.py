# SPDX-License-Identifier: GPL-3.0-only
"""Build an optional per-user Windows installer from the tested portable bundle.

Inno Setup is a build-time tool, not an application dependency. The installer
and the portable ZIP are built from exactly the same release directory.
"""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
BUNDLE = ROOT / 'build/windows/x64/runner/Release'
OUTPUT = ROOT / 'OpenReflection-Windows-x64-Setup.exe'
APP_ID = 'OpenReflection.Windows.x64'
REQUIRED = (
    'OpenReflection.exe', 'flutter_windows.dll', 'data/icudtl.dat',
    'data/flutter_assets', 'backend/openreflection-desktop.jar',
    'backend/json.jar', 'backend/runtime/bin/java.exe',
    'LICENSE', 'NOTICE.md', 'THIRD_PARTY.txt', 'Windows.md',
)


def compiler():
    candidates = [shutil.which('ISCC.exe')]
    for variable in ('ProgramFiles(x86)', 'ProgramFiles'):
        if os.environ.get(variable):
            candidates.append(Path(os.environ[variable]) / 'Inno Setup 6/ISCC.exe')
    for candidate in candidates:
        if candidate and Path(candidate).is_file():
            return Path(candidate)
    raise SystemExit('Inno Setup 6.3+ is required (ISCC.exe on PATH or standard install).')


def inventory(bundle):
    for name in REQUIRED:
        if not (bundle / name).exists():
            raise SystemExit(f'Incomplete Windows bundle: {name}')
    files = {}
    for path in sorted(bundle.rglob('*')):
        # Do not follow an unexpected junction/symlink into user files.
        if path.is_symlink() or (getattr(path, 'is_junction', lambda: False)()):
            raise SystemExit(f'Unexpected link in Windows bundle: {path}')
        if path.is_file():
            with path.open('rb') as file:
                files[path.relative_to(bundle)] = hashlib.file_digest(file, 'sha256').hexdigest()
    if not files:
        raise SystemExit('Empty Windows bundle')
    return files


def safe_path(path):
    value = str(path.resolve())
    # These strings are literal Inno Setup source, not a command line.
    # Reject metacharacters instead of accidentally interpreting constants.
    if any(c in value for c in '"{}\r\n'):
        raise SystemExit('Unsupported character in installer build path')
    return value


def setup_script(bundle, output, version):
    if not re.fullmatch(r'[0-9]{1,5}\.[0-9]{2}', version) or int(version.split('.')[0]) > 65535:
        raise SystemExit('Expected a numbered release version, e.g. 2.73')
    source, target = safe_path(bundle), safe_path(output)
    return f"""[Setup]
AppId={APP_ID}
AppName=OpenReflection
AppVersion={version}
AppPublisher=OpenReflection contributors
AppPublisherURL=https://github.com/Cinnamoni/OpenReflection
DefaultDirName={{localappdata}}\\Programs\\OpenReflection
DefaultGroupName=OpenReflection
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0
UninstallDisplayName=OpenReflection
UninstallDisplayIcon={{app}}\\OpenReflection.exe
OutputDir={target}
OutputBaseFilename=OpenReflection-Windows-x64-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no
VersionInfoVersion={version}.0.0
[Files]
Source: "{source}\\*"; DestDir: "{{app}}"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{{userprograms}}\\OpenReflection\\OpenReflection"; Filename: "{{app}}\\OpenReflection.exe"; WorkingDir: "{{app}}"
"""


def build(version):
    inventory(BUNDLE)
    with tempfile.TemporaryDirectory(prefix='openreflection-installer-') as raw:
        temporary = Path(raw)
        iss = temporary / 'OpenReflection.iss'
        # UTF-8 BOM also preserves non-ASCII Windows username paths.
        iss.write_text(setup_script(BUNDLE, temporary, version), encoding='utf-8-sig')
        subprocess.run([str(compiler()), str(iss)], check=True, timeout=600)
        result = temporary / OUTPUT.name
        if not result.is_file() or result.stat().st_size < 1024:
            raise SystemExit('Installer compiler did not produce an executable')
        shutil.copy2(result, OUTPUT)
    print(f'Optional installer: {OUTPUT.name}')


def shortcut_path():
    # Resolve the actual per-user Programs shell folder, including redirection.
    programs = subprocess.check_output([
        'powershell.exe', '-NoProfile', '-NonInteractive', '-Command',
        "[Environment]::GetFolderPath('Programs')",
    ], text=True).strip()
    if not programs or not Path(programs).is_absolute():
        raise RuntimeError('Cannot resolve the current user Start menu')
    return Path(programs) / 'OpenReflection/OpenReflection.lnk'


def has_registration():
    import winreg
    key = r'Software\Microsoft\Windows\CurrentVersion\Uninstall' + '\\' + APP_ID + '_is1'
    for registry in (winreg.HKEY_CURRENT_USER, winreg.HKEY_LOCAL_MACHINE):
        for access in (winreg.KEY_WOW64_64KEY, winreg.KEY_WOW64_32KEY):
            try:
                with winreg.OpenKey(registry, key, 0, winreg.KEY_READ | access):
                    return True
            except FileNotFoundError:
                pass
    return False


def verify_install():
    """Run only in a fresh CI runner; never uninstall an existing user app."""
    if os.environ.get('GITHUB_ACTIONS') != 'true':
        raise SystemExit('Installation smoke test is reserved for a disposable CI runner.')
    link = shortcut_path()
    if link.exists() or has_registration():
        raise SystemExit('Refusing installer smoke test over an existing installation')
    expected = inventory(BUNDLE)
    with tempfile.TemporaryDirectory(prefix='openreflection-install-test-') as raw:
        scratch = Path(raw)
        installed = scratch / 'application with spaces'
        # The application workspace is intentionally outside the install root.
        # A unique marker in the real per-user workspace proves preservation.
        workspace = Path(os.environ['LOCALAPPDATA']) / 'OpenReflection'
        workspace.mkdir(exist_ok=True)
        probe_dir = Path(tempfile.mkdtemp(prefix='installer-preserve-', dir=workspace))
        probe = probe_dir / 'project.txt'
        probe.write_bytes(b'workspace remains untouched')
        def run_setup():
            subprocess.run([str(OUTPUT), '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART',
                            '/SP-', f'/DIR={installed}', f'/LOG={scratch / "setup.log"}'],
                           check=True, timeout=180)
            if not has_registration() or not link.is_file():
                raise RuntimeError('Per-user install registration or Start menu entry missing')
            for name, sha in expected.items():
                with (installed / name).open('rb') as file:
                    if hashlib.file_digest(file, 'sha256').hexdigest() != sha:
                        raise RuntimeError(f'Installed bytes differ: {name}')
            if probe.read_bytes() != b'workspace remains untouched':
                raise RuntimeError('Installation altered workspace data')
            env = {**os.environ, 'OR_INSTALL_TEST_SHORTCUT': str(link)}
            info = subprocess.check_output([
                'powershell.exe', '-NoProfile', '-NonInteractive', '-Command',
                '$s=(New-Object -ComObject WScript.Shell).CreateShortcut($env:OR_INSTALL_TEST_SHORTCUT);'
                '$s.TargetPath; $s.WorkingDirectory',
            ], text=True, env=env).splitlines()
            if (len(info) != 2 or not Path(info[0]).is_file() or not Path(info[1]).is_dir()
                    or not Path(info[0]).samefile(installed / 'OpenReflection.exe')
                    or not Path(info[1]).samefile(installed)):
                raise RuntimeError(f'Invalid Start menu shortcut: {info}')
        try:
            run_setup()
            run_setup()  # Same AppId supports a normal in-place reinstall.
            runtime = installed / 'backend/runtime/bin/java.exe'
            cp = os.pathsep.join(str(installed / 'backend' / f)
                                 for f in ('openreflection-desktop.jar', 'json.jar'))
            (scratch / 'workspace-smoke').mkdir()
            subprocess.run([str(runtime), '-Djava.awt.headless=true', '-cp', cp,
                            'org.openreflection.handoff.DesktopHost', '--self-test',
                            str(scratch / 'workspace-smoke')], check=True, timeout=120)
        finally:
            # Clean up only this test installation; never recursively erase
            # the application workspace or unrelated Start menu shortcuts.
            uninstallers = list(installed.glob('unins*.exe'))
            if len(uninstallers) == 1:
                subprocess.run([str(uninstallers[0]), '/VERYSILENT', '/SUPPRESSMSGBOXES',
                                '/NORESTART', f'/LOG={scratch / "uninstall.log"}'],
                               check=True, timeout=180)
                for _ in range(300):
                    if (not link.exists() and not has_registration()
                            and not any((installed / name).exists() for name in expected)):
                        # Inno's temporary uninstaller may outlive its launcher.
                        # Deleting the log confirms it has released the file.
                        try:
                            (scratch / 'uninstall.log').unlink(missing_ok=True)
                        except PermissionError:
                            pass
                        else:
                            break
                    time.sleep(.1)
                else:
                    raise RuntimeError('Timed out waiting for uninstaller cleanup')
            survived = probe.is_file() and probe.read_bytes() == b'workspace remains untouched'
            if probe.exists():
                probe.unlink()
            if probe_dir.exists():
                probe_dir.rmdir()
            if not survived:
                raise RuntimeError('Uninstallation altered workspace data')
            if link.exists() or has_registration() or any((installed / name).exists() for name in expected):
                raise RuntimeError('Uninstaller left application files, registration or shortcut')
    print('Verified installed payload, reinstall, Start menu, bundled backend and workspace preservation.')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--version', required=True)
    parser.add_argument('--verify-install', action='store_true')
    args = parser.parse_args()
    if sys.platform != 'win32':
        raise SystemExit('Run the installer build on Windows x64.')
    build(args.version)
    if args.verify_install:
        verify_install()


if __name__ == '__main__':
    main()
