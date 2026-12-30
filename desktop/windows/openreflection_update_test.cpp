// SPDX-License-Identifier: GPL-3.0-only
#include "openreflection_update.h"
#include <iostream>

int main() {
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
