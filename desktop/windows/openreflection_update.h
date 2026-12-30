// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <windows.h>
#include <wincrypt.h>
#include <shlobj.h>
#include <string>
#include <vector>

namespace or_update {
inline std::wstring& Pending() {
  static std::wstring digest;
  return digest;
}

inline std::wstring InstalledVersion() {
  wchar_t path[MAX_PATH] = {}, exe[MAX_PATH] = {}, version[32] = {};
  DWORD size = sizeof(path);
  const auto key = L"Software\\OpenReflection\\Installation";
  const DWORD length = GetModuleFileNameW(nullptr, exe, MAX_PATH);
  if (!length || length >= MAX_PATH ||
      RegGetValueW(HKEY_CURRENT_USER, key, L"Executable", RRF_RT_REG_SZ,
                   nullptr, path, &size) != ERROR_SUCCESS ||
      _wcsicmp(path, exe) != 0) return {};
  size = sizeof(version);
  if (RegGetValueW(HKEY_CURRENT_USER, key, L"Version", RRF_RT_REG_SZ,
                   nullptr, version, &size) != ERROR_SUCCESS) return {};
  return version;
}

inline std::wstring Directory() {
  PWSTR local = nullptr;
  if (FAILED(SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr, &local))) return {};
  std::wstring folder(local);
  CoTaskMemFree(local);
  return folder + L"\\OpenReflection\\Updates";
}

// The opt-out marker is shared by installed sessions. A pending digest is
// session-local, so recheck the persisted choice before launching Setup.
// An inaccessible marker or missing update directory must fail closed.
inline bool UpdatesAllowed(const std::wstring& directory) {
  if (directory.empty()) return false;
  const auto flag = directory + L"\\disabled";
  const DWORD attributes = GetFileAttributesW(flag.c_str());
  return attributes == INVALID_FILE_ATTRIBUTES && GetLastError() == ERROR_FILE_NOT_FOUND;
}

inline bool Matches(HANDLE file, const std::wstring& digest) {
  HCRYPTPROV provider = 0;
  HCRYPTHASH hash = 0;
  if (!CryptAcquireContextW(&provider, nullptr, nullptr, PROV_RSA_AES, CRYPT_VERIFYCONTEXT))
    return false;
  bool ok = CryptCreateHash(provider, CALG_SHA_256, 0, 0, &hash) != FALSE;
  std::vector<BYTE> buffer(65536);
  DWORD count = 0;
  while (ok) {
    ok = ReadFile(file, buffer.data(), static_cast<DWORD>(buffer.size()), &count, nullptr) != FALSE;
    if (!ok || !count) break;
    ok = CryptHashData(hash, buffer.data(), count, 0) != FALSE;
  }
  BYTE bytes[32] = {};
  DWORD size = sizeof(bytes);
  ok = ok && CryptGetHashParam(hash, HP_HASHVAL, bytes, &size, 0) && size == sizeof(bytes);
  if (hash) CryptDestroyHash(hash);
  CryptReleaseContext(provider, 0);
  const auto hex = L"0123456789abcdef";
  for (size_t i = 0; ok && i < sizeof(bytes); ++i)
    ok = digest[i*2] == hex[bytes[i] >> 4] && digest[i*2+1] == hex[bytes[i] & 15];
  return ok;
}

// Lives outside the Flutter window. No installer runs while editing or on a crash.
class Session {
 public:
  Session() : version_(InstalledVersion()), directory_(Directory()) {
    if (!version_.empty())
      mutex_ = CreateMutexW(nullptr, FALSE, L"Local\\OpenReflection.Installed");
  }
  ~Session() {
    const auto& digest = Pending();
    if (!mutex_ || directory_.empty() || digest.size() != 64 ||
        digest.find_first_not_of(L"0123456789abcdef") != std::wstring::npos ||
        InstalledVersion() != version_ || !UpdatesAllowed(directory_)) return;
    const auto path = directory_ + L"\\" + digest + L".exe";
    // Deny writes and deletion through verification and process creation.
    HANDLE file = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr,
                              OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT, nullptr);
    if (file == INVALID_HANDLE_VALUE) return;
    BY_HANDLE_FILE_INFORMATION info = {};
    if (GetFileInformationByHandle(file, &info) &&
        !(info.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) &&
        !info.nFileSizeHigh && info.nFileSizeLow <= 256u*1024u*1024u && Matches(file, digest)) {
      std::wstring args = L"\"" + path +
          L"\" /ORUPDATE=1 /VERYSILENT /SP- /SUPPRESSMSGBOXES /NOCLOSEAPPLICATIONS /NORESTART";
      STARTUPINFOW si = {};
      si.cb = sizeof(si);
      PROCESS_INFORMATION pi = {};
      if (UpdatesAllowed(directory_) &&
          CreateProcessW(path.c_str(), &args[0], nullptr, nullptr, FALSE, 0,
                         nullptr, directory_.c_str(), &si, &pi)) {
        CloseHandle(pi.hThread);
        CloseHandle(pi.hProcess);
      }
    } else {
      CloseHandle(file);
      DeleteFileW(path.c_str());
      return;
    }
    CloseHandle(file);
    // Windows releases the session mutex at process exit. Setup waits for it.
  }
 private:
  std::wstring version_, directory_;
  HANDLE mutex_ = nullptr;
};
}  // namespace or_update
