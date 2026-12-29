// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <algorithm>
#include <cwctype>
#include <string>

// Stable across upgrades and identical to the installer shortcut/ProgIDs.
inline constexpr wchar_t kOpenReflectionAppId[] = L"OpenReflection.Windows";

// A Jump List entry relaunches the same guarded single-file entrypoint.
// Reject relative paths, device namespaces, quotes, control characters,
// alternate data streams and anything the app cannot open.
inline std::wstring OpenReflectionRecentArgument(const std::wstring& path) {
  if (path.size() < 5 || path.size() > 32764) return {};
  const auto separator = [](wchar_t c) { return c == L'\\' || c == L'/'; };
  const bool drive = ((path[0] >= L'A' && path[0] <= L'Z') ||
                      (path[0] >= L'a' && path[0] <= L'z')) &&
                     path[1] == L':' && separator(path[2]);
  bool unc = false;
  if (path[0] == L'\\' && path[1] == L'\\' &&
      path[2] != L'.' && path[2] != L'?') {
    const auto server = path.find(L'\\', 2);
    const auto share = server == std::wstring::npos ? server : path.find(L'\\', server + 1);
    unc = server != std::wstring::npos && server > 2 &&
          share != std::wstring::npos && share > server + 1 && share + 1 < path.size();
  }
  if (!drive && !unc) return {};
  for (size_t i = 0; i < path.size(); ++i) {
    const wchar_t c = path[i];
    if (c < 32 || c == L'"' || c == L'*' || c == L'?' ||
        c == L'<' || c == L'>' || c == L'|' || (c == L':' && !(drive && i == 1))) return {};
  }
  const auto dot = path.find_last_of(L'.');
  const auto slash = path.find_last_of(L"\\/");
  if (dot == std::wstring::npos || slash == std::wstring::npos || dot <= slash + 1) return {};
  std::wstring ext = path.substr(dot);
  std::transform(ext.begin(), ext.end(), ext.begin(), [](wchar_t c) {
    return static_cast<wchar_t>(std::towlower(c));
  });
  if (ext != L".png" && ext != L".jpg" && ext != L".jpeg" && ext != L".bmp" &&
      ext != L".gif" && ext != L".orlook" && ext != L".orlut") return {};
  // A valid supported filename cannot end in a backslash or contain a
  // double quote, so these quotes preserve one exact command-line argument.
  return L"\"" + path + L"\"";
}
