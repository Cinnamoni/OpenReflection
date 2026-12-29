// SPDX-License-Identifier: GPL-3.0-only
#include "openreflection_recent_files.h"
#include <iostream>
#include <vector>

int main() {
  const std::vector<std::wstring> good = {
    LR"(C:\Photos\Fjell )" L"\u5199\u771f.JPG", LR"(\\server\share\Warm paper.orlut)",
    LR"(D:\Looks\Style.ORLOOK)", LR"(C:\Exports\Rendered image.png)"
  };
  for (const auto& path : good) {
    if (OpenReflectionRecentArgument(path) != L"\"" + path + L"\"") return 1;
  }
  for (const auto& path : std::vector<std::wstring>{
    L"", L"relative.jpg", L"https://example.com/a.png", LR"(C:\tmp\x.bin)",
    LR"(\\?\C:\x.png)", LR"(\\.\C:\x.jpg)", LR"(C:\tmp\x:stream.png)",
    LR"(C:\tmp\x".png)", LR"(C:\tmp\x.png\)", LR"(\\server\a.jpg)",
    std::wstring(L"C:\\tmp\\x.png") + wchar_t(0)
  }) {
    if (!OpenReflectionRecentArgument(path).empty()) return 2;
  }
  std::cout << "Windows recent-file exact single argument checks passed\n";
}
