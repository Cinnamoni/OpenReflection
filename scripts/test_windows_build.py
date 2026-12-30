# SPDX-License-Identifier: GPL-3.0-only
"""Regression tests for independent Windows build stages (no Windows SDK needed)."""
from pathlib import Path
import tempfile
import threading
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import build_windows as windows
import windows_bundle as packaging


class WindowsBuildTests(unittest.TestCase):
    def test_version_and_tool_preflight(self):
        import os
        for version in ('2.00.0','3.99.0','65535.0.0'):
            packaging.validate_version(version)
        for version in ('3.0','65536.00.0','1.2.-1','1.2.3 & echo'):
            with self.assertRaises(SystemExit):
                packaging.validate_version(version)
        with tempfile.TemporaryDirectory() as raw, patch.dict(os.environ, JAVA_HOME=raw):
            home = Path(raw).resolve()
            with self.assertRaisesRegex(SystemExit,'jlink.exe'):
                packaging.jdk_home()
            (home/'bin').mkdir()
            for tool in ('java','javac','jar','jlink'):
                (home/'bin'/f'{tool}.exe').touch()
            self.assertEqual(packaging.jdk_home(), home)

    def test_smoke_is_bounded(self):
        with patch.object(windows.subprocess, 'run') as run:
            windows.smoke_backend(Path('java'), Path('backend'))
            self.assertEqual(run.call_args.kwargs['timeout'], 120)
            self.assertTrue(run.call_args.kwargs['check'])

    def test_runner_generation_failure_preserves_last_runner(self):
        with tempfile.TemporaryDirectory() as raw, patch.object(windows,'ROOT',Path(raw)):
            dest = Path(raw)/'windows'
            dest.mkdir()
            marker = dest/'.openreflection-generated'
            marker.write_bytes(b'previous')
            def incomplete(*args):
                (args[-1]/'windows').mkdir(parents=True)
            with patch.object(windows,'flutter',side_effect=incomplete):
                with self.assertRaises(FileNotFoundError):
                    windows.generate_runner(dest)
            self.assertEqual(marker.read_bytes(), b'previous')
            marker.unlink()
            with self.assertRaisesRegex(SystemExit,'not a generated'):
                windows.generate_runner(dest)

    def sample_bundle(self, root):
        bundle = root/'release'
        for name in (*packaging.REQUIRED, 'data/flutter_assets/manifest'):
            path = bundle/name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(name.encode())
        return bundle

    def test_required_payload_and_links(self):
        with tempfile.TemporaryDirectory() as raw:
            bundle = self.sample_bundle(Path(raw))
            asset = bundle/'data/flutter_assets/manifest'
            asset.write_bytes(b'')
            with self.assertRaisesRegex(SystemExit,'assets'):
                packaging.inventory(bundle)
            asset.write_bytes(b'asset')
            exe = bundle/'OpenReflection.exe'
            exe.unlink()
            exe.mkdir()
            with self.assertRaisesRegex(SystemExit,'OpenReflection.exe'):
                packaging.inventory(bundle)
            # Reparse attributes also cover junctions on Windows without
            # requiring developer mode to create a symbolic link.
            from types import SimpleNamespace
            import stat
            with patch.object(Path, 'lstat',return_value=SimpleNamespace(
                    st_mode=stat.S_IFDIR, st_file_attributes=stat.FILE_ATTRIBUTE_REPARSE_POINT)):
                with self.assertRaisesRegex(SystemExit,'Unexpected link'):
                    list(packaging.files_under(bundle))

    def test_repeatable_archive_and_failed_publication(self):
        import os
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            bundle = self.sample_bundle(root)
            output = root/packaging.ARCHIVE
            packaging.write_archive(bundle, output)
            original = output.read_bytes()
            exe = bundle/'OpenReflection.exe'
            os.utime(exe, (1600000000,1600000000))
            packaging.write_archive(bundle, output)
            self.assertEqual(output.read_bytes(), original)
            exe.write_bytes(b'new version')
            with self.assertRaisesRegex(SystemExit,'content mismatch'):
                packaging.verify_archive(output, packaging.inventory(bundle))
            with patch.object(packaging,'verify_archive',side_effect=RuntimeError):
                with self.assertRaises(RuntimeError):
                    packaging.write_archive(bundle, output)
            self.assertEqual(output.read_bytes(), original)
            (bundle/'new.txt').touch()
            with self.assertRaisesRegex(SystemExit,'file list'):
                packaging.verify_archive(output, packaging.inventory(bundle))

    def test_setup_verification_failure_keeps_previous_installer(self):
        import build_windows_installer as installer
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            bundle = self.sample_bundle(root)
            packaging.write_archive(bundle, root/packaging.ARCHIVE)
            output = root/'Setup.exe'
            output.write_bytes(b'previous')
            def compile_setup(args, **kwargs):
                if args[0]=='ISCC':
                    (Path(args[1]).parent/output.name).write_bytes(b'x'*2048)
            with patch.multiple(installer, ROOT=root,BUNDLE=bundle,OUTPUT=output), \
                    patch.object(installer,'compiler',return_value='ISCC'), \
                    patch.object(installer.subprocess,'run',side_effect=compile_setup), \
                    patch.object(installer,'verify_install',side_effect=RuntimeError) as verify:
                with self.assertRaises(RuntimeError):
                    installer.build('3.00',verify=True)
                verify.assert_called_once()
                from concurrent.futures import Future
                from zipfile import BadZipFile
                failed = Future()
                failed.set_exception(RuntimeError('portable failed'))
                with self.assertRaisesRegex(RuntimeError, 'portable failed'):
                    installer.build('3.00', verify=True, portable=failed)
                verify.assert_called_once()
                ready = Future()
                ready.set_result(None)
                (root/packaging.ARCHIVE).write_bytes(b'invalid')
                with self.assertRaises(BadZipFile):
                    installer.build('3.00', verify=True, portable=ready)
                verify.assert_called_once()
                packaging.write_archive(bundle, root/packaging.ARCHIVE)
                self.assertEqual(output.read_bytes(),b'previous')
                installer.build('3.00')
                self.assertEqual(output.read_bytes(),b'x'*2048)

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
            install_native_tests.assert_called_once_with(calls[0][-1] / 'windows')
            self.assertTrue((root/'windows/runner/resources/app_icon.ico').is_file())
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
            (release/'data/flutter_assets').mkdir(parents=True)
            for name in ('flutter_windows.dll','data/icudtl.dat','data/app.so','data/flutter_assets/manifest'):
                (release/name).write_bytes(b'flutter')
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
