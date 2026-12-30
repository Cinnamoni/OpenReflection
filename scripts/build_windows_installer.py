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
import windows_bundle as packaging

ROOT = Path(__file__).resolve().parents[1]
BUNDLE = ROOT / 'build/windows/x64/runner/Release'
OUTPUT = ROOT / 'OpenReflection-Windows-x64-Setup.exe'
APP_ID = 'OpenReflection.Windows.x64'
APP_USER_MODEL_ID = 'OpenReflection.Windows'
OPEN_WITH_PROGID = 'OpenReflection.Image'
PHOTO_EXTENSIONS = ('.png', '.jpg', '.jpeg', '.bmp', '.gif')
ASSOCIATIONS = (
    (OPEN_WITH_PROGID, 'OpenReflection', PHOTO_EXTENSIONS),
    ('OpenReflection.Look', 'OpenReflection look', ('.orlook',)),
    ('OpenReflection.Lut', 'OpenReflection LUT', ('.orlut',)),
)
ASSOCIATED_EXTENSIONS = tuple(ext for _, _, extensions in ASSOCIATIONS for ext in extensions)
def compiler():
    candidates = [shutil.which('ISCC.exe')]
    for variable in ('ProgramFiles(x86)', 'ProgramFiles'):
        if os.environ.get(variable):
            candidates.append(Path(os.environ[variable]) / 'Inno Setup 6/ISCC.exe')
    for candidate in candidates:
        if candidate and Path(candidate).is_file():
            return Path(candidate)
    raise SystemExit('Inno Setup 6.3+ is required (ISCC.exe on PATH or standard install).')


def safe_path(path):
    value = str(path.resolve())
    # These strings are literal Inno Setup source, not a command line.
    # Reject metacharacters instead of accidentally interpreting constants.
    if any(c in value for c in '"{}\r\n'):
        raise SystemExit('Unsupported character in installer build path')
    return value


def setup_script(bundle, output, version):
    packaging.validate_version(version, installer=True)
    source, target = safe_path(bundle), safe_path(output)
    return f"""[Setup]
SetupIconFile=OpenReflection.ico
SetupMutex=Local\\OpenReflection.Installing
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
ChangesAssociations=yes
RestartApplications=no
VersionInfoVersion={version}.0.0
[Files]
Source: "{source}\\*"; DestDir: "{{app}}"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{{userprograms}}\\OpenReflection\\OpenReflection"; Filename: "{{app}}\\OpenReflection.exe"; WorkingDir: "{{app}}"; AppUserModelID: "{APP_USER_MODEL_ID}"
[Registry]
Root: HKCU; Subkey: "Software\\OpenReflection\\Installation"; ValueType: string; ValueName: "Executable"; ValueData: "{{app}}\\OpenReflection.exe"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\\OpenReflection\\Installation"; ValueType: string; ValueName: "Version"; ValueData: "{version}"
; Advertise alternative handlers. Never modify extension defaults or UserChoice.
""" + ''.join(association_entries(progid, description, extensions)
              for progid, description, extensions in ASSOCIATIONS) + update_guard(version)


def update_guard(version):
    major, minor = map(int, version.split('.'))
    return rf"""
[Code]
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Previous, Exe, Disabled: String;
  I, Dot, Major, Minor: Integer;
begin
  Result := '';
  if ExpandConstant('{{param:ORUPDATE|0}}') <> '1' then exit;
  Result := 'Close OpenReflection and try the update again.';
  for I := 1 to 100 do begin
    if not CheckForMutexes('Local\OpenReflection.Installed') then break;
    Sleep(100);
  end;
  if CheckForMutexes('Local\OpenReflection.Installed') then exit;
  {{ A different installed session might have disabled updates while Setup waited. }}
  Disabled := ExpandConstant('{{localappdata}}\OpenReflection\Updates\disabled');
  if FileExists(Disabled) or DirExists(Disabled) then begin
    Result := 'Automatic updates are disabled.';
    exit;
  end;
  if not RegQueryStringValue(HKCU, 'Software\OpenReflection\Installation', 'Executable', Exe) then exit;
  if CompareText(Exe, ExpandConstant('{{app}}\OpenReflection.exe')) <> 0 then exit;
  if not FileExists(Exe) then exit;
  if not RegQueryStringValue(HKCU, 'Software\OpenReflection\Installation', 'Version', Previous) then exit;
  Dot := Pos('.', Previous);
  if Dot < 2 then exit;
  Major := StrToIntDef(Copy(Previous, 1, Dot - 1), -1);
  Minor := StrToIntDef(Copy(Previous, Dot + 1, Length(Previous)), -1);
  if (Major < 0) or (Minor < 0) or (Major > {major}) then exit;
  if (Major = {major}) and (Minor >= {minor}) then exit;
  Result := '';
end;
"""


def association_entries(progid, description, extensions):
    return (
        f'Root: HKCU; Subkey: "Software\\Classes\\{progid}"; ValueType: string; ValueData: "{description}"; Flags: uninsdeletekey\n'
        f'Root: HKCU; Subkey: "Software\\Classes\\{progid}"; ValueType: string; ValueName: "AllowSilentDefaultTakeOver"; ValueData: ""\n'
        f'Root: HKCU; Subkey: "Software\\Classes\\{progid}"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "{APP_USER_MODEL_ID}"\n'
        f'Root: HKCU; Subkey: "Software\\Classes\\{progid}\\DefaultIcon"; ValueType: string; ValueData: "{{app}}\\OpenReflection.exe,0"\n'
        f'Root: HKCU; Subkey: "Software\\Classes\\{progid}\\shell\\open\\command"; '
        'ValueType: string; ValueData: """{app}\\OpenReflection.exe"" ""%1"""\n'
        + ''.join(
            f'Root: HKCU; Subkey: "Software\\Classes\\{extension}\\OpenWithProgids"; '
            f'ValueType: string; ValueName: "{progid}"; ValueData: ""; Flags: uninsdeletevalue\n'
            for extension in extensions)
    )


def build(version, *, verify=False, portable=None):
    packaging.validate_version(version, installer=True)
    command = compiler()
    expected = packaging.inventory(BUNDLE)
    if portable is None:
        packaging.verify_archive(ROOT/packaging.ARCHIVE, expected)
    with tempfile.TemporaryDirectory(prefix='openreflection-installer-', dir=OUTPUT.parent) as raw:
        temporary = Path(raw)
        subprocess.run(packaging.icon_command(ROOT, temporary/'OpenReflection.ico'),
                       check=True, timeout=60)
        iss = temporary / 'OpenReflection.iss'
        # UTF-8 BOM also preserves non-ASCII Windows username paths.
        iss.write_text(setup_script(BUNDLE, temporary, version), encoding='utf-8-sig')
        subprocess.run([str(command), str(iss)], check=True, timeout=600)
        result = temporary / OUTPUT.name
        if not result.is_file() or result.stat().st_size < 1024:
            raise SystemExit('Installer compiler did not produce an executable')
        if portable is not None:
            # Never accept a previous ZIP when the current smoke or archive failed.
            portable.result()
            packaging.verify_archive(ROOT/packaging.ARCHIVE, expected)
        if packaging.inventory(BUNDLE) != expected:
            raise SystemExit('Windows bundle changed during installer compilation')
        if verify:
            verify_install(result, expected)
        result.replace(OUTPUT)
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


def registry_value(root, key, name=''):
    import winreg
    try:
        with winreg.OpenKey(root, key, 0, winreg.KEY_READ | winreg.KEY_WOW64_64KEY) as handle:
            return winreg.QueryValueEx(handle, name)
    except FileNotFoundError:
        return None


def open_with_registered():
    import winreg
    root = winreg.HKEY_CURRENT_USER
    for progid, _, extensions in ASSOCIATIONS:
        if registry_value(root, rf'Software\Classes\{progid}') is not None:
            return True
        if any(registry_value(root, rf'Software\Classes\{ext}\OpenWithProgids', progid) is not None
               for ext in extensions):
            return True
    return False


def association_defaults():
    import winreg
    root = winreg.HKEY_CURRENT_USER
    # Compare both registered defaults and Explorer's user choice, without
    # modifying them or the choices of any other installed application.
    return [
        (registry_value(root, rf'Software\Classes\{ext}'),
         registry_value(root, rf'Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\{ext}\UserChoice', 'ProgId'),
         registry_value(root, rf'Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\{ext}\UserChoice', 'Hash'))
        for ext in ASSOCIATED_EXTENSIONS
    ]


def verify_open_with(installed):
    import winreg
    root = winreg.HKEY_CURRENT_USER
    for progid, description, extensions in ASSOCIATIONS:
        if registry_value(root, rf'Software\Classes\{progid}') != (description, winreg.REG_SZ):
            raise RuntimeError(f'Missing file type description: {progid}')
        if registry_value(root, rf'Software\Classes\{progid}', 'AppUserModelID') != (APP_USER_MODEL_ID, winreg.REG_SZ):
            raise RuntimeError(f'Inconsistent Jump List app ID: {progid}')
        command = registry_value(root, rf'Software\Classes\{progid}\shell\open\command')
        match = re.fullmatch(r'"([^"]+)" "%1"', command[0]) if command and command[1] == winreg.REG_SZ else None
        if not match or not Path(match.group(1)).is_file() or not Path(match.group(1)).samefile(installed / "OpenReflection.exe"):
            raise RuntimeError(f'Unexpected Open With command: {progid}: {command}')
        for extension in extensions:
            value = registry_value(root, rf'Software\Classes\{extension}\OpenWithProgids', progid)
            if value != ('', winreg.REG_SZ):
                raise RuntimeError(f'Missing Open With association: {extension}')


def verify_exit_handoff(candidate, installed, updates, expected):
    """Use only the fresh CI installation created by verify_install."""
    import _winapi
    import winreg
    harness = ROOT / 'build/windows/x64/openreflection-tests/Release/openreflection_update_test.exe'
    exe = installed / 'OpenReflection.exe'
    with candidate.open('rb') as stream:
        digest = hashlib.file_digest(stream, 'sha256').hexdigest()
    updates.mkdir(exist_ok=False)
    staged = updates / (digest + '.exe')
    try:
        shutil.copyfile(candidate, staged)
        # Exercise the actual verification, process creation and mutex handoff
        # from the registered path, including a non-default folder with spaces.
        shutil.copyfile(harness, exe)
        pid = int(subprocess.check_output([str(exe), '--verify-exit', digest],
                                          text=True, timeout=60).strip())
        handle = _winapi.OpenProcess(0x00100000 | 0x1000, False, pid)
        try:
            if _winapi.WaitForSingleObject(handle, 180000) != 0:
                raise RuntimeError('Timed out waiting for exit update')
            code = _winapi.GetExitCodeProcess(handle)
            if code:
                raise RuntimeError(f'Exit update returned {code}')
        finally:
            _winapi.CloseHandle(handle)
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r'Software\OpenReflection\Installation',
                            0, winreg.KEY_QUERY_VALUE | winreg.KEY_WOW64_64KEY) as key:
            if winreg.QueryValueEx(key, 'Version')[0] == '0.00':
                raise RuntimeError('Exit installer did not upgrade the registered version')
        with exe.open('rb') as stream:
            if hashlib.file_digest(stream, 'sha256').hexdigest() != expected[Path('OpenReflection.exe')]:
                raise RuntimeError('Exit installer did not restore the release executable')
        print('Verified cached installer handoff, exit and in-place upgrade', flush=True)
    finally:
        staged.unlink(missing_ok=True)
        updates.rmdir()


def verify_install(candidate, expected):
    """Run only in a fresh CI runner; never uninstall an existing user app."""
    if os.environ.get('GITHUB_ACTIONS') != 'true':
        raise SystemExit('Installation smoke test is reserved for a disposable CI runner.')
    link = shortcut_path()
    if link.exists() or has_registration() or open_with_registered():
        raise SystemExit('Refusing installer smoke test over an existing installation')
    defaults = association_defaults()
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
        def run_setup(*extra):
            subprocess.run([str(candidate), '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART',
                            '/SP-', *extra, f'/DIR={installed}', f'/LOG={scratch / "setup.log"}'],
                           check=True, timeout=180)
            if not has_registration() or not link.is_file():
                raise RuntimeError('Per-user install registration or Start menu entry missing')
            for name, sha in expected.items():
                with (installed / name).open('rb') as file:
                    if hashlib.file_digest(file, 'sha256').hexdigest() != sha:
                        raise RuntimeError(f'Installed bytes differ: {name}')
            verify_open_with(installed)
            if association_defaults() != defaults:
                raise RuntimeError('Installer changed existing file defaults')
            if probe.read_bytes() != b'workspace remains untouched':
                raise RuntimeError('Installation altered workspace data')
            env = {**os.environ, 'OR_INSTALL_TEST_SHORTCUT': str(link)}
            info = subprocess.check_output([
                'powershell.exe', '-NoProfile', '-NonInteractive', '-Command',
                '$s=(New-Object -ComObject WScript.Shell).CreateShortcut($env:OR_INSTALL_TEST_SHORTCUT);'
                '$s.TargetPath; $s.WorkingDirectory;'
                '$file=Get-Item -LiteralPath $env:OR_INSTALL_TEST_SHORTCUT;'
                '$shell=New-Object -ComObject Shell.Application;'
                '$folder=$shell.NameSpace($file.DirectoryName);'
                '$folder.ParseName($file.Name).ExtendedProperty("System.AppUserModel.ID")',
            ], text=True, env=env).splitlines()
            if (len(info) != 3 or info[2] != APP_USER_MODEL_ID or not Path(info[0]).is_file() or not Path(info[1]).is_dir()
                    or not Path(info[0]).samefile(installed / 'OpenReflection.exe')
                    or not Path(info[1]).samefile(installed)):
                raise RuntimeError(f'Invalid Start menu shortcut: {info}')
        try:
            run_setup()
            # Exercise the unattended upgrade guard on the disposable install.
            import winreg
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r'Software\OpenReflection\Installation',
                                0, winreg.KEY_SET_VALUE | winreg.KEY_WOW64_64KEY) as key:
                winreg.SetValueEx(key, 'Version', 0, winreg.REG_SZ, '0.00')
            # Only create a marker in an entirely new updates directory.
            # Never change a user's existing automatic-update preference.
            updates = workspace / 'Updates'
            if not updates.exists():
                updates.mkdir()
                marker = updates / 'disabled'
                created_marker = False
                try:
                    with marker.open('xb') as flag:
                        created_marker = True
                        flag.write(b'off')
                    blocked = subprocess.run([
                        str(candidate), '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART',
                        '/SP-', '/ORUPDATE=1', '/NOCLOSEAPPLICATIONS', f'/DIR={installed}',
                        f'/LOG={scratch / "opt-out.log"}'], timeout=180)
                    if blocked.returncode == 0:
                        raise RuntimeError('Automatic installer ignored persisted opt-out')
                    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r'Software\OpenReflection\Installation',
                                        0, winreg.KEY_QUERY_VALUE | winreg.KEY_WOW64_64KEY) as key:
                        if winreg.QueryValueEx(key, 'Version')[0] != '0.00':
                            raise RuntimeError('Blocked automatic install modified the registered version')
                    print('Automatic installer respected persisted opt-out', flush=True)
                finally:
                    if created_marker:
                        marker.unlink(missing_ok=True)
                    updates.rmdir()
            if not updates.exists():
                verify_exit_handoff(candidate, installed, updates, expected)
                # Reset only our disposable version for the original direct upgrade test.
                with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r'Software\OpenReflection\Installation',
                                    0, winreg.KEY_SET_VALUE | winreg.KEY_WOW64_64KEY) as key:
                    winreg.SetValueEx(key, 'Version', 0, winreg.REG_SZ, '0.00')
            if not (updates / 'disabled').exists():
                run_setup('/ORUPDATE=1', '/NOCLOSEAPPLICATIONS')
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
                    if (not link.exists() and not has_registration() and not open_with_registered()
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
            if link.exists() or has_registration() or open_with_registered() or any((installed / name).exists() for name in expected):
                raise RuntimeError('Uninstaller left application files, registration or shortcut')
    if association_defaults() != defaults:
        raise RuntimeError('Uninstallation changed existing file defaults')
    print('Verified installed payload, reinstall, Start menu, Open With, bundled backend and workspace preservation.')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--version', required=True)
    parser.add_argument('--verify-install', action='store_true')
    args = parser.parse_args()
    if sys.platform != 'win32':
        raise SystemExit('Run the installer build on Windows x64.')
    build(args.version, verify=args.verify_install)


if __name__ == '__main__':
    main()
