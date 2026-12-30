// SPDX-License-Identifier: GPL-3.0-only
#include "openreflection_update.h"
#include <iostream>

// CI-only executable, never shipped in the release bundle. The installer
// test runs it at the registered path of its disposable installation.
int wmain(int argc, wchar_t** argv) {
  if (argc == 3 && std::wstring(argv[1]) == L"--verify-exit") {
    if (or_update::InstalledVersion() != L"0.00" || or_update::SetupRunning()) return 2;
    auto& session = or_update::Session::Current();
    if (!session.Schedule(argv[2])) return 3;
    if (!session.Schedule(L"") || session.LaunchOnExit()) return 4;
    if (!session.Schedule(argv[2])) return 5;
    DWORD pid = session.LaunchOnExit();
    if (!pid || session.LaunchOnExit()) return 6;
    std::cout << pid << std::endl;
    return 0;
  }
  // Never touch the user's saved release access, including on developer builds.
  const std::wstring test_name = L"OpenReflection:CI:" +
      std::to_wstring(GetCurrentProcessId()) + L":" + std::to_wstring(GetTickCount64());
  const auto* target = test_name.c_str();
  std::string found;
  const std::string sample = std::string("github_pat_") + std::string(40, 'x');
  const bool passed = or_update::ReadReleaseToken(target, found) && found.empty() &&
      !or_update::SaveReleaseToken(target, sample + "\n") &&
      or_update::SaveReleaseToken(target, sample) &&
      or_update::ReadReleaseToken(target, found) && found == sample &&
      or_update::SaveReleaseToken(target, sample + "a") &&
      or_update::ReadReleaseToken(target, found) && found == sample + "a";
  if (!or_update::DeleteReleaseToken(target) || !passed ||
      !or_update::DeleteReleaseToken(target) ||
      !or_update::ReadReleaseToken(target, found) || !found.empty()) return 12;
  wchar_t temp[MAX_PATH] = {}, name[MAX_PATH] = {};
  const DWORD length = GetTempPathW(MAX_PATH, temp);
  if (!length || length >= MAX_PATH || !GetTempFileNameW(temp, L"oru", 0, name))
    return 1;
  if (!DeleteFileW(name) || !CreateDirectoryW(name, nullptr)) return 1;
  const std::wstring directory(name), flag = directory + L"\\disabled";
  bool ok = !or_update::UpdatesAllowed(L"") && or_update::UpdatesAllowed(directory);
  // Model a second installed session persisting its opt-out after a digest
  // was queued. No installer is executed, and no live settings are touched.
  HANDLE file = CreateFileW(flag.c_str(), GENERIC_WRITE, FILE_SHARE_READ, nullptr,
                            CREATE_NEW, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (file == INVALID_HANDLE_VALUE) ok = false;
  else {
    ok = !or_update::UpdatesAllowed(directory) && ok;
    CloseHandle(file);
    ok = !or_update::UpdatesAllowed(directory) && ok;
    ok = DeleteFileW(flag.c_str()) && ok;
  }
  ok = or_update::UpdatesAllowed(directory) && ok;
  // An unexpected directory at the marker path is not permission to install.
  if (CreateDirectoryW(flag.c_str(), nullptr)) {
    ok = !or_update::UpdatesAllowed(directory) && ok;
    ok = RemoveDirectoryW(flag.c_str()) && ok;
  } else ok = false;
  ok = RemoveDirectoryW(directory.c_str()) && ok;
  ok = !or_update::UpdatesAllowed(directory) && ok;
  if (ok) std::cout << "Windows update opt-out: pending launch blocked by persisted choice and unavailable path\n";
  return ok ? 0 : 1;
}
