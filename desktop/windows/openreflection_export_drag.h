// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include "openreflection_recent_files.h"
#include <windows.h>
#include <ole2.h>
#include <shobjidl.h>
#include <shlguid.h>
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

// Let the shell construct the standard file-backed data object. Verify
// CF_HDROP is available, since non-shell applications rely on this format.
inline HRESULT CreateExportDragData(const std::wstring& path, IDataObject** data) {
  if (!data) return E_POINTER;
  *data = nullptr;
  if (!ValidExportDragPath(path)) return E_INVALIDARG;
  ComPtr<IShellItem> item;
  HRESULT hr = SHCreateItemFromParsingName(path.c_str(), nullptr,
                                          IID_PPV_ARGS(item.GetAddressOf()));
  if (FAILED(hr)) return hr;
  ComPtr<IDataObject> object;
  hr = item->BindToHandler(nullptr, BHID_DataObject, IID_PPV_ARGS(object.GetAddressOf()));
  if (FAILED(hr)) return hr;
  FORMATETC files{CF_HDROP, nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL};
  hr = object->QueryGetData(&files);
  if (FAILED(hr)) return hr;
  *data = object.Detach();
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
