// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <windows.h>
#include <wincrypt.h>
#include <wincred.h>
#include <memory>
#include <shlobj.h>
#include <string>
#include <vector>

namespace or_update {
// One non-roaming credential per Windows user, independent of the workspace.
// The Flutter channel never accepts a target name.
inline constexpr wchar_t kReleaseTarget[] =
    L"OpenReflection:GitHub:Cinnamoni/OpenReflection:releases";

inline bool ValidReleaseToken(const std::string& value) {
  return value.size() >= 30 && value.size() <= 255 &&
      value.compare(0, 11, "github_pat_") == 0 &&
      value.find_first_not_of(
          "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") ==
          std::string::npos;
}

inline bool SaveReleaseToken(const wchar_t* target, const std::string& token) {
  if (!ValidReleaseToken(token)) return false;
  CREDENTIALW item{};
  item.Type = CRED_TYPE_GENERIC;
  item.TargetName = const_cast<LPWSTR>(target);
  item.UserName = const_cast<LPWSTR>(L"OpenReflection");
  item.Persist = CRED_PERSIST_LOCAL_MACHINE;
  item.CredentialBlobSize = static_cast<DWORD>(token.size());
  item.CredentialBlob = reinterpret_cast<LPBYTE>(const_cast<char*>(token.data()));
  return CredWriteW(&item, 0) != FALSE;
}

struct ReleaseCredentialDeleter {
  void operator()(CREDENTIALW* item) const {
    if (item->CredentialBlob)
      SecureZeroMemory(item->CredentialBlob, item->CredentialBlobSize);
    CredFree(item);
  }
};

inline bool ReadReleaseToken(const wchar_t* target, std::string& token) {
  token.clear();
  PCREDENTIALW raw = nullptr;
  if (!CredReadW(target, CRED_TYPE_GENERIC, 0, &raw))
    return GetLastError() == ERROR_NOT_FOUND;
  std::unique_ptr<CREDENTIALW, ReleaseCredentialDeleter> item(raw);
  if (!item->CredentialBlob || item->CredentialBlobSize > 255) return false;
  token.assign(reinterpret_cast<const char*>(item->CredentialBlob),
               item->CredentialBlobSize);
  return ValidReleaseToken(token);
}

inline bool DeleteReleaseToken(const wchar_t* target) {
  return CredDeleteW(target, CRED_TYPE_GENERIC, 0) != FALSE ||
      GetLastError() == ERROR_NOT_FOUND;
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

// A second launch during Setup would reacquire the installed-session
// mutex and keep the old executable mapped. Portable copies are independent.
inline bool SetupRunning() {
  if (InstalledVersion().empty()) return false;
  HANDLE setup = OpenMutexW(SYNCHRONIZE, FALSE, L"Local\\OpenReflection.Installing");
  if (!setup) return false;
  CloseHandle(setup);
  return true;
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

// The runner and the platform channel share one process-lifetime session.
// Launch from final window teardown, before Flutter can terminate its loop.
// Normal process shutdown is a fallback, never a second launch.
class Session {
 public:
  Session() : version_(InstalledVersion()), directory_(Directory()) {
    if (!version_.empty())
      mutex_ = CreateMutexW(nullptr, FALSE, L"Local\\OpenReflection.Installed");
  }
  static Session& Current() {
    static Session session;
    return session;
  }
  bool Schedule(const std::wstring& digest) {
    if (!digest.empty() && (!mutex_ || InstalledVersion() != version_ ||
        !UpdatesAllowed(directory_) || digest.size() != 64 ||
        digest.find_first_not_of(L"0123456789abcdef") != std::wstring::npos)) return false;
    pending_ = digest;
    return true;
  }
  ~Session() { LaunchOnExit(); }
  DWORD LaunchOnExit() {
    std::wstring digest;
    digest.swap(pending_);
    DWORD launched = 0;
    if (!mutex_ || directory_.empty() || digest.size() != 64 ||
        digest.find_first_not_of(L"0123456789abcdef") != std::wstring::npos ||
        InstalledVersion() != version_ || !UpdatesAllowed(directory_)) return 0;
    const auto path = directory_ + L"\\" + digest + L".exe";
    // Deny writes and deletion through verification and process creation.
    HANDLE file = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr,
                              OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT, nullptr);
    if (file == INVALID_HANDLE_VALUE) return 0;
    BY_HANDLE_FILE_INFORMATION info = {};
    if (GetFileInformationByHandle(file, &info) &&
        !(info.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) &&
        !info.nFileSizeHigh && info.nFileSizeLow <= 256u*1024u*1024u && Matches(file, digest)) {
      wchar_t exe[MAX_PATH] = {};
      const DWORD length = GetModuleFileNameW(nullptr, exe, MAX_PATH);
      const std::wstring application(exe, length);
      const auto slash = application.find_last_of(L"\\");
      if (!length || length >= MAX_PATH || slash == std::wstring::npos) {
        CloseHandle(file);
        return 0;
      }
      // Use the verified installation directory even for custom installs.
      // /SILENT keeps progress visible while files are being replaced.
      std::wstring args = L"\"" + path +
          L"\" /ORUPDATE=1 /SILENT /SP- /SUPPRESSMSGBOXES /NOCLOSEAPPLICATIONS /NORESTART /LOG /DIR=\"" +
          application.substr(0, slash) + L"\"";
      STARTUPINFOW si = {};
      si.cb = sizeof(si);
      PROCESS_INFORMATION pi = {};
      if (UpdatesAllowed(directory_) &&
          CreateProcessW(path.c_str(), &args[0], nullptr, nullptr, FALSE, 0,
                         nullptr, directory_.c_str(), &si, &pi)) {
        launched = pi.dwProcessId;
        CloseHandle(pi.hThread);
        CloseHandle(pi.hProcess);
      }
    } else {
      CloseHandle(file);
      DeleteFileW(path.c_str());
      return 0;
    }
    CloseHandle(file);
    // Windows releases the session mutex at process exit. Setup waits for it.
    return launched;
  }
 private:
  std::wstring version_, directory_, pending_;
  HANDLE mutex_ = nullptr;
};
}  // namespace or_update
