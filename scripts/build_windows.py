# SPDX-License-Identifier: GPL-3.0-only
"""Build portable OpenReflection x64 using the pinned Flutter SDK and JDK 17.

The standard Flutter runner is generated from the installed SDK instead of
maintaining a fork of its C++ shell. All Dart UI remains in lib/.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys
import tempfile
import time
import windows_bundle as packaging

ROOT = Path(__file__).resolve().parents[1]

def run(*args, timeout=None):
    subprocess.run([str(arg) for arg in args], cwd=ROOT, check=True, timeout=timeout)

def flutter(*args):
    run('cmd.exe', '/d', '/c', 'flutter', *args)


def install_file_dialog(windows):
    """Add native file dialogs and the owned detached proof window to the SDK runner."""
    runner=windows/'runner'
    # Windows supplies the actual Snap Layout UI from the native maximize
    # button. Fail closed if a future SDK template removes overlapped chrome.
    if 'WS_OVERLAPPEDWINDOW' not in (runner/'win32_window.cpp').read_text(encoding='utf-8'):
        raise ValueError('Windows runner no longer has native resizable window chrome')
    def replace(path, old, new):
        text=path.read_text(encoding='utf-8')
        if text.count(old)!=1:
            raise ValueError(f'Unexpected Flutter runner template: {path.name}: {old}')
        path.write_text(text.replace(old,new),encoding='utf-8')
    for name in ('openreflection_ble.cpp','openreflection_update.h','openreflection_update_test.cpp','openreflection_file_dialog.h','openreflection_file_dialog.cpp',
                 'openreflection_preview_window.h','openreflection_preview_window.cpp',
                 'openreflection_placement.h','openreflection_placement_test.cpp',
                 'openreflection_preview_geometry.h','openreflection_preview_geometry_test.cpp',
                 'openreflection_recent_files.h','openreflection_recent_files_test.cpp',
                 'openreflection_export_drag.h','openreflection_export_drag_test.cpp',
                 'openreflection_notifications.h','openreflection_notifications_test.cpp'):
        shutil.copy2(ROOT/'desktop/windows'/name,runner/name)
    replace(runner/'main.cpp','#include <windows.h>',
            '#include <windows.h>\n#include <shobjidl.h>\n#include "openreflection_recent_files.h"\n#include "openreflection_update.h"')
    replace(runner/'main.cpp','flutter::DartProject project(L"data");',
            '::SetCurrentProcessExplicitAppUserModelID(kOpenReflectionAppId);\n'
            '  if (or_update::SetupRunning()) return EXIT_SUCCESS;\n'
            '  or_update::Session::Current();\n  flutter::DartProject project(L"data");')
    replace(runner/'flutter_window.h','#include <memory>',
            '#include <memory>\n#include "openreflection_update.h"\n#include "openreflection_file_dialog.h"\n'
            '#include "openreflection_preview_window.h"')
    replace(runner/'flutter_window.h','std::unique_ptr<flutter::FlutterViewController> flutter_controller_;',
            'std::unique_ptr<flutter::FlutterViewController> flutter_controller_;\n'
            '  std::unique_ptr<FileDialogChannel> file_dialog_channel_;\n'
            '  std::unique_ptr<PreviewWindowChannel> preview_window_channel_;')
    replace(runner/'flutter_window.cpp','RegisterPlugins(flutter_controller_->engine());',
            'RegisterPlugins(flutter_controller_->engine());\n'
            '  file_dialog_channel_ = RegisterOpenReflectionFileDialogs(\n'
            '      flutter_controller_->engine()->messenger(), GetHandle());\n'
            '  preview_window_channel_ = RegisterOpenReflectionPreviewWindow(\n'
            '      flutter_controller_->engine()->messenger(), GetHandle());')
    replace(runner/'flutter_window.cpp','void FlutterWindow::OnDestroy() {',
            'void FlutterWindow::OnDestroy() {\n'
            '  if (preview_window_channel_) {\n'
            '    CloseOpenReflectionPreviewWindow(GetHandle());\n'
            '    preview_window_channel_->SetMethodCallHandler(nullptr);\n'
            '    preview_window_channel_.reset();\n'
            '  }\n'
            '  if (file_dialog_channel_) {\n'
            '    or_update::Session::Current().LaunchOnExit();\n'
            '    StopOpenReflectionDrops(GetHandle());\n'
            '    ForgetOpenReflectionFullscreen(GetHandle());\n'
            '    file_dialog_channel_->SetMethodCallHandler(nullptr);\n'
            '    file_dialog_channel_.reset();\n'
            '  }')
    replace(runner/'flutter_window.cpp','this->Show();',
            'if (!RestoreOpenReflectionWindowPlacement(GetHandle())) this->Show();')
    replace(runner/'flutter_window.cpp','  // Give Flutter, including plugins',
            '  if (HandleOpenReflectionFullscreenMessage(hwnd, message)) return 0;\n'
            '  // Invalidate the accent in Dart, even while this window stays active.\n'
            '  if (message == WM_DWMCOLORIZATIONCOLORCHANGED && file_dialog_channel_) {\n'
            '    file_dialog_channel_->InvokeMethod("systemAccentChanged", nullptr);\n'
            '  }\n'
            '  if (message == WM_SETTINGCHANGE && file_dialog_channel_) {\n'
            '    file_dialog_channel_->InvokeMethod("systemAnimationsChanged", nullptr);\n'
            '  }\n'
            '  if (message == WM_DROPFILES && file_dialog_channel_) {\n'
            '    HandleOpenReflectionDrop(file_dialog_channel_.get(), wparam);\n'
            '    return 0;\n'
            '  }\n'
            '  if (message == WM_CLOSE || message == WM_EXITSIZEMOVE ||\n'
            '      (message == WM_ENDSESSION && wparam)) {\n'
            '    SaveOpenReflectionWindowPlacement(hwnd);\n'
            '  }\n'
            '  // Give Flutter, including plugins')
    with (runner/'CMakeLists.txt').open('a',encoding='utf-8') as cmake:
        cmake.write('\n# OpenReflection native Windows services\n'
                    'if(MSVC)\n'
                    '  target_compile_options(${BINARY_NAME} PRIVATE "$<$<COMPILE_LANGUAGE:CXX>:/MP2>")\n'
                    'endif()\n'
                    'target_sources(${BINARY_NAME} PRIVATE "openreflection_file_dialog.cpp" "openreflection_preview_window.cpp")\n'
                    'target_link_libraries(${BINARY_NAME} PRIVATE ole32 shell32 uuid advapi32 dwmapi windowscodecs gdi32 propsys shcore runtimeobject)\n'
                    'add_executable(openreflection_ble "openreflection_ble.cpp")\n'
                    'target_compile_features(openreflection_ble PRIVATE cxx_std_17)\n'
                    'target_link_libraries(openreflection_ble PRIVATE windowsapp)\n'
                    'add_dependencies(${BINARY_NAME} openreflection_ble)\n'
                    'set_target_properties(openreflection_ble PROPERTIES RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_BINARY_DIR}/Release/backend")\n'
                    'add_executable(openreflection_placement_test "openreflection_placement_test.cpp")\n'
                    'target_compile_features(openreflection_placement_test PRIVATE cxx_std_17)\n'
                    'set_target_properties(openreflection_placement_test PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/openreflection-tests")\n'
                    'add_custom_command(TARGET openreflection_placement_test POST_BUILD COMMAND $<TARGET_FILE:openreflection_placement_test> VERBATIM)\n'
                    'add_dependencies(${BINARY_NAME} openreflection_placement_test)\n'
                    'add_executable(openreflection_preview_geometry_test "openreflection_preview_geometry_test.cpp")\n'
                    'target_compile_features(openreflection_preview_geometry_test PRIVATE cxx_std_17)\n'
                    'set_target_properties(openreflection_preview_geometry_test PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/openreflection-tests")\n'
                    'add_custom_command(TARGET openreflection_preview_geometry_test POST_BUILD COMMAND $<TARGET_FILE:openreflection_preview_geometry_test> VERBATIM)\n'
                    'add_dependencies(${BINARY_NAME} openreflection_preview_geometry_test)\n'
                    'add_executable(openreflection_recent_files_test "openreflection_recent_files_test.cpp")\n'
                    'target_compile_features(openreflection_recent_files_test PRIVATE cxx_std_17)\n'
                    'set_target_properties(openreflection_recent_files_test PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/openreflection-tests")\n'
                    'add_custom_command(TARGET openreflection_recent_files_test POST_BUILD COMMAND $<TARGET_FILE:openreflection_recent_files_test> VERBATIM)\n'
                    'add_dependencies(${BINARY_NAME} openreflection_recent_files_test)\n'
                    'add_executable(openreflection_export_drag_test "openreflection_export_drag_test.cpp")\n'
                    'target_compile_features(openreflection_export_drag_test PRIVATE cxx_std_17)\n'
                    'target_link_libraries(openreflection_export_drag_test PRIVATE ole32 shell32 uuid)\n'
                    'set_target_properties(openreflection_export_drag_test PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/openreflection-tests")\n'
                    'add_custom_command(TARGET openreflection_export_drag_test POST_BUILD COMMAND $<TARGET_FILE:openreflection_export_drag_test> VERBATIM)\n'
                    'add_dependencies(${BINARY_NAME} openreflection_export_drag_test)\n'
                    'add_executable(openreflection_notifications_test "openreflection_notifications_test.cpp")\n'
                    'target_compile_features(openreflection_notifications_test PRIVATE cxx_std_17)\n'
                    'target_link_libraries(openreflection_notifications_test PRIVATE ole32 shell32 uuid propsys runtimeobject)\n'
                    'set_target_properties(openreflection_notifications_test PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/openreflection-tests")\n'
                    'add_custom_command(TARGET openreflection_notifications_test POST_BUILD COMMAND $<TARGET_FILE:openreflection_notifications_test> VERBATIM)\n'
                    'add_dependencies(${BINARY_NAME} openreflection_notifications_test)\n'
                    'add_executable(openreflection_update_test "openreflection_update_test.cpp")\n'
                    'target_compile_features(openreflection_update_test PRIVATE cxx_std_17)\n'
                    'target_link_libraries(openreflection_update_test PRIVATE shell32 ole32 advapi32 uuid)\n'
                    'set_target_properties(openreflection_update_test PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/openreflection-tests")\n'
                    'add_custom_command(TARGET openreflection_update_test POST_BUILD COMMAND $<TARGET_FILE:openreflection_update_test> VERBATIM)\n'
                    'add_dependencies(${BINARY_NAME} openreflection_update_test)\n')

@contextmanager
def phase(label):
    start = time.perf_counter()
    print(f'Windows phase start: {label}', flush=True)
    try:
        yield
    finally:
        elapsed = time.perf_counter() - start
        print(f'Windows phase elapsed: {label}: {elapsed:.1f}s', flush=True)


def smoke_backend(java, bundle):
    cp = os.pathsep.join(str(bundle / f) for f in ('openreflection-desktop.jar', 'json.jar'))
    with tempfile.TemporaryDirectory() as scratch:
        run(java, '-Djava.awt.headless=true', '-cp', cp,
            'org.openreflection.handoff.DesktopHost', '--self-test', scratch, timeout=120)


def prepare_backend(java_home, runtime):
    # This stage touches only build/desktop, an isolated smoke workspace
    # and a fresh runtime staging directory, never Flutter's runner output.
    with phase('Compile shared JVM backend'):
        run(sys.executable, ROOT / 'scripts/build_desktop.py')
    backend = ROOT / 'build/desktop'
    with phase('Development JDK backend smoke'):
        smoke_backend(java_home / 'bin/java.exe', backend)
    with phase('Link portable JVM runtime'):
        run(java_home / 'bin/jlink.exe', '--add-modules',
            'java.desktop,java.logging,java.management,jdk.unsupported',
            '--strip-debug', '--no-header-files', '--no-man-pages',
            '--compress=2', '--output', runtime)
    return backend


def generate_runner(destination):
    if destination.exists():
        packaging.check_entry(destination)
        if not (destination/'.openreflection-generated').is_file():
            raise SystemExit('Existing windows directory is not a generated OpenReflection runner.')
    with tempfile.TemporaryDirectory(dir=ROOT) as scratch:
        runner = Path(scratch)/'runner'
        flutter('create','--platforms=windows','--no-pub','--project-name','openreflection_flutter',runner)
        windows = runner/'windows'
        (windows/'.openreflection-generated').touch()
        for path in (windows/'CMakeLists.txt', windows/'runner/main.cpp',windows/'runner/Runner.rc'):
            text=path.read_text(encoding='utf-8')
            path.write_text(text.replace('openreflection_flutter','OpenReflection'),encoding='utf-8')
        # Explorer Open With uses the standard pinned Flutter runner's UTF-8
        # Dart arguments. Refuse a changed template rather than silently drop
        # the selected photo path.
        entrypoint=(windows/'runner/main.cpp').read_text(encoding='utf-8')
        if 'GetCommandLineArguments()' not in entrypoint or 'set_dart_entrypoint_arguments' not in entrypoint:
            raise SystemExit('Windows runner does not forward Dart launch arguments')
        install_file_dialog(windows)
        icon = windows/'runner/resources/app_icon.ico'
        if not icon.is_file() or 'app_icon.ico' not in (windows/'runner/Runner.rc').read_text(encoding='utf-8'):
            raise SystemExit('Unexpected Flutter runner icon resource')
        run(*packaging.icon_command(ROOT, icon), timeout=60)
        previous = ROOT/('.previous-' + Path(scratch).name)
        if destination.exists():
            destination.rename(previous)
        try:
            windows.rename(destination)
        except OSError:
            if previous.exists():
                previous.rename(destination)
            raise
        if previous.exists():
            shutil.rmtree(previous)


def prepare_flutter(version):
    windows = ROOT/'windows'
    with phase('Generate and patch Windows runner'):
        generate_runner(windows)
        icon = windows/'runner/resources/app_icon.ico'
    with phase('Resolve Flutter dependencies'):
        flutter('pub','get')
    with phase('Compile Flutter and native Windows runner (including native tests)'):
        # The explicit pub get above resolved this exact project. Do not
        # repeat dependency resolution in the immediately following build.
        flutter('build','windows','--release','--no-pub','--build-name',version,
                '--dart-define=OPENREFLECTION_WINDOWS_VERSION='+version)
    release=ROOT/'build/windows/x64/runner/Release'
    if not (release/'OpenReflection.exe').exists():
        raise SystemExit('Expected x64 executable missing')
    # The resource compiler embeds each PNG separately. Catch a stale
    # incremental build or a template reverting to Flutter's default icon.
    import struct
    data = icon.read_bytes()
    executable = (release/'OpenReflection.exe').read_bytes()
    for i in range(int.from_bytes(data[4:6], 'little')):
        length, offset = struct.unpack_from('<II', data, 14 + 16*i)
        if data[offset:offset+length] not in executable:
            raise SystemExit('Missing Android launcher icon in Windows executable')
    return release


def package_windows(backend, release, staged_runtime, *, installer_version=None):
    with phase('Assemble portable Windows bundle'):
        # Check existing outputs before copying into them or running the JVM.
        list(packaging.files_under(release))
        list(packaging.files_under(staged_runtime))
        bundle=release/'backend'
        bundle.mkdir(exist_ok=True)
        for name in ('openreflection-desktop.jar','json.jar'):
            shutil.copy2(backend/name,bundle/name)
        runtime=bundle/'runtime'
        if runtime.exists():
            shutil.rmtree(runtime)
        # Both staging and release live in the same build directory, so
        # moving the freshly linked runtime needs no second copy or rebuild.
        shutil.move(str(staged_runtime), str(runtime))
        for name in ('LICENSE','NOTICE.md','THIRD_PARTY.txt'):
            shutil.copy2(ROOT/name,release/name)
        shutil.copy2(ROOT/'docs/windows.md',release/'Windows.md')
    if installer_version is None:
        return portable_outputs(release, runtime, bundle)

    import build_windows_installer as installer
    # The assembled bundle is read-only. Inno can compress it while the
    # portable smoke and ZIP run. Join before testing or promoting setup.
    with ThreadPoolExecutor(max_workers=1) as pool:
        portable = pool.submit(portable_outputs, release, runtime, bundle)
        with phase('Build and verify installer alongside portable checks'):
            installer.build(installer_version, verify=True, portable=portable)


def portable_outputs(release, runtime, bundle):
    # Prove that the shipped runtime, not just the development JDK, works.
    with phase('Bundled JVM backend smoke'):
        smoke_backend(runtime/'bin/java.exe', bundle)
    with phase('Create portable ZIP'):
        packaging.write_archive(release, ROOT/packaging.ARCHIVE)
    print('Portable archive: OpenReflection-Windows-x64.zip')


def build_windows(version, java_home, *, parallel=False, verify_installer=False):
    packaging.validate_version(version)
    build = ROOT / 'build'
    build.mkdir(exist_ok=True)
    # Stage the runtime on the same volume as the release; the Flutter tool
    # owns build/windows, while the Java compiler owns build/desktop.
    with tempfile.TemporaryDirectory(prefix='windows-jvm-', dir=build) as scratch:
        runtime = Path(scratch) / 'runtime'
        with phase('Prepare native and Flutter build inputs'):
            if parallel:
                # These two stages do not share generated outputs. Wait for
                # both with normal error propagation before emitting any
                # package, just as in the serial build.
                with ThreadPoolExecutor(max_workers=1) as pool:
                    pending = pool.submit(prepare_backend, java_home, runtime)
                    release = prepare_flutter(version)
                    backend = pending.result()
            else:
                backend = prepare_backend(java_home, runtime)
                release = prepare_flutter(version)
        if verify_installer:
            if not version.endswith('.0'):
                raise SystemExit('Installer requires a numbered Windows version ending in .0')
            package_windows(backend, release, runtime, installer_version=version[:-2])
        else:
            package_windows(backend, release, runtime)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--version', default='2.0.0')
    parser.add_argument('--parallel', action='store_true',
                        help='Overlap independent JVM and Flutter preparation stages.')
    parser.add_argument('--verify-installer', action='store_true',
                        help='Build and verify the optional installer on a disposable CI runner.')
    args=parser.parse_args()
    if sys.platform!='win32' or platform.machine().upper() not in ('AMD64','X86_64'):
        raise SystemExit('Run on Windows x64 with Visual Studio C++ desktop tools.')
    with phase('Complete Windows build'):
        packaging.validate_version(args.version)
        build_windows(args.version, packaging.jdk_home(), parallel=args.parallel,
                      verify_installer=args.verify_installer)


if __name__=='__main__':
    main()
