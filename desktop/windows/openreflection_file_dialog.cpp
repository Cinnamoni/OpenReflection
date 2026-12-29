// SPDX-License-Identifier: GPL-3.0-only
#include "openreflection_file_dialog.h"

#include <shobjidl.h>
#include <shlobj.h>
#include <dwmapi.h>
#include <cstdint>
#include <wrl/client.h>

#include <stdexcept>
#include <string>
#include <vector>

namespace {
using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;
using Microsoft::WRL::ComPtr;

void Check(HRESULT result) {
  if (FAILED(result)) {
    throw std::runtime_error("Windows file dialog failed (" +
                             std::to_string(result) + ")");
  }
}

std::wstring Wide(const std::string& value) {
  if (value.empty()) return {};
  const int n = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                    value.data(), static_cast<int>(value.size()),
                                    nullptr, 0);
  if (!n) throw std::runtime_error("Invalid UTF-8 file dialog argument");
  std::wstring result(n, L'\0');
  if (!MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, value.data(),
                           static_cast<int>(value.size()), result.data(), n)) {
    throw std::runtime_error("Invalid UTF-8 file dialog argument");
  }
  return result;
}

std::string Utf8(const std::wstring& value) {
  if (value.empty()) return {};
  const int n = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, value.data(),
                                    static_cast<int>(value.size()), nullptr, 0,
                                    nullptr, nullptr);
  if (!n) throw std::runtime_error("Invalid Windows file path");
  std::string result(n, '\0');
  if (!WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, value.data(),
                           static_cast<int>(value.size()), result.data(), n,
                           nullptr, nullptr)) {
    throw std::runtime_error("Invalid Windows file path");
  }
  return result;
}

EncodableValue Path(IShellItem* item) {
  PWSTR raw = nullptr;
  Check(item->GetDisplayName(SIGDN_FILESYSPATH, &raw));
  // IShellItem returns memory allocated by COM.
  std::unique_ptr<wchar_t, decltype(&CoTaskMemFree)> path(raw, CoTaskMemFree);
  return EncodableValue(Utf8(path.get()));
}

EncodableValue Choose(HWND owner, const EncodableMap& args) {
  if (!IsWindow(owner)) throw std::runtime_error("App window is unavailable");
  const bool save = std::get<bool>(args.at(EncodableValue("save")));
  const bool multiple = std::get<bool>(args.at(EncodableValue("multiple")));
  if (save && multiple) throw std::runtime_error("Invalid dialog mode");
  const auto description = Wide(std::get<std::string>(
      args.at(EncodableValue("description"))));
  const auto name = Wide(std::get<std::string>(args.at(EncodableValue("name"))));
  const auto extensions = std::get<EncodableList>(
      args.at(EncodableValue("extensions")));
  if (extensions.empty()) throw std::runtime_error("Missing file extension");
  std::wstring pattern;
  for (const auto& value : extensions) {
    if (!pattern.empty()) pattern += L";";
    pattern += L"*." + Wide(std::get<std::string>(value));
  }
  const auto extension = Wide(std::get<std::string>(extensions.front()));

  ComPtr<IFileOpenDialog> open;
  ComPtr<IFileSaveDialog> output;
  ComPtr<IFileDialog> dialog;
  if (save) {
    Check(CoCreateInstance(CLSID_FileSaveDialog, nullptr, CLSCTX_INPROC_SERVER,
                           IID_PPV_ARGS(output.GetAddressOf())));
    Check(output.As(&dialog));
  } else {
    Check(CoCreateInstance(CLSID_FileOpenDialog, nullptr, CLSCTX_INPROC_SERVER,
                           IID_PPV_ARGS(open.GetAddressOf())));
    Check(open.As(&dialog));
  }
  // Distinct shell-managed directory histories for import and export.
  constexpr GUID importHistory = {0x078e6834, 0x859f, 0x4b51,
      {0x9e, 0xbb, 0x1b, 0x8f, 0x83, 0xf9, 0x56, 0x21}};
  constexpr GUID exportHistory = {0x2641747a, 0x4b1b, 0x4d56,
      {0xb5, 0x7b, 0x27, 0x47, 0x98, 0xb0, 0xca, 0x08}};
  Check(dialog->SetClientGuid(save ? exportHistory : importHistory));
  FILEOPENDIALOGOPTIONS options;
  Check(dialog->GetOptions(&options));
  options |= FOS_FORCEFILESYSTEM | FOS_PATHMUSTEXIST | FOS_NOCHANGEDIR;
  if (save) {
    options |= FOS_OVERWRITEPROMPT | FOS_STRICTFILETYPES;
  } else {
    options |= FOS_FILEMUSTEXIST;
    if (multiple) options |= FOS_ALLOWMULTISELECT;
  }
  Check(dialog->SetOptions(options));
  const COMDLG_FILTERSPEC filters[] = {
      {description.c_str(), pattern.c_str()},
      {L"All files", L"*.*"},
  };
  Check(dialog->SetFileTypes(save ? 1 : 2, filters));
  Check(dialog->SetFileTypeIndex(1));
  Check(dialog->SetTitle(save ? L"Save to file" : L"Open file"));
  if (save) {
    Check(dialog->SetDefaultExtension(extension.c_str()));
    Check(dialog->SetFileName(name.c_str()));
  }
  // Run on Flutter's Windows platform thread, with the actual top-level
  // application HWND as owner. No detached JVM window or focus race.
  const HRESULT result = dialog->Show(owner);
  if (result == HRESULT_FROM_WIN32(ERROR_CANCELLED)) return EncodableValue();
  Check(result);
  EncodableList paths;
  if (multiple) {
    ComPtr<IShellItemArray> items;
    Check(open->GetResults(items.GetAddressOf()));
    DWORD count = 0;
    Check(items->GetCount(&count));
    for (DWORD i = 0; i < count; ++i) {
      ComPtr<IShellItem> item;
      Check(items->GetItemAt(i, item.GetAddressOf()));
      paths.push_back(Path(item.Get()));
    }
  } else {
    ComPtr<IShellItem> item;
    Check(dialog->GetResult(item.GetAddressOf()));
    paths.push_back(Path(item.Get()));
  }
  return EncodableValue(paths);
}
}  // namespace

std::unique_ptr<FileDialogChannel> RegisterOpenReflectionFileDialogs(
    flutter::BinaryMessenger* messenger, HWND owner) {
  auto channel = std::make_unique<FileDialogChannel>(
      messenger, "org.openreflection/file_dialog",
      &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler(
      [owner, busy = false](const auto& call, auto result) mutable {
        if (call.method_name() == "systemAccent") {
          DWORD argb = 0;
          BOOL opaque = FALSE;
          if (SUCCEEDED(DwmGetColorizationColor(&argb, &opaque))) {
            result->Success(EncodableValue(static_cast<int64_t>(argb | 0xff000000u)));
          } else {
            result->Success(EncodableValue());
          }
          return;
        }
        if (call.method_name() == "revealExport") {
          try {
            const auto* path = std::get_if<std::string>(call.arguments());
            if (!path || path->empty()) throw std::runtime_error("No export path");
            PIDLIST_ABSOLUTE item = nullptr;
            Check(SHParseDisplayName(Wide(*path).c_str(), nullptr, &item, 0, nullptr));
            std::unique_ptr<ITEMIDLIST, decltype(&CoTaskMemFree)> owning(item, CoTaskMemFree);
            Check(SHOpenFolderAndSelectItems(item, 0, nullptr, 0));
            result->Success(EncodableValue(true));
          } catch (const std::exception& error) {
            result->Error("reveal_export", error.what());
          }
          return;
        }
        if (call.method_name() != "choose") {
          result->NotImplemented();
          return;
        }
        // IFileDialog pumps a nested Windows message loop while modal.
        if (busy) {
          result->Error("file_dialog_busy", "A file dialog is already open");
          return;
        }
        busy = true;
        try {
          const auto* args = std::get_if<EncodableMap>(call.arguments());
          if (!args) throw std::runtime_error("Missing file dialog arguments");
          auto paths = Choose(owner, *args);
          busy = false;
          result->Success(paths);
        } catch (const std::exception& error) {
          busy = false;
          result->Error("file_dialog", error.what());
        }
      });
  return channel;
}

namespace {
constexpr wchar_t kWindowSettings[] = L"Software\\OpenReflection";
constexpr wchar_t kWindowPlacement[] = L"WindowPlacementV1";

bool VisiblePlacement(const RECT& bounds) {
  const LONG width = bounds.right - bounds.left;
  const LONG height = bounds.bottom - bounds.top;
  if (width < 320 || height < 240 || width > 20000 || height > 20000) {
    return false;
  }
  const HMONITOR monitor = MonitorFromRect(&bounds, MONITOR_DEFAULTTONULL);
  if (!monitor) return false;
  MONITORINFO info{};
  info.cbSize = sizeof(info);
  RECT visible{};
  return GetMonitorInfoW(monitor, &info) &&
      IntersectRect(&visible, &bounds, &info.rcWork) &&
      visible.right - visible.left >= 160 && visible.bottom - visible.top >= 80;
}
}  // namespace

bool RestoreOpenReflectionWindowPlacement(HWND owner) {
  WINDOWPLACEMENT placement{};
  DWORD bytes = sizeof(placement);
  const auto status = RegGetValueW(HKEY_CURRENT_USER, kWindowSettings,
      kWindowPlacement, RRF_RT_REG_BINARY, nullptr, &placement, &bytes);
  if (status != ERROR_SUCCESS || bytes != sizeof(placement) ||
      placement.length != sizeof(placement) ||
      !VisiblePlacement(placement.rcNormalPosition)) {
    return false;
  }
  // Never re-open minimised or on a disconnected display.
  placement.flags = 0;
  placement.showCmd = placement.showCmd == SW_SHOWMAXIMIZED
      ? SW_SHOWMAXIMIZED : SW_SHOWNORMAL;
  return SetWindowPlacement(owner, &placement) != 0 && IsWindowVisible(owner);
}

void SaveOpenReflectionWindowPlacement(HWND owner) {
  WINDOWPLACEMENT placement{};
  placement.length = sizeof(placement);
  if (!IsWindow(owner) || !GetWindowPlacement(owner, &placement) ||
      !VisiblePlacement(placement.rcNormalPosition)) {
    return;
  }
  if (placement.showCmd == SW_SHOWMINIMIZED) {
    placement.showCmd = (placement.flags & WPF_RESTORETOMAXIMIZED)
        ? SW_SHOWMAXIMIZED : SW_SHOWNORMAL;
  }
  RegSetKeyValueW(HKEY_CURRENT_USER, kWindowSettings, kWindowPlacement,
      REG_BINARY, &placement, sizeof(placement));
}
