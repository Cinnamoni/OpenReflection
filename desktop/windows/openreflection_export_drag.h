// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include "openreflection_recent_files.h"
#include <windows.h>
#include <ole2.h>
#include <shobjidl.h>
#include <shlobj.h>
#include <cstring>
#include <utility>
#include <shellapi.h>
#include <wrl/client.h>

namespace openreflection {
using Microsoft::WRL::ComPtr;

inline bool ValidExportDragPath(const std::wstring& path) {
  if (OpenReflectionRecentArgument(path).empty()) return false;
  const auto dot = path.find_last_of(L'.');
  std::wstring ext = path.substr(dot);
  std::transform(ext.begin(), ext.end(), ext.begin(), [](wchar_t c) {
    return static_cast<wchar_t>(std::towlower(c));
  });
  if (ext != L".png") return false;
  const DWORD attrs = GetFileAttributesW(path.c_str());
  return attrs != INVALID_FILE_ATTRIBUTES && !(attrs & FILE_ATTRIBUTE_DIRECTORY);
}

// A file-backed CF_HDROP does not require a shell identity or a virtual
// file. Construct the exact Unicode file list ourselves: the shell's default
// data object can normalize paths before returning CF_HDROP. No private
// project path, image bytes, clipboard or other data formats are exposed.
class ExportFileData final : public IDataObject {
 public:
  explicit ExportFileData(std::wstring path) : path_(std::move(path)) {}

  HRESULT STDMETHODCALLTYPE QueryInterface(REFIID iid, void** object) override {
    if (!object) return E_POINTER;
    *object = nullptr;
    if (iid != IID_IUnknown && iid != IID_IDataObject) return E_NOINTERFACE;
    *object = static_cast<IDataObject*>(this);
    AddRef();
    return S_OK;
  }
  ULONG STDMETHODCALLTYPE AddRef() override { return InterlockedIncrement(&refs_); }
  ULONG STDMETHODCALLTYPE Release() override {
    const ULONG count = InterlockedDecrement(&refs_);
    if (!count) delete this;
    return count;
  }
  HRESULT STDMETHODCALLTYPE QueryGetData(FORMATETC* format) override {
    if (!format) return E_POINTER;
    if (format->cfFormat != CF_HDROP) return DV_E_FORMATETC;
    if (format->dwAspect != DVASPECT_CONTENT) return DV_E_DVASPECT;
    if (format->lindex != -1) return DV_E_LINDEX;
    if (!(format->tymed & TYMED_HGLOBAL)) return DV_E_TYMED;
    return S_OK;
  }
  HRESULT STDMETHODCALLTYPE GetData(FORMATETC* format, STGMEDIUM* medium) override {
    if (!medium) return E_POINTER;
    *medium = STGMEDIUM{};
    const HRESULT supported = QueryGetData(format);
    if (FAILED(supported)) return supported;
    // Two terminating UTF-16 NULs, one for the filename and one for the list.
    const size_t bytes = sizeof(DROPFILES) + (path_.size() + 2) * sizeof(wchar_t);
    HGLOBAL storage = GlobalAlloc(GMEM_MOVEABLE | GMEM_ZEROINIT, bytes);
    if (!storage) return E_OUTOFMEMORY;
    auto* raw = static_cast<unsigned char*>(GlobalLock(storage));
    if (!raw) {
      GlobalFree(storage);
      return E_OUTOFMEMORY;
    }
    auto* drop = reinterpret_cast<DROPFILES*>(raw);
    drop->pFiles = sizeof(DROPFILES);
    drop->fWide = TRUE;
    std::memcpy(raw + sizeof(DROPFILES), path_.c_str(), (path_.size() + 1) * sizeof(wchar_t));
    GlobalUnlock(storage);
    medium->tymed = TYMED_HGLOBAL;
    medium->hGlobal = storage;  // Recipient owns this independent copy.
    medium->pUnkForRelease = nullptr;
    return S_OK;
  }
  HRESULT STDMETHODCALLTYPE GetDataHere(FORMATETC*, STGMEDIUM*) override { return E_NOTIMPL; }
  HRESULT STDMETHODCALLTYPE GetCanonicalFormatEtc(FORMATETC* in, FORMATETC* out) override {
    if (!in || !out) return E_POINTER;
    *out = *in;
    out->ptd = nullptr;
    return DATA_S_SAMEFORMATETC;
  }
  HRESULT STDMETHODCALLTYPE SetData(FORMATETC*, STGMEDIUM*, BOOL) override { return E_NOTIMPL; }
  HRESULT STDMETHODCALLTYPE EnumFormatEtc(DWORD direction, IEnumFORMATETC** formats) override {
    if (!formats) return E_POINTER;
    *formats = nullptr;
    if (direction != DATADIR_GET) return E_NOTIMPL;
    FORMATETC files{CF_HDROP, nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL};
    return SHCreateStdEnumFmtEtc(1, &files, formats);
  }
  HRESULT STDMETHODCALLTYPE DAdvise(FORMATETC*, DWORD, IAdviseSink*, DWORD*) override {
    return OLE_E_ADVISENOTSUPPORTED;
  }
  HRESULT STDMETHODCALLTYPE DUnadvise(DWORD) override { return OLE_E_ADVISENOTSUPPORTED; }
  HRESULT STDMETHODCALLTYPE EnumDAdvise(IEnumSTATDATA**) override { return OLE_E_ADVISENOTSUPPORTED; }

 private:
  volatile LONG refs_ = 1;
  const std::wstring path_;
};

inline HRESULT CreateExportDragData(const std::wstring& path, IDataObject** data) {
  if (!data) return E_POINTER;
  *data = nullptr;
  if (!ValidExportDragPath(path)) return E_INVALIDARG;
  *data = new ExportFileData(path);
  return S_OK;
}

class CopyOnlyDropSource final : public IDropSource {
 public:
  HRESULT STDMETHODCALLTYPE QueryInterface(REFIID iid, void** object) override {
    if (!object) return E_POINTER;
    *object = nullptr;
    if (iid != IID_IUnknown && iid != IID_IDropSource) return E_NOINTERFACE;
    *object = static_cast<IDropSource*>(this);
    AddRef();
    return S_OK;
  }
  ULONG STDMETHODCALLTYPE AddRef() override { return InterlockedIncrement(&refs_); }
  ULONG STDMETHODCALLTYPE Release() override {
    const ULONG count = InterlockedDecrement(&refs_);
    if (!count) delete this;
    return count;
  }
  HRESULT STDMETHODCALLTYPE QueryContinueDrag(BOOL escape, DWORD keys) override {
    if (escape || (keys & (MK_RBUTTON | MK_MBUTTON))) return DRAGDROP_S_CANCEL;
    return keys & MK_LBUTTON ? S_OK : DRAGDROP_S_DROP;
  }
  HRESULT STDMETHODCALLTYPE GiveFeedback(DWORD) override { return DRAGDROP_S_USEDEFAULTCURSORS; }
 private:
  volatile LONG refs_ = 1;
};

class OleDragSession {
 public:
  OleDragSession() : result_(OleInitialize(nullptr)) {}
  ~OleDragSession() { if (SUCCEEDED(result_)) OleUninitialize(); }
  HRESULT result() const { return result_; }
 private:
  HRESULT result_;
};

inline HRESULT DragExportFile(const std::wstring& path, DWORD* effect) {
  if (!effect) return E_POINTER;
  *effect = DROPEFFECT_NONE;
  // A delayed channel message may arrive after the user has released the
  // mouse. Do not start a new drag unless the physical primary button is down.
  if (!(GetAsyncKeyState(VK_LBUTTON) & 0x8000)) return DRAGDROP_S_CANCEL;
  OleDragSession ole;
  if (FAILED(ole.result())) return ole.result();
  ComPtr<IDataObject> data;
  HRESULT hr = CreateExportDragData(path, data.GetAddressOf());
  if (FAILED(hr)) return hr;
  if (!(GetAsyncKeyState(VK_LBUTTON) & 0x8000)) return DRAGDROP_S_CANCEL;
  ComPtr<IDropSource> source;
  source.Attach(new CopyOnlyDropSource());
  // The exported original is never deleted or moved by this source.
  return DoDragDrop(data.Get(), source.Get(), DROPEFFECT_COPY, effect);
}
}  // namespace openreflection
