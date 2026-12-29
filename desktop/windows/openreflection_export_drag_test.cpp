// SPDX-License-Identifier: GPL-3.0-only
#include "openreflection_export_drag.h"
#include <iostream>

int wmain() {
  using namespace openreflection;
  OleDragSession ole;
  if (FAILED(ole.result())) return 1;
  wchar_t directory[MAX_PATH]{}, filename[MAX_PATH]{};
  if (!GetTempPathW(MAX_PATH, directory) || !GetTempFileNameW(directory, L"ord", 0, filename))
    return 2;
  const std::wstring path = std::wstring(filename) + L" \u5199\u771f.png";
  if (!MoveFileW(filename, path.c_str())) {
    DeleteFileW(filename);
    return 3;
  }
  struct Cleanup {
    const std::wstring& path;
    ~Cleanup() { DeleteFileW(path.c_str()); }
  } cleanup{path};
  ComPtr<IDataObject> data;
  if (FAILED(CreateExportDragData(path, data.GetAddressOf()))) return 4;
  FORMATETC files{CF_HDROP, nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL};
  STGMEDIUM medium{};
  if (FAILED(data->GetData(&files, &medium))) return 5;
  bool valid = false;
  if (medium.tymed == TYMED_HGLOBAL) {
    const auto drop = reinterpret_cast<HDROP>(medium.hGlobal);
    const UINT count = DragQueryFileW(drop, 0xffffffffu, nullptr, 0);
    const UINT size = DragQueryFileW(drop, 0, nullptr, 0);
    std::wstring decoded(size + 1, L'\0');
    const UINT copied = DragQueryFileW(drop, 0, decoded.data(), size + 1);
    decoded.resize(size);
    valid = count == 1 && copied == size && decoded == path;
    if (!valid) std::wcerr << L"CF_HDROP mismatch: count=" << count
                          << L", decoded=" << decoded << L", expected=" << path << L"\n";
  }
  ReleaseStgMedium(&medium);
  if (!valid || GetFileAttributesW(path.c_str()) == INVALID_FILE_ATTRIBUTES) return 6;
  ComPtr<IEnumFORMATETC> formats;
  if (FAILED(data->EnumFormatEtc(DATADIR_GET, formats.GetAddressOf()))) return 9;
  FORMATETC enumerated{};
  ULONG fetched=0;
  if (formats->Next(1, &enumerated, &fetched) != S_OK || fetched != 1 ||
      enumerated.cfFormat != CF_HDROP || enumerated.tymed != TYMED_HGLOBAL) return 10;
  if (formats->Next(1, &enumerated, &fetched) != S_FALSE) return 11;
  FORMATETC unsupported{CF_UNICODETEXT, nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL};
  if (data->QueryGetData(&unsupported) != DV_E_FORMATETC) return 12;
  for (const auto& invalid : {L"relative.png", L"C:\\missing.png", L"C:\\fake.zip"}) {
    ComPtr<IDataObject> rejected;
    if (SUCCEEDED(CreateExportDragData(invalid, rejected.GetAddressOf()))) return 7;
  }
  ComPtr<IDropSource> source;
  source.Attach(new CopyOnlyDropSource());
  if (source->QueryContinueDrag(FALSE, MK_LBUTTON) != S_OK ||
      source->QueryContinueDrag(TRUE, MK_LBUTTON) != DRAGDROP_S_CANCEL ||
      source->QueryContinueDrag(FALSE, MK_RBUTTON | MK_LBUTTON) != DRAGDROP_S_CANCEL ||
      source->QueryContinueDrag(FALSE, 0) != DRAGDROP_S_DROP) return 8;
  std::cout << "Windows export drag CF_HDROP Unicode path and cancellation passed\n";
  return 0;
}
