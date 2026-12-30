# SPDX-License-Identifier: GPL-3.0-only
"""Regression tests for independent Windows build stages (no Windows SDK needed)."""
from pathlib import Path
import tempfile
import threading
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import build_windows as windows


class WindowsBuildTests(unittest.TestCase):
    def test_android_launcher_icon(self):
        import struct
        import build_windows_installer as installer
        with tempfile.TemporaryDirectory() as scratch:
            icon = Path(scratch)/'OpenReflection.ico'
            windows.run('java', '-Djava.awt.headless=true', 'scripts/WindowsIcon.java',
                        'android/app/src/main/res', icon)
            data = icon.read_bytes()
            self.assertEqual(struct.unpack_from('<HHH', data), (0, 1, 10))
            for i, size in enumerate((16,20,24,32,40,48,64,96,128,256)):
                w,h,_,_,planes,bits,length,offset = struct.unpack_from('<BBBBHHII', data, 6+16*i)
                self.assertEqual((w or 256,h or 256,planes,bits), (size,size,1,32))
                self.assertLessEqual(offset+length, len(data))
                self.assertEqual(data[offset:offset+8], bytes.fromhex('89504e470d0a1a0a'))
                self.assertEqual(struct.unpack_from('>II', data, offset+16), (size,size))
            self.assertIn('SetupIconFile=OpenReflection.ico',
                          installer.setup_script(Path(scratch), Path(scratch), '3.00'))

    def test_parallel_stages_overlap_and_package_waits_for_both(self):
        with tempfile.TemporaryDirectory() as scratch, patch.object(windows, 'ROOT', Path(scratch)):
            java_started = threading.Event()
            flutter_started = threading.Event()
            java_done = threading.Event()
            flutter_done = threading.Event()
            backend = Path(scratch) / 'build/desktop'
            release = Path(scratch) / 'build/windows/x64/runner/Release'

            def jvm(java_home, runtime):
                self.assertEqual(java_home, Path('jdk'))
                self.assertEqual(runtime.parent.parent, Path(scratch) / 'build')
                java_started.set()
                self.assertTrue(flutter_started.wait(5), 'Flutter must run during JVM preparation')
                runtime.mkdir()
                java_done.set()
                return backend

            def flutter(version):
                self.assertEqual(version, '3.67.0')
                self.assertTrue(java_started.wait(5), 'JVM preparation must run during Flutter')
                flutter_started.set()
                flutter_done.set()
                return release

            def package(jvm_result, flutter_result, runtime):
                self.assertTrue(java_done.is_set() and flutter_done.is_set())
                self.assertEqual(jvm_result, backend)
                self.assertEqual(flutter_result, release)
                self.assertTrue(runtime.is_dir())

            with patch.object(windows, 'prepare_backend', side_effect=jvm), \
                    patch.object(windows, 'prepare_flutter', side_effect=flutter), \
                    patch.object(windows, 'package_windows', side_effect=package) as packaged:
                windows.build_windows('3.67.0', Path('jdk'), parallel=True)
                packaged.assert_called_once()
            self.assertEqual(list((Path(scratch) / 'build').iterdir()), [],
                             'runtime staging directory must be cleaned')

    def test_serial_mode_and_failure_gate(self):
        with tempfile.TemporaryDirectory() as scratch, patch.object(windows, 'ROOT', Path(scratch)):
            order = []
            with patch.object(windows, 'prepare_backend', side_effect=lambda *_: order.append('java')), \
                    patch.object(windows, 'prepare_flutter', side_effect=lambda *_: order.append('flutter')), \
                    patch.object(windows, 'package_windows', side_effect=lambda *_: order.append('package')):
                windows.build_windows('3.67.0', Path('jdk'))
            self.assertEqual(order, ['java', 'flutter', 'package'])

            for parallel in (False, True):
                for failure in ('java', 'flutter'):
                    with self.subTest(parallel=parallel, failure=failure), \
                            patch.object(windows, 'prepare_backend',
                                         side_effect=RuntimeError('java failure') if failure == 'java' else None), \
                            patch.object(windows, 'prepare_flutter',
                                         side_effect=RuntimeError('flutter failure') if failure == 'flutter' else None), \
                            patch.object(windows, 'package_windows') as packaged:
                        with self.assertRaisesRegex(RuntimeError, failure + ' failure'):
                            windows.build_windows('3.67.0', Path('jdk'), parallel=parallel)
                        packaged.assert_not_called()

    def test_jvm_build_keeps_development_smoke_and_runtime_modules(self):
        with tempfile.TemporaryDirectory() as scratch, patch.object(windows, 'ROOT', Path(scratch)):
            root = Path(scratch)
            java = root / 'jdk'
            runtime = root / 'build/staging/runtime'
            with patch.object(windows, 'run') as run, patch.object(windows, 'smoke_backend') as smoke:
                backend = windows.prepare_backend(java, runtime)
            self.assertEqual(backend, root / 'build/desktop')
            self.assertEqual(run.call_args_list[0].args[1], root / 'scripts/build_desktop.py')
            smoke.assert_called_once_with(java / 'bin/java.exe', backend)
            self.assertEqual(run.call_args_list[1].args, (
                java / 'bin/jlink.exe', '--add-modules',
                'java.desktop,java.logging,java.management,jdk.unsupported',
                '--strip-debug', '--no-header-files', '--no-man-pages',
                '--compress=2', '--output', runtime,
            ))

    def test_flutter_resolves_dependencies_once_and_keeps_release_build(self):
        with tempfile.TemporaryDirectory() as scratch, patch.object(windows, 'ROOT', Path(scratch)):
            root = Path(scratch)
            release = root / 'build/windows/x64/runner/Release'
            import shutil
            source = Path(__file__).resolve().parents[1]
            for name in ('scripts/WindowsIcon.java', 'android/app/src/main/res/drawable/art.xml',
                         'android/app/src/main/res/values/colors.xml'):
                (root/name).parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(source/name, root/name)
            calls = []

            def flutter(*args):
                calls.append(args)
                if args[0] == 'create':
                    runner = Path(args[-1]) / 'windows/runner'
                    runner.mkdir(parents=True)
                    for path in (runner.parent / 'CMakeLists.txt', runner / 'Runner.rc'):
                        path.write_text('openreflection_flutter', encoding='utf-8')
                    (runner/'resources').mkdir()
                    (runner/'resources/app_icon.ico').write_bytes(b'default')
                    (runner/'Runner.rc').write_text('openreflection_flutter app_icon.ico')
                    (runner / 'main.cpp').write_text(
                        'GetCommandLineArguments() set_dart_entrypoint_arguments openreflection_flutter',
                        encoding='utf-8')
                elif args[0] == 'build':
                    release.mkdir(parents=True)
                    icon = (root/'windows/runner/resources/app_icon.ico').read_bytes()
                    self.assertNotEqual(icon, b'default')
                    (release / 'OpenReflection.exe').write_bytes(b'executable'+icon)

            with patch.object(windows, 'flutter', side_effect=flutter), \
                    patch.object(windows, 'install_file_dialog') as install_native_tests:
                self.assertEqual(windows.prepare_flutter('3.67.0'), release)
            install_native_tests.assert_called_once_with(root / 'windows')
            self.assertEqual(calls[1:], [
                ('pub', 'get'),
                ('build', 'windows', '--release', '--no-pub', '--build-name', '3.67.0',
                 '--dart-define=OPENREFLECTION_WINDOWS_VERSION=3.67.0'),
            ])
            self.assertTrue((root / 'windows/.openreflection-generated').is_file())

    def test_portable_package_smokes_actual_staged_runtime_and_preserves_payload(self):
        with tempfile.TemporaryDirectory() as scratch, patch.object(windows, 'ROOT', Path(scratch)):
            root = Path(scratch)
            backend = root / 'build/desktop'
            release = root / 'build/windows/x64/runner/Release'
            runtime = root / 'build/staging/runtime'
            backend.mkdir(parents=True)
            release.mkdir(parents=True)
            (runtime / 'bin').mkdir(parents=True)
            (runtime / 'bin/java.exe').write_bytes(b'runtime')
            (release / 'OpenReflection.exe').write_bytes(b'executable')
            (backend / 'openreflection-desktop.jar').write_bytes(b'backend')
            (backend / 'json.jar').write_bytes(b'json')
            for name in ('LICENSE', 'NOTICE.md', 'THIRD_PARTY.txt'):
                (root / name).write_bytes(name.encode())
            (root / 'docs').mkdir()
            (root / 'docs/windows.md').write_bytes(b'guide')

            def verify_package(java, bundle):
                self.assertEqual(java, release / 'backend/runtime/bin/java.exe')
                self.assertEqual(bundle, release / 'backend')
                self.assertEqual(java.read_bytes(), b'runtime')
                self.assertEqual((bundle / 'openreflection-desktop.jar').read_bytes(), b'backend')
                self.assertFalse((root / 'OpenReflection-Windows-x64.zip').exists(),
                                 'smoke must succeed before ZIP output exists')

            with patch.object(windows, 'smoke_backend', side_effect=verify_package) as smoke:
                windows.package_windows(backend, release, runtime)
            smoke.assert_called_once()
            self.assertFalse(runtime.exists())
            with ZipFile(root / 'OpenReflection-Windows-x64.zip') as archive:
                for name, contents in {
                    'OpenReflection.exe': b'executable',
                    'backend/runtime/bin/java.exe': b'runtime',
                    'backend/openreflection-desktop.jar': b'backend',
                    'backend/json.jar': b'json',
                    'LICENSE': b'LICENSE',
                    'NOTICE.md': b'NOTICE.md',
                    'THIRD_PARTY.txt': b'THIRD_PARTY.txt',
                    'Windows.md': b'guide',
                }.items():
                    self.assertEqual(archive.read(name), contents)


if __name__ == '__main__':
    unittest.main()
