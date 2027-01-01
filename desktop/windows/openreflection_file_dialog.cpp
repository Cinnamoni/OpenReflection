// SPDX-License-Identifier: GPL-3.0-only
#include "openreflection_file_dialog.h"
#include "openreflection_recent_files.h"
#include "openreflection_update.h"
#include "openreflection_export_drag.h"
#include "openreflection_notifications.h"

#include "openreflection_placement.h"
#include <shellscalingapi.h>
#include <shobjidl.h>
#include <shlobj.h>
#include <propkey.h>
#include <propvarutil.h>
#include <dwmapi.h>
#include <dwrite.h>
#pragma comment(lib, "dwrite.lib")
#include <shellapi.h>
#include <wincodec.h>
#include <chrono>
#include <functional>
#include <future>
#include <utility>
#include <cstring>
#include <cstdint>
#include <wrl/client.h>

#include <stdexcept>
#include <regex>
#include <string>
#include <vector>

namespace {
using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;
using Microsoft::WRL::ComPtr;

// Explorer owns the actual taskbar; never substitute app UI for the Shell.
bool SetBatchTaskbarProgress(HWND owner, const EncodableMap* options) {
  if (!options || !IsWindow(owner)) return false;
  auto value = [options](const char* key) -> const EncodableValue* {
    const auto entry = options->find(EncodableValue(key));
    return entry == options->end() ? nullptr : &entry->second;
  };
  auto number = [&value](const char* key) -> int64_t {
    const auto* item = value(key);
    if (!item) return -1;
    if (const auto* n = std::get_if<int32_t>(item)) return *n;
    if (const auto* n = std::get_if<int64_t>(item)) return *n;
    return -1;
  };
  const auto* state_value = value("state");
  const auto* state = state_value ? std::get_if<std::string>(state_value) : nullptr;
  if (!state) return false;
  const int64_t processed = number("processed"), total = number("total");
  TBPFLAG flag;
  if (*state == "clear" && processed == 0 && total == 0) {
    flag = TBPF_NOPROGRESS;
  } else {
    if ((*state != "running" && *state != "paused") ||
        total < 1 || total > 256 || processed < 0 || processed > total) return false;
    flag = *state == "paused" ? TBPF_PAUSED :
        (processed == 0 ? TBPF_INDETERMINATE : TBPF_NORMAL);
  }
  ComPtr<ITaskbarList3> taskbar;
  if (FAILED(CoCreateInstance(CLSID_TaskbarList, nullptr, CLSCTX_INPROC_SERVER,
          IID_PPV_ARGS(taskbar.GetAddressOf()))) || FAILED(taskbar->HrInit()) ||
      FAILED(taskbar->SetProgressState(owner, flag))) return false;
  // Do not set a value in indeterminate/clear mode, which would change the
  // Shell state; counts are acknowledged queue entries, not fake percent.
  if (flag == TBPF_NORMAL || flag == TBPF_PAUSED)
    return SUCCEEDED(taskbar->SetProgressValue(owner,
        static_cast<ULONGLONG>(processed), static_cast<ULONGLONG>(total)));
  return true;
}

bool HasVariableSegoe() {
  ComPtr<IDWriteFactory> factory;
  ComPtr<IDWriteFontCollection> fonts;
  UINT32 index = 0;
  BOOL exists = FALSE;
  return SUCCEEDED(DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED,
      __uuidof(IDWriteFactory), reinterpret_cast<IUnknown**>(factory.GetAddressOf()))) &&
      SUCCEEDED(factory->GetSystemFontCollection(&fonts)) &&
      SUCCEEDED(fonts->FindFamilyName(L"Segoe UI Variable", &index, &exists)) && exists;
}

// Numeric DWM attributes allow builds with older Windows SDK headers.
// DWM owns the non-client surface. Never blend the Flutter proof with wallpaper.
bool SetTitleMaterial(HWND window, bool enable, bool dark, bool& active, BOOL& original) {
  if (!enable && !active) return false;
  HIGHCONTRASTW contrast{};
  contrast.cbSize = sizeof(contrast);
  DWORD transparency = 1;
  DWORD size = sizeof(transparency);
  RegGetValueW(HKEY_CURRENT_USER,
      LR"(Software\Microsoft\Windows\CurrentVersion\Themes\Personalize)",
      L"EnableTransparency", RRF_RT_REG_DWORD, nullptr, &transparency, &size);
  const bool allowed = enable && transparency &&
      SystemParametersInfoW(SPI_GETHIGHCONTRAST, sizeof(contrast), &contrast, 0) &&
      !(contrast.dwFlags & HCF_HIGHCONTRASTON);
  const int backdrop = allowed ? 2 : 0;  // DWMSBT_MAINWINDOW / AUTO
  const bool applied = SUCCEEDED(DwmSetWindowAttribute(window, 38, &backdrop, sizeof(backdrop)));
  if (allowed && applied) {
    if (!active) DwmGetWindowAttribute(window, 20, &original, sizeof(original));
    const BOOL use_dark = dark ? TRUE : FALSE;
    DwmSetWindowAttribute(window, 20, &use_dark, sizeof(use_dark));
  } else if (active) {
    DwmSetWindowAttribute(window, 20, &original, sizeof(original));
  }
  active = allowed && applied;
  return active;
}

// One runner window owns this transient mode. The saved windowed placement
// remains authoritative even when the app closes while fullscreen.
struct FullscreenState {
  HWND owner = nullptr;
  LONG_PTR style = 0;
  WINDOWPLACEMENT windowed{};
  bool active = false;
  bool changing = false;
};
FullscreenState fullscreen;
constexpr UINT kFullscreenRelayout = WM_APP + 0x2e3;
bool SetFullscreen(HWND owner, bool enabled);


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

// The system manages ordering, removal, pins and privacy settings. An
// IShellLink destination points to this app (not the default photo viewer)
// and does not add another shortcut to the global Recent Items folder.
bool RecordRecentFile(const std::wstring& path) {
  const std::wstring argument = OpenReflectionRecentArgument(path);
  if (argument.empty() || SHRestricted(REST_NORECENTDOCSHISTORY)) return false;
  const DWORD attributes = GetFileAttributesW(path.c_str());
  if (attributes == INVALID_FILE_ATTRIBUTES || (attributes & FILE_ATTRIBUTE_DIRECTORY)) return false;
  std::wstring executable(32768, L'\0');
  const DWORD length = GetModuleFileNameW(nullptr, executable.data(),
                                         static_cast<DWORD>(executable.size()));
  if (!length || length >= executable.size()) return false;
  executable.resize(length);
  ComPtr<IShellLinkW> link;
  Check(CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER,
                         IID_PPV_ARGS(link.GetAddressOf())));
  Check(link->SetPath(executable.c_str()));
  Check(link->SetArguments(argument.c_str()));
  Check(link->SetIconLocation(executable.c_str(), 0));
  const auto title = path.substr(path.find_last_of(L"\\/") + 1);
  ComPtr<IPropertyStore> store;
  Check(link.As(&store));
  PROPVARIANT value;
  Check(InitPropVariantFromString(title.c_str(), &value));
  const HRESULT titled = store->SetValue(PKEY_Title, value);
  PropVariantClear(&value);
  Check(titled);
  Check(InitPropVariantFromString(kOpenReflectionAppId, &value));
  const HRESULT identified = store->SetValue(PKEY_AppUserModel_ID, value);
  PropVariantClear(&value);
  Check(identified);
  Check(store->Commit());
  SHARDAPPIDINFOLINK destination{link.Get(), kOpenReflectionAppId};
  SHAddToRecentDocs(SHARD_APPIDINFOLINK, &destination);
  // Shell API has no return value, so this acknowledges submission only.
  return true;
}

constexpr size_t kMaxClipboardBytes = 64u * 1024u * 1024u;
constexpr uint64_t kMaxClipboardPixels = 16000000u;

class ClipboardSession {
 public:
  explicit ClipboardSession(HWND owner) {
    if (!OpenClipboard(owner)) throw std::runtime_error("Clipboard is busy");
  }
  ~ClipboardSession() { CloseClipboard(); }
  ClipboardSession(const ClipboardSession&) = delete;
  ClipboardSession& operator=(const ClipboardSession&) = delete;
};

std::vector<uint8_t> GlobalBytes(HGLOBAL handle, size_t size) {
  if (!handle || !size || size > kMaxClipboardBytes ||
      size > GlobalSize(handle)) {
    throw std::runtime_error("Invalid clipboard image size");
  }
  const auto* bytes = static_cast<const uint8_t*>(GlobalLock(handle));
  if (!bytes) throw std::runtime_error("Could not read clipboard image");
  try {
    std::vector<uint8_t> result(bytes, bytes + size);
    GlobalUnlock(handle);
    return result;
  } catch (...) {
    GlobalUnlock(handle);
    throw;
  }
}

ComPtr<IWICImagingFactory> ImagingFactory() {
  ComPtr<IWICImagingFactory> factory;
  Check(CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER,
                         IID_PPV_ARGS(factory.GetAddressOf())));
  return factory;
}

void CheckDimensions(UINT width, UINT height) {
  if (!width || !height || uint64_t(width) * height > kMaxClipboardPixels) {
    throw std::runtime_error("Clipboard bitmap is too large");
  }
}

// The PNG registered format preserves the original encoded bytes. For
// ordinary Windows bitmap copies, WIC handles the system-synthesised HBITMAP.
struct BitmapCopy {
  HBITMAP handle = nullptr;
  ~BitmapCopy() { if (handle) DeleteObject(handle); }
  BitmapCopy() = default;
  BitmapCopy(const BitmapCopy&) = delete;
  BitmapCopy& operator=(const BitmapCopy&) = delete;
};
EncodableValue ReadClipboardImage(HWND owner, BitmapCopy& copy) {
  ClipboardSession clipboard(owner);
  const UINT pngFormat = RegisterClipboardFormatW(L"PNG");
  if (pngFormat && IsClipboardFormatAvailable(pngFormat)) {
    HGLOBAL data = GetClipboardData(pngFormat);
    return EncodableValue(GlobalBytes(data, GlobalSize(data)));
  }
  if (!IsClipboardFormatAvailable(CF_BITMAP)) return EncodableValue();
  auto bitmap = static_cast<HBITMAP>(GetClipboardData(CF_BITMAP));
  if (!bitmap) throw std::runtime_error("Could not read clipboard bitmap");
  BITMAP info{};
  if (!GetObjectW(bitmap, sizeof(info), &info) ||
      info.bmWidth <= 0 || info.bmHeight <= 0) {
    throw std::runtime_error("Invalid clipboard bitmap");
  }
  CheckDimensions(static_cast<UINT>(info.bmWidth),
                  static_cast<UINT>(info.bmHeight));
  copy.handle = static_cast<HBITMAP>(CopyImage(bitmap, IMAGE_BITMAP, 0, 0, LR_CREATEDIBSECTION));
  if (!copy.handle) throw std::runtime_error("Could not copy clipboard bitmap");
  return EncodableValue();
}

EncodableValue EncodeBitmap(HBITMAP bitmap) {
  auto factory = ImagingFactory();
  ComPtr<IWICBitmap> source;
  Check(factory->CreateBitmapFromHBITMAP(bitmap, nullptr, WICBitmapIgnoreAlpha,
                                        source.GetAddressOf()));
  ComPtr<IStream> stream;
  Check(CreateStreamOnHGlobal(nullptr, TRUE, stream.GetAddressOf()));
  ComPtr<IWICBitmapEncoder> encoder;
  Check(factory->CreateEncoder(GUID_ContainerFormatPng, nullptr,
                               encoder.GetAddressOf()));
  Check(encoder->Initialize(stream.Get(), WICBitmapEncoderNoCache));
  ComPtr<IWICBitmapFrameEncode> frame;
  Check(encoder->CreateNewFrame(frame.GetAddressOf(), nullptr));
  Check(frame->Initialize(nullptr));
  Check(frame->WriteSource(source.Get(), nullptr));
  Check(frame->Commit());
  Check(encoder->Commit());
  STATSTG stat{};
  Check(stream->Stat(&stat, STATFLAG_NONAME));
  if (stat.cbSize.QuadPart > kMaxClipboardBytes) {
    throw std::runtime_error("Clipboard image is too large");
  }
  HGLOBAL data = nullptr;
  Check(GetHGlobalFromStream(stream.Get(), &data));
  return EncodableValue(GlobalBytes(data, static_cast<size_t>(stat.cbSize.QuadPart)));
}

// Prepare both formats before EmptyClipboard. CF_DIB is understood by
// conventional Windows applications and PNG retains the exact render bytes.
class ClipboardMemory {
 public:
  explicit ClipboardMemory(size_t bytes)
      : handle_(GlobalAlloc(GMEM_MOVEABLE, bytes)) {
    if (!handle_) throw std::runtime_error("Clipboard allocation failed");
  }
  ~ClipboardMemory() { if (handle_) GlobalFree(handle_); }
  ClipboardMemory(const ClipboardMemory&) = delete;
  ClipboardMemory& operator=(const ClipboardMemory&) = delete;
  void Write(const void* data, size_t bytes) {
    void* dest = GlobalLock(handle_);
    if (!dest) throw std::runtime_error("Clipboard allocation failed");
    std::memcpy(dest, data, bytes);
    GlobalUnlock(handle_);
  }
  bool Publish(UINT format) {
    if (!SetClipboardData(format, handle_)) return false;
    handle_ = nullptr;  // Ownership transferred to the operating system.
    return true;
  }
 private:
  HGLOBAL handle_;
};

using ClipboardCompletion = std::function<EncodableValue()>;
ClipboardCompletion PrepareClipboardWrite(HWND owner, const std::vector<uint8_t>& png) {
  if (png.empty() || png.size() > kMaxClipboardBytes)
    throw std::runtime_error("Invalid clipboard PNG");
  auto factory = ImagingFactory();
  ComPtr<IWICStream> stream;
  Check(factory->CreateStream(stream.GetAddressOf()));
  // WIC's memory stream does not modify the input bytes.
  Check(stream->InitializeFromMemory(const_cast<BYTE*>(png.data()),
                                     static_cast<DWORD>(png.size())));
  ComPtr<IWICBitmapDecoder> decoder;
  Check(factory->CreateDecoderFromStream(stream.Get(), nullptr,
      WICDecodeMetadataCacheOnDemand, decoder.GetAddressOf()));
  ComPtr<IWICBitmapFrameDecode> frame;
  Check(decoder->GetFrame(0, frame.GetAddressOf()));
  UINT width = 0, height = 0;
  Check(frame->GetSize(&width, &height));
  CheckDimensions(width, height);
  ComPtr<IWICFormatConverter> converter;
  Check(factory->CreateFormatConverter(converter.GetAddressOf()));
  Check(converter->Initialize(frame.Get(), GUID_WICPixelFormat24bppBGR,
      WICBitmapDitherTypeNone, nullptr, 0.0, WICBitmapPaletteTypeCustom));
  const UINT stride = (width * 3u + 3u) & ~3u;
  const UINT pixelBytes = stride * height;
  BITMAPINFOHEADER header{};
  header.biSize = sizeof(header);
  header.biWidth = static_cast<LONG>(width);
  header.biHeight = -static_cast<LONG>(height);
  header.biPlanes = 1;
  header.biBitCount = 24;
  header.biCompression = BI_RGB;
  header.biSizeImage = pixelBytes;
  std::vector<uint8_t> dib(sizeof(header) + pixelBytes, 0);
  std::memcpy(dib.data(), &header, sizeof(header));
  Check(converter->CopyPixels(nullptr, stride, pixelBytes,
                             dib.data() + sizeof(header)));
  auto dibMemory = std::make_shared<ClipboardMemory>(dib.size());
  auto pngMemory = std::make_shared<ClipboardMemory>(png.size());
  dibMemory->Write(dib.data(), dib.size());
  pngMemory->Write(png.data(), png.size());
  return [owner, dibMemory, pngMemory]() {
    const UINT pngFormat = RegisterClipboardFormatW(L"PNG");
    ClipboardSession clipboard(owner);
    if (!EmptyClipboard()) throw std::runtime_error("Could not open clipboard");
    const bool dibCopied = dibMemory->Publish(CF_DIB);
    const bool pngCopied = pngFormat && pngMemory->Publish(pngFormat);
    return EncodableValue(dibCopied || pngCopied);
  };
}

// Only the platform thread touches the result, timer and clipboard. A single
// owned job bounds memory and is joined before the engine goes away.
struct ClipboardJob {
  std::unique_ptr<flutter::MethodResult<EncodableValue>> reply;
  std::future<ClipboardCompletion> work;
};
std::unique_ptr<ClipboardJob> clipboardJob;
constexpr UINT_PTR kClipboardTimer = 0x4f52434c;
void CALLBACK ClipboardReady(HWND owner, UINT, UINT_PTR timer, DWORD) {
  if (!clipboardJob || clipboardJob->work.wait_for(std::chrono::seconds(0)) !=
      std::future_status::ready) return;
  KillTimer(owner, timer);
  auto job = std::move(clipboardJob);
  try {
    auto complete = job->work.get();
    job->reply->Success(complete());
  } catch (const std::exception& error) {
    job->reply->Error("clipboard_image", error.what());
  } catch (...) {
    job->reply->Error("clipboard_image", "Clipboard conversion failed");
  }
}

void StartClipboard(HWND owner, bool read, const EncodableValue* args,
                    std::unique_ptr<flutter::MethodResult<EncodableValue>>& result) {
  if (clipboardJob) throw std::runtime_error("Clipboard is busy");
  auto bitmap = std::make_shared<BitmapCopy>();
  std::vector<uint8_t> bytes;
  if (read) {
    auto direct = ReadClipboardImage(owner, *bitmap);
    if (!bitmap->handle) { result->Success(direct); return; }
  } else {
    const auto* png = std::get_if<std::vector<uint8_t>>(args);
    if (!png || png->empty() || png->size() > kMaxClipboardBytes)
      throw std::runtime_error("Invalid clipboard PNG");
    bytes = *png;
  }
  auto job = std::make_unique<ClipboardJob>();
  job->work = std::async(std::launch::async,
      [owner, bitmap, bytes = std::move(bytes)]() -> ClipboardCompletion {
        Check(CoInitializeEx(nullptr, COINIT_MULTITHREADED));
        struct Apartment { ~Apartment() { CoUninitialize(); } } apartment;
        if (!bitmap->handle) return PrepareClipboardWrite(owner, bytes);
        auto value = EncodeBitmap(bitmap->handle);
        return [value = std::move(value)]() mutable { return std::move(value); };
      });
  if (!SetTimer(owner, kClipboardTimer, 15, ClipboardReady))
    throw std::runtime_error("Clipboard completion timer unavailable");
  job->reply = std::move(result);
  clipboardJob = std::move(job);
}

EncodableValue Path(IShellItem* item) {
  PWSTR raw = nullptr;
  Check(item->GetDisplayName(SIGDN_FILESYSPATH, &raw));
  // IShellItem returns memory allocated by COM.
  std::unique_ptr<wchar_t, decltype(&CoTaskMemFree)> path(raw, CoTaskMemFree);
  return EncodableValue(Utf8(path.get()));
}

EncodableValue ChooseFolder(HWND owner, bool importing, const std::wstring& title) {
  ComPtr<IFileOpenDialog> dialog;
  Check(CoCreateInstance(CLSID_FileOpenDialog, nullptr, CLSCTX_INPROC_SERVER,
                         IID_PPV_ARGS(dialog.GetAddressOf())));
  FILEOPENDIALOGOPTIONS options;
  Check(dialog->GetOptions(&options));
  Check(dialog->SetOptions(options | FOS_PICKFOLDERS | FOS_FORCEFILESYSTEM |
                           FOS_PATHMUSTEXIST | FOS_NOCHANGEDIR | FOS_DONTADDTORECENT));
  constexpr GUID folderHistory = {0x59f15ca5, 0x054e, 0x4ff8,
      {0xaf, 0xfb, 0x64, 0x33, 0x7d, 0x8b, 0x38, 0xd4}};
  // Source and destination folder pickers must never displace one another.
  // Preserve the previous output GUID and the distinct Open/Save file GUIDs.
  constexpr GUID sourceHistory = {0x24bb7be2, 0xf488, 0x4bd9,
      {0x9e, 0x35, 0x89, 0x49, 0xa0, 0xe1, 0xf2, 0x7a}};
  Check(dialog->SetClientGuid(importing ? sourceHistory : folderHistory));
  Check(dialog->SetTitle(title.c_str()));
  const HRESULT result = dialog->Show(owner);
  if (result == HRESULT_FROM_WIN32(ERROR_CANCELLED)) return EncodableValue();
  Check(result);
  ComPtr<IShellItem> item;
  Check(dialog->GetResult(item.GetAddressOf()));
  return Path(item.Get());
}
EncodableValue Choose(HWND owner, const EncodableMap& args) {
  if (!IsWindow(owner)) throw std::runtime_error("App window is unavailable");
  const bool save = std::get<bool>(args.at(EncodableValue("save")));
  const bool multiple = std::get<bool>(args.at(EncodableValue("multiple")));
  if (save && multiple) throw std::runtime_error("Invalid dialog mode");
  const auto title = Wide(std::get<std::string>(args.at(EncodableValue("title"))));
  const auto allFiles = Wide(std::get<std::string>(args.at(EncodableValue("allFiles"))));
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
  // Selection alone is not a successful import or export. Record only
  // after the shared worker has completed the file operation.
  options |= FOS_FORCEFILESYSTEM | FOS_PATHMUSTEXIST | FOS_NOCHANGEDIR | FOS_DONTADDTORECENT;
  if (save) {
    options |= FOS_OVERWRITEPROMPT | FOS_STRICTFILETYPES;
  } else {
    options |= FOS_FILEMUSTEXIST;
    if (multiple) options |= FOS_ALLOWMULTISELECT;
  }
  Check(dialog->SetOptions(options));
  const COMDLG_FILTERSPEC filters[] = {
      {description.c_str(), pattern.c_str()},
      {allFiles.c_str(), L"*.*"},
  };
  Check(dialog->SetFileTypes(save ? 1 : 2, filters));
  Check(dialog->SetFileTypeIndex(1));
  Check(dialog->SetTitle(title.c_str()));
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
  DragAcceptFiles(owner, TRUE);
  channel->SetMethodCallHandler(
      [owner, busy = false, active_mica = false, original_dark = BOOL{}](const auto& call, auto result) mutable {
        if (call.method_name() == "setFullscreen") {
          try {
            const auto* enabled = std::get_if<bool>(call.arguments());
            if (!enabled) throw std::runtime_error("Missing fullscreen state");
            result->Success(EncodableValue(SetFullscreen(owner, *enabled)));
          } catch (const std::exception& error) {
            result->Error("fullscreen", error.what());
          }
          return;
        }
        if (call.method_name() == "batchProgress") {
          const auto* args = call.arguments();
          result->Success(EncodableValue(SetBatchTaskbarProgress(owner,
              args ? std::get_if<EncodableMap>(args) : nullptr)));
          return;
        }
        if (call.method_name() == "saveWindowsReleaseAccess") {
          const auto* args = call.arguments();
          const auto* value = args ? std::get_if<std::string>(args) : nullptr;
          result->Success(EncodableValue(value &&
              or_update::SaveReleaseToken(or_update::kReleaseTarget, *value)));
          return;
        }
        if (call.method_name() == "removeWindowsReleaseAccess") {
          result->Success(EncodableValue(
              or_update::DeleteReleaseToken(or_update::kReleaseTarget)));
          return;
        }
        if (call.method_name() == "readWindowsReleaseAccess" ||
            call.method_name() == "hasWindowsReleaseAccess") {
          std::string value;
          if (!or_update::ReadReleaseToken(or_update::kReleaseTarget, value)) {
            result->Error("credential", "Windows Credential Manager unavailable");
          } else if (call.method_name() == "hasWindowsReleaseAccess") {
            result->Success(EncodableValue(!value.empty()));
          } else if (value.empty()) {
            result->Success();
          } else {
            result->Success(EncodableValue(value));
          }
          if (!value.empty()) SecureZeroMemory(value.data(), value.size());
          return;
        }
        if (call.method_name() == "windowsUpdateInstall") {
          const auto version = or_update::InstalledVersion();
          const auto folder = or_update::Directory();
          if (version.empty() || folder.empty()) { result->Success(); return; }
          result->Success(EncodableValue(EncodableList{
              EncodableValue(Utf8(version)), EncodableValue(Utf8(folder))}));
          return;
        }
        if (call.method_name() == "scheduleWindowsUpdate") {
          const auto* digest = std::get_if<std::string>(call.arguments());
          if (!digest || (!digest->empty() && (digest->size() != 64 ||
              digest->find_first_not_of("0123456789abcdef") != std::string::npos))) {
            result->Success(EncodableValue(false)); return;
          }
          result->Success(EncodableValue(or_update::Session::Current().Schedule(Wide(*digest))));
          return;
        }
        if (call.method_name() == "openStableWindowsRelease") {
          const auto* url = std::get_if<std::string>(call.arguments());
          // No arbitrary command, URI scheme, query, redirect or download.
          // The browser owns authentication and any subsequent download.
          try {
            const bool valid=url && url->size()<=128 &&
                (*url=="https://github.com/Cinnamoni/OpenReflection/releases/latest" ||
                 std::regex_match(*url,std::regex(
                   R"(https://github\.com/Cinnamoni/OpenReflection/releases/tag/v[1-9][0-9]{0,6}\.[0-9]{2})")));
            result->Success(EncodableValue(valid &&
                reinterpret_cast<INT_PTR>(ShellExecuteW(owner,L"open",
                  Wide(*url).c_str(),nullptr,nullptr,SW_SHOWNORMAL))>32));
          }catch(const std::exception&){
            result->Success(EncodableValue(false));
          }
          return;
        }
        if (call.method_name() == "nativeNotificationCapability") {
          try{result->Success(EncodableValue(openreflection::NativeNotificationCapability()));}
          catch(const std::exception&){result->Success(EncodableValue("unavailable"));}
          return;
        }
        if (call.method_name() == "notifyExportComplete") {
          const auto* language=std::get_if<std::string>(call.arguments());
          if(!language||language->size()>12){
            result->Success(EncodableValue("failed"));
            return;
          }
          try{result->Success(EncodableValue(openreflection::SubmitExportNotification(*language)));}
          catch(const std::exception&){result->Success(EncodableValue("failed"));}
          return;
        }
        if (call.method_name() == "notifyBatchComplete") {
          const auto* args = call.arguments();
          const auto* options = args ? std::get_if<EncodableMap>(args) : nullptr;
          if (!options || options->size() != 2) {
            result->Success(EncodableValue("failed"));
            return;
          }
          const auto locale = options->find(EncodableValue("language"));
          const auto errors = options->find(EncodableValue("hadErrors"));
          const auto* language = locale == options->end() ? nullptr : std::get_if<std::string>(&locale->second);
          const auto* had_errors = errors == options->end() ? nullptr : std::get_if<bool>(&errors->second);
          if (!language || language->size() > 12 || !had_errors) {
            result->Success(EncodableValue("failed"));
            return;
          }
          try {
            result->Success(EncodableValue(openreflection::SubmitBatchNotification(*language, *had_errors)));
          } catch (const std::exception&) {
            result->Success(EncodableValue("failed"));
          }
          return;
        }
        if (call.method_name() == "physicalMonitorIdentity") {
          try {
          // Only identify the monitor and its current configuration. DPI is
          // not a physical-size measurement. Refuse a straddling client area.
          const HMONITOR monitor=MonitorFromWindow(owner, MONITOR_DEFAULTTONULL);
          MONITORINFOEXW info{};
          info.cbSize=sizeof(info);
          RECT client{};
          POINT a{}, b{};
          const UINT dpi=GetDpiForWindow(owner);
          if (!monitor || IsIconic(owner) || !dpi ||
              !GetMonitorInfoW(monitor, reinterpret_cast<MONITORINFO*>(&info)) || !GetClientRect(owner, &client)) {
            result->Success(EncodableValue());
            return;
          }
          a.x=client.left; a.y=client.top; b.x=client.right; b.y=client.bottom;
          if (!ClientToScreen(owner, &a) || !ClientToScreen(owner, &b) ||
              b.x<=a.x || b.y<=a.y ||
              a.x<info.rcMonitor.left || a.y<info.rcMonitor.top ||
              b.x>info.rcMonitor.right || b.y>info.rcMonitor.bottom) {
            result->Success(EncodableValue());
            return;
          }
          DISPLAY_DEVICEW display{};
          display.cb=sizeof(display);
          std::string identity=Utf8(info.szDevice);
          if (EnumDisplayDevicesW(info.szDevice,0,&display,EDD_GET_DEVICE_INTERFACE_NAME))
            identity+="|"+Utf8(display.DeviceID);
          identity+="|"+std::to_string(reinterpret_cast<uintptr_t>(monitor))+
              "|"+std::to_string(info.rcMonitor.left)+
              "|"+std::to_string(info.rcMonitor.top)+
              "|"+std::to_string(info.rcMonitor.right)+
              "|"+std::to_string(info.rcMonitor.bottom)+
              "|"+std::to_string(dpi);
          result->Success(EncodableValue(identity));
          } catch (const std::exception&) {
            result->Success(EncodableValue());
          }
          return;
        }
        if (call.method_name() == "windowAppearance") {
          const auto* options = std::get_if<EncodableMap>(call.arguments());
          auto flag = [options](const char* key) {
            if (!options) return false;
            const auto entry = options->find(EncodableValue(key));
            const auto* value = entry == options->end() ? nullptr : std::get_if<bool>(&entry->second);
            return value && *value;
          };
          const bool mica = SetTitleMaterial(owner, flag("mica"), flag("dark"), active_mica, original_dark);
          result->Success(EncodableValue(EncodableMap{
              {EncodableValue("mica"), EncodableValue(mica)},
              {EncodableValue("variable"), EncodableValue(HasVariableSegoe())}}));
          return;
        }
        if (call.method_name() == "systemAnimationsEnabled") {
          BOOL enabled = TRUE;
          if (SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &enabled, 0)) {
            result->Success(EncodableValue(enabled != FALSE));
          } else {
            result->Success(EncodableValue());
          }
          return;
        }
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
        if (call.method_name() == "readClipboardImage" ||
            call.method_name() == "writeClipboardImage") {
          try {
            if (busy) throw std::runtime_error("A file dialog is already open");
            StartClipboard(owner, call.method_name() == "readClipboardImage",
                           call.arguments(), result);
          } catch (const std::exception& error) {
            result->Error("clipboard_image", error.what());
          }
          return;
        }
        if (call.method_name() == "dragExport") {
          if (busy) {
            result->Success(EncodableValue(false));
            return;
          }
          busy = true;  // OLE also pumps a modal message loop.
          try {
            const auto* path = std::get_if<std::string>(call.arguments());
            if (!path) throw std::runtime_error("Missing exported PNG");
            DWORD effect = DROPEFFECT_NONE;
            const HRESULT hr = openreflection::DragExportFile(Wide(*path), &effect);
            busy = false;
            Check(hr);
            result->Success(EncodableValue(hr == DRAGDROP_S_DROP && (effect & DROPEFFECT_COPY)));
          } catch (const std::exception& error) {
            busy = false;
            result->Error("export_drag", error.what());
          }
          return;
        }
        if (call.method_name() == "recordRecentFile") {
          try {
            const auto* path = std::get_if<std::string>(call.arguments());
            result->Success(EncodableValue(path && RecordRecentFile(Wide(*path))));
          } catch (const std::exception&) {
            result->Success(EncodableValue(false));  // Never fail the import/export.
          }
          return;
        }
        if (call.method_name() == "revealExport") {
          try {
            const auto* path = std::get_if<std::string>(call.arguments());
            if (!path || path->empty()) throw std::runtime_error("No export path");
            PIDLIST_ABSOLUTE item = nullptr;
            Check(SHParseDisplayName(Wide(*path).c_str(), nullptr, &item, 0, nullptr));
            const HRESULT revealed = SHOpenFolderAndSelectItems(item, 0, nullptr, 0);
            ILFree(item);
            Check(revealed);
            result->Success(EncodableValue(true));
          } catch (const std::exception& error) {
            result->Error("reveal_export", error.what());
          }
          return;
        }
        if (call.method_name() != "choose" &&
            call.method_name() != "chooseFolder") {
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
          EncodableValue paths;
          if (call.method_name() == "chooseFolder") {
            const auto* purpose = call.arguments() ? std::get_if<std::string>(call.arguments()) : nullptr;
            const auto* options = call.arguments() ? std::get_if<EncodableMap>(call.arguments()) : nullptr;
            if (options) {
              paths = ChooseFolder(owner, std::get<bool>(options->at(EncodableValue("importing"))),
                  Wide(std::get<std::string>(options->at(EncodableValue("title")))));
            } else {
              paths = ChooseFolder(owner, purpose && *purpose == "import", L"Choose folder");
            }
          } else {
            const auto* args = std::get_if<EncodableMap>(call.arguments());
            if (!args) throw std::runtime_error("Missing file dialog arguments");
            paths = Choose(owner, *args);
          }
          busy = false;
          result->Success(paths);
        } catch (const std::exception& error) {
          busy = false;
          result->Error("file_dialog", error.what());
        }
      });
  return channel;
}

void StopOpenReflectionDrops(HWND owner) {
  if (clipboardJob) {
    KillTimer(owner, kClipboardTimer);
    clipboardJob.reset();
  }
  DragAcceptFiles(owner, FALSE);
}

void HandleOpenReflectionDrop(FileDialogChannel* channel, WPARAM parameter) {
  // Always release Explorer's HDROP, even when the app cannot accept it.
  const auto drop = reinterpret_cast<HDROP>(parameter);
  EncodableList paths;
  try {
    const UINT count = DragQueryFileW(drop, 0xffffffffu, nullptr, 0);
    if (!count || count > 12) throw std::runtime_error("Invalid drop count");
    for (UINT i = 0; i < count; ++i) {
      const UINT length = DragQueryFileW(drop, i, nullptr, 0);
      if (!length || length > 32767) throw std::runtime_error("Invalid drop path");
      std::wstring path(length + 1, L'\0');
      if (DragQueryFileW(drop, i, path.data(), length + 1) != length)
        throw std::runtime_error("Invalid drop path");
      path.resize(length);
      paths.emplace_back(Utf8(path));
    }
  } catch (const std::exception&) {
    paths.clear();
  }
  DragFinish(drop);
  if (paths.empty()) {
    channel->InvokeMethod("dropRejected", nullptr);
  } else {
    channel->InvokeMethod("filesDropped", std::make_unique<EncodableValue>(paths));
  }
}

namespace {
constexpr wchar_t kWindowSettings[] = L"Software\\OpenReflection";
constexpr wchar_t kWindowPlacement[] = L"WindowPlacementV1";

constexpr wchar_t kDisplayPlacement[] = L"WindowPlacementV2";
struct DisplayPlacement {
  WINDOWPLACEMENT placement;
  RECT work;
  UINT dpi;
  WCHAR device[CCHDEVICENAME];
};

desktop_placement::Bounds BoundsOf(RECT r) {
  return {r.left,r.top,r.right,r.bottom};
}

bool ReadDisplay(HMONITOR monitor, DisplayPlacement& value) {
  MONITORINFOEXW info{};
  info.cbSize = sizeof(info);
  if (!monitor || !GetMonitorInfoW(monitor, &info)) return false;
  const auto& m = info.rcMonitor;
  const auto& w = info.rcWork;
  value.work = {m.left,m.top,m.left+(w.right-w.left),m.top+(w.bottom-w.top)};
  wcscpy_s(value.device, info.szDevice);
  UINT vertical = 0;
  if (FAILED(GetDpiForMonitor(monitor, MDT_EFFECTIVE_DPI, &value.dpi, &vertical)))
    value.dpi = 0;
  return desktop_placement::Valid(BoundsOf(value.work));
}

struct DisplaySearch {
  const WCHAR* device;
  HMONITOR found;
};

BOOL CALLBACK MatchDisplay(HMONITOR monitor, HDC, LPRECT, LPARAM param) {
  auto& search = *reinterpret_cast<DisplaySearch*>(param);
  DisplayPlacement display{};
  if (ReadDisplay(monitor, display) && wcscmp(search.device,display.device)==0) {
    search.found = monitor;
    return FALSE;
  }
  return TRUE;
}

bool FitPlacement(WINDOWPLACEMENT& placement, const DisplayPlacement* saved) {
  auto& rect = placement.rcNormalPosition;
  if (!desktop_placement::Valid(BoundsOf(rect))) return false;
  HMONITOR monitor = nullptr;
  if (saved) {
    DisplaySearch search{saved->device,nullptr};
    EnumDisplayMonitors(nullptr,nullptr,MatchDisplay,reinterpret_cast<LPARAM>(&search));
    monitor = search.found;
  }
  if (!monitor) monitor = MonitorFromRect(&rect, MONITOR_DEFAULTTONEAREST);
  DisplayPlacement current{};
  if (!ReadDisplay(monitor,current)) return false;
  const auto work = BoundsOf(current.work);
  const auto b = desktop_placement::Restore(BoundsOf(rect),
      saved ? BoundsOf(saved->work) : work, work, saved ? saved->dpi : 0, current.dpi);
  if (!desktop_placement::Valid(b)) return false;
  rect = {static_cast<LONG>(b.left),static_cast<LONG>(b.top),
          static_cast<LONG>(b.right),static_cast<LONG>(b.bottom)};
  return true;
}

bool WriteStyle(HWND owner, LONG_PTR style) {
  SetLastError(ERROR_SUCCESS);
  return SetWindowLongPtrW(owner, GWL_STYLE, style) != 0 ||
      GetLastError() == ERROR_SUCCESS;
}

bool MoveToFullscreenMonitor(HWND owner, HMONITOR monitor = nullptr) {
  MONITORINFO info{};
  info.cbSize = sizeof(info);
  if (!monitor) monitor = MonitorFromWindow(owner, MONITOR_DEFAULTTONEAREST);
  if (!monitor || !GetMonitorInfoW(monitor, &info)) return false;
  const RECT r = info.rcMonitor; // full monitor, not just its work area
  return SetWindowPos(owner, nullptr, r.left, r.top, r.right-r.left,
      r.bottom-r.top, SWP_NOZORDER | SWP_NOOWNERZORDER |
      SWP_NOACTIVATE | SWP_FRAMECHANGED) != 0;
}

WINDOWPLACEMENT SafeWindowedPlacement(HWND owner, WINDOWPLACEMENT placement) {
  if (placement.showCmd == SW_SHOWMINIMIZED) {
    placement.showCmd = (placement.flags & WPF_RESTORETOMAXIMIZED)
        ? SW_SHOWMAXIMIZED : SW_SHOWNORMAL;
  }
  placement.flags = 0;
  if (FitPlacement(placement, nullptr)) return placement;
  // A monitor may have been unplugged while fullscreen. Construct a
  // windowed work-area position on a surviving display instead of restoring
  // the obsolete off-screen bounds. WINDOWPLACEMENT uses workspace units.
  MONITORINFO info{};
  info.cbSize = sizeof(info);
  if (GetMonitorInfoW(MonitorFromWindow(owner, MONITOR_DEFAULTTONEAREST), &info)) {
    const RECT r = info.rcWork;
    const LONG w = r.right-r.left, h = r.bottom-r.top;
    if (w>0 && h>0) {
      const LONG width = w*4/5, height = h*4/5;
      const LONG x = r.left+(w-width)/2-(r.left-info.rcMonitor.left);
      const LONG y = r.top+(h-height)/2-(r.top-info.rcMonitor.top);
      placement.rcNormalPosition = {x,y,x+width,y+height};
      placement.showCmd = SW_SHOWNORMAL;
    }
  }
  return placement;
}

bool RestoreWindowed(HWND owner) {
  // Restore the style of the original window, not its transient maximize
  // bits. SetWindowPlacement then reapplies the original maximize state.
  static_assert(desktop_placement::kSnapChrome == WS_OVERLAPPEDWINDOW);
  static_assert(desktop_placement::kTransientShowState == (WS_MAXIMIZE | WS_MINIMIZE));
  const LONG_PTR style = desktop_placement::WindowedStyle(static_cast<std::uint32_t>(fullscreen.style));
  if (!WriteStyle(owner, style)) return false;
  auto placement = SafeWindowedPlacement(owner, fullscreen.windowed);
  if (!SetWindowPlacement(owner, &placement)) {
    // At minimum, restore a normal resizable window with native controls.
    ShowWindow(owner, SW_SHOWNORMAL);
  }
  SetWindowPos(owner, nullptr, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE |
      SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
  fullscreen = {};
  return true;
}

bool SetFullscreen(HWND owner, bool enabled) {
  if (!IsWindow(owner)) throw std::runtime_error("Window unavailable");
  if (fullscreen.active && fullscreen.owner != owner)
    throw std::runtime_error("Another window owns fullscreen");
  if (enabled == fullscreen.active) return fullscreen.active;
  if (!enabled) {
    fullscreen.changing = true;
    if (!RestoreWindowed(owner)) {
      fullscreen.changing = false;
      throw std::runtime_error("Could not restore the window");
    }
    return false;
  }
  WINDOWPLACEMENT placement{};
  placement.length = sizeof(placement);
  if (!GetWindowPlacement(owner, &placement))
    throw std::runtime_error("Could not capture window placement");
  SetLastError(ERROR_SUCCESS);
  const LONG_PTR style = GetWindowLongPtrW(owner, GWL_STYLE);
  if (!style && GetLastError()!=ERROR_SUCCESS)
    throw std::runtime_error("Could not capture window style");
  fullscreen.owner = owner;
  fullscreen.style = style;
  fullscreen.windowed = placement;
  fullscreen.active = true;
  fullscreen.changing = true;
  const HMONITOR monitor = MonitorFromWindow(owner, MONITOR_DEFAULTTONEAREST);
  if (IsZoomed(owner) || IsIconic(owner)) ShowWindow(owner, SW_RESTORE);
  const LONG_PTR borderless = desktop_placement::FullScreenStyle(static_cast<std::uint32_t>(style));
  if (!WriteStyle(owner, borderless) || !MoveToFullscreenMonitor(owner, monitor)) {
    if (!RestoreWindowed(owner)) {
      // Do not lose the original placement if a platform error prevents
      // recovery; the next explicit exit can retry.
      fullscreen.changing = false;
      return true;
    }
    throw std::runtime_error("Could not enter fullscreen");
  }
  fullscreen.changing = false;
  return true;
}
}  // namespace

bool HandleOpenReflectionFullscreenMessage(HWND owner, UINT message) {
  if (message == kFullscreenRelayout) {
    if (fullscreen.active && fullscreen.owner == owner && !fullscreen.changing) {
      fullscreen.changing = true;
      MoveToFullscreenMonitor(owner);
      fullscreen.changing = false;
    }
    return true;
  }
  if (fullscreen.active && fullscreen.owner == owner && !fullscreen.changing &&
      (message == WM_DPICHANGED || message == WM_DISPLAYCHANGE)) {
    // Let Flutter process the DPI/display message normally first.
    PostMessageW(owner, kFullscreenRelayout, 0, 0);
  }
  return false;
}

void ForgetOpenReflectionFullscreen(HWND owner) {
  if (fullscreen.owner == owner) fullscreen = {};
}


bool RestoreOpenReflectionWindowPlacement(HWND owner) {
  DisplayPlacement saved{};
  DWORD bytes = sizeof(saved);
  const bool modern = RegGetValueW(HKEY_CURRENT_USER,kWindowSettings,
      kDisplayPlacement,RRF_RT_REG_BINARY,nullptr,&saved,&bytes)==ERROR_SUCCESS &&
      bytes==sizeof(saved) && saved.placement.length==sizeof(WINDOWPLACEMENT) &&
      saved.device[0] && !saved.device[CCHDEVICENAME-1] &&
      desktop_placement::Valid(BoundsOf(saved.work)) &&
      desktop_placement::Valid(BoundsOf(saved.placement.rcNormalPosition));
  WINDOWPLACEMENT placement = saved.placement;
  if (!modern) {
    bytes = sizeof(placement);
    if (RegGetValueW(HKEY_CURRENT_USER,kWindowSettings,kWindowPlacement,
        RRF_RT_REG_BINARY,nullptr,&placement,&bytes)!=ERROR_SUCCESS ||
        bytes!=sizeof(placement) || placement.length!=sizeof(placement)) return false;
  }
  if (!FitPlacement(placement, modern ? &saved : nullptr)) return false;
  // Never re-open minimised or on a disconnected display.
  placement.flags = 0;
  placement.showCmd = placement.showCmd == SW_SHOWMAXIMIZED
      ? SW_SHOWMAXIMIZED : SW_SHOWNORMAL;
  return SetWindowPlacement(owner, &placement) != 0 && IsWindowVisible(owner);
}

void SaveOpenReflectionWindowPlacement(HWND owner) {
  WINDOWPLACEMENT placement{};
  placement.length = sizeof(placement);
  if (!IsWindow(owner)) return;
  if (fullscreen.active && fullscreen.owner == owner) {
    placement = SafeWindowedPlacement(owner, fullscreen.windowed);
  } else if (!GetWindowPlacement(owner, &placement)) {
    return;
  }
  if (!desktop_placement::Valid(BoundsOf(placement.rcNormalPosition))) return;
  DisplayPlacement saved{};
  if (!ReadDisplay(MonitorFromRect(&placement.rcNormalPosition,
      MONITOR_DEFAULTTONULL),saved)) return;
  if (placement.showCmd == SW_SHOWMINIMIZED) {
    placement.showCmd = (placement.flags & WPF_RESTORETOMAXIMIZED)
        ? SW_SHOWMAXIMIZED : SW_SHOWNORMAL;
  }
  saved.placement = placement;
  RegSetKeyValueW(HKEY_CURRENT_USER,kWindowSettings,kDisplayPlacement,
      REG_BINARY,&saved,sizeof(saved));
  RegSetKeyValueW(HKEY_CURRENT_USER, kWindowSettings, kWindowPlacement,
      REG_BINARY, &placement, sizeof(placement));
}

