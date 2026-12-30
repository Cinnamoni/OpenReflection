// SPDX-License-Identifier: GPL-3.0-only
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include "openreflection_preview_window.h"
#include "openreflection_preview_geometry.h"
#include "resource.h"
#include <windowsx.h>
#include <wincodec.h>
#include <wrl/client.h>
#include <array>
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <string>
#include <vector>
#include <utility>
#include <iterator>

namespace {
using flutter::EncodableMap;
using flutter::EncodableValue;
using Microsoft::WRL::ComPtr;
using namespace openreflection_preview;

constexpr wchar_t kClass[] = L"OpenReflectionDetachedProofV1";
constexpr int kFit = 101, kNative = 102, kNextDisplay = 103, kClose = 104;
constexpr UINT kProofWidth = 1200, kProofHeight = 1600;
constexpr size_t kMaximumPng = 32u * 1024u * 1024u;
struct ProofState {
  HWND owner = nullptr;
  std::vector<uint8_t> original, rendered;
  View view;
  std::string live_token;
  std::wstring source_label, proof_label;
  bool dragging = false, placing = false;
  int activePane = 0;
  POINT last{};
  bool pair() const { return !original.empty(); }
};
// Only the runner's UI thread owns the window and decoded proof pixels.
HWND preview = nullptr;
std::unique_ptr<ProofState> proof;

void Check(HRESULT hr) {
  if (FAILED(hr)) throw std::runtime_error("Could not decode the detached proof");
}
std::vector<uint8_t> Decode(const std::vector<uint8_t>& png) {
  static constexpr uint8_t signature[] = {137,80,78,71,13,10,26,10};
  if (png.size() < sizeof(signature) || png.size() > kMaximumPng ||
      !std::equal(std::begin(signature), std::end(signature), png.begin()))
    throw std::runtime_error("Invalid preview PNG");
  ComPtr<IWICImagingFactory> factory;
  Check(CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER,
                         IID_PPV_ARGS(factory.GetAddressOf())));
  ComPtr<IWICStream> stream;
  Check(factory->CreateStream(stream.GetAddressOf()));
  Check(stream->InitializeFromMemory(const_cast<BYTE*>(png.data()),
                                     static_cast<DWORD>(png.size())));
  ComPtr<IWICBitmapDecoder> decoder;
  Check(factory->CreateDecoderFromStream(stream.Get(), nullptr,
      WICDecodeMetadataCacheOnDemand, decoder.GetAddressOf()));
  ComPtr<IWICBitmapFrameDecode> frame;
  Check(decoder->GetFrame(0, frame.GetAddressOf()));
  UINT width = 0, height = 0;
  Check(frame->GetSize(&width, &height));
  if (width != kProofWidth || height != kProofHeight)
    throw std::runtime_error("Detached preview requires a 1200 x 1600 proof");
  ComPtr<IWICFormatConverter> converter;
  Check(factory->CreateFormatConverter(converter.GetAddressOf()));
  Check(converter->Initialize(frame.Get(), GUID_WICPixelFormat32bppBGR,
      WICBitmapDitherTypeNone, nullptr, 0, WICBitmapPaletteTypeCustom));
  std::vector<uint8_t> pixels(kProofWidth * kProofHeight * 4u);
  Check(converter->CopyPixels(nullptr, kProofWidth * 4u,
      static_cast<UINT>(pixels.size()), pixels.data()));
  return pixels;
}

struct Layout {
  std::array<RECT, 2> panes{};
  int count = 1;
  int label = 24;
};
int Dpi(HWND window) {
  const UINT dpi = GetDpiForWindow(window);
  return dpi ? static_cast<int>(dpi) : 96;
}
Layout Panes(HWND window) {
  RECT client{};
  GetClientRect(window, &client);
  const int pad = MulDiv(8, Dpi(window), 96);
  Layout out;
  out.label = MulDiv(25, Dpi(window), 96);
  out.count = proof && proof->pair() ? 2 : 1;
  const LONG w = client.right, h = client.bottom;
  if (out.count == 1) {
    out.panes[0] = {pad, pad + out.label, w-pad, h-pad};
  } else if (w >= h * 0.8) {
    const LONG cell = (w - 3*pad)/2;
    out.panes[0] = {pad, pad+out.label, pad+cell, h-pad};
    out.panes[1] = {2*pad+cell, pad+out.label, 2*pad+2*cell, h-pad};
  } else {
    const LONG cell = (h - 3*pad)/2;
    out.panes[0] = {pad, pad+out.label, w-pad, pad+cell};
    out.panes[1] = {pad, 2*pad+cell+out.label, w-pad, 2*pad+2*cell};
  }
  return out;
}
bool Valid(const RECT& r) { return r.right>r.left && r.bottom>r.top; }
int Hit(const Layout& layout, POINT point) {
  for (int i=0;i<layout.count;++i)
    if (Valid(layout.panes[i]) && PtInRect(&layout.panes[i], point)) return i;
  return -1;
}

void PaintProof(HWND window, HDC dc, const RECT& client) {
  HBRUSH background = CreateSolidBrush(RGB(28, 29, 32));
  FillRect(dc, &client, background ? background :
      static_cast<HBRUSH>(GetStockObject(BLACK_BRUSH)));
  if (background) DeleteObject(background);
  if (!proof) return;
  SetBkMode(dc, TRANSPARENT);
  SetTextColor(dc, RGB(240, 240, 245));
  HFONT font = CreateFontW(-MulDiv(13, Dpi(window), 96), 0, 0, 0,
      FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS,
      CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, L"Segoe UI");
  HGDIOBJ previous = font ? SelectObject(dc, font) : nullptr;
  const Layout layout = Panes(window);
  BITMAPINFO info{};
  info.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
  info.bmiHeader.biWidth = kProofWidth;
  info.bmiHeader.biHeight = -static_cast<LONG>(kProofHeight);
  info.bmiHeader.biPlanes = 1;
  info.bmiHeader.biBitCount = 32;
  info.bmiHeader.biCompression = BI_RGB;
  SetStretchBltMode(dc, COLORONCOLOR);
  for (int i=0;i<layout.count;++i) {
    const RECT pane = layout.panes[i];
    if (!Valid(pane)) continue;
    const bool source = proof->pair() && i==0;
    const auto& pixels = source ? proof->original : proof->rendered;
    RECT label = {pane.left, pane.top-layout.label, pane.right, pane.top};
    DrawTextW(dc, source ? proof->source_label.c_str() : proof->proof_label.c_str(), -1,
              &label, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    const auto r = Rectangle(proof->view, pane.right-pane.left, pane.bottom-pane.top);
    const int saved = SaveDC(dc);
    if (!saved) continue;
    IntersectClipRect(dc, pane.left, pane.top, pane.right, pane.bottom);
    StretchDIBits(dc, pane.left+static_cast<int>(std::lround(r.x)),
      pane.top+static_cast<int>(std::lround(r.y)),
      (std::max)(1,static_cast<int>(std::lround(r.width))),
      (std::max)(1,static_cast<int>(std::lround(r.height))),
      0, 0, kProofWidth, kProofHeight, pixels.data(), &info, DIB_RGB_COLORS, SRCCOPY);
    RestoreDC(dc, saved);
  }
  if (font) {
    if (previous) SelectObject(dc, previous);
    DeleteObject(font);
  }
}

BOOL CALLBACK CollectMonitor(HMONITOR monitor, HDC, LPRECT, LPARAM data) {
  try {
    reinterpret_cast<std::vector<HMONITOR>*>(data)->push_back(monitor);
    return TRUE;
  } catch (...) { return FALSE; }
}
std::vector<HMONITOR> Monitors() {
  std::vector<HMONITOR> monitors;
  if (!EnumDisplayMonitors(nullptr, nullptr, CollectMonitor,
                           reinterpret_cast<LPARAM>(&monitors))) monitors.clear();
  return monitors;
}
HMONITOR OwnerMonitor(HWND owner) {
  return MonitorFromWindow(owner, MONITOR_DEFAULTTONEAREST);
}
void Place(HWND window, HMONITOR monitor) {
  MONITORINFO mi{};
  mi.cbSize = sizeof(mi);
  if (!monitor || !GetMonitorInfoW(monitor, &mi)) return;
  const RECT work = mi.rcWork;
  const auto bounds=WorkAreaPlacement(work.left,work.top,work.right,work.bottom);
  if (bounds.width<=0 || bounds.height<=0) return;
  // Use the target display's physical work area, including negative origins
  // and taskbar reservations. WM_DPICHANGED handles cross-monitor scaling.
  if (proof) proof->placing=true;
  SetWindowPos(window, nullptr, bounds.x,bounds.y,bounds.width,bounds.height,
               SWP_NOZORDER | SWP_NOACTIVATE);
  if (proof) proof->placing=false;
}
void NextDisplay(HWND window) {
  const auto monitors = Monitors();
  if (monitors.size()<2) return;
  const HMONITOR current = MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST);
  const auto it = std::find(monitors.begin(), monitors.end(), current);
  const auto next = it == monitors.end() || it+1 == monitors.end() ?
      monitors.front() : *(it+1);
  if (IsZoomed(window)) ShowWindow(window,SW_RESTORE);
  Place(window,next);
}
void SetFit(HWND window) {
  if (proof) { proof->view = {}; InvalidateRect(window,nullptr,FALSE); }
}
void NativeZoom(HWND window) {
  if (proof) { proof->view.zoom=1; InvalidateRect(window,nullptr,FALSE); }
}
void ZoomPointer(HWND window, POINT p, double next) {
  if (!proof) return;
  const auto layout = Panes(window);
  const int i = Hit(layout,p);
  if(i<0) return;
  const auto r=layout.panes[i];
  proof->view=ZoomAt(proof->view,r.right-r.left,r.bottom-r.top,next,
                    p.x-r.left,p.y-r.top);
  InvalidateRect(window,nullptr,FALSE);
}
LRESULT CALLBACK WindowProc(HWND window, UINT message, WPARAM wparam, LPARAM lparam) {
  try {
    switch(message) {
      case WM_NCCREATE: preview=window; return TRUE;
      case WM_ERASEBKGND: return 1;
      case WM_PAINT: {
        PAINTSTRUCT ps{};
        HDC dc=BeginPaint(window,&ps);
        RECT client{}; GetClientRect(window,&client);
        if (client.right>0 && client.bottom>0) {
          HDC buffer=CreateCompatibleDC(dc);
          HBITMAP bitmap=buffer?CreateCompatibleBitmap(dc,client.right,client.bottom):nullptr;
          HGDIOBJ old=bitmap?SelectObject(buffer,bitmap):nullptr;
          if (old && old!=HGDI_ERROR) {
            PaintProof(window,buffer,client);
            BitBlt(dc,0,0,client.right,client.bottom,buffer,0,0,SRCCOPY);
            SelectObject(buffer,old);
          } else { PaintProof(window,dc,client); }
          if (bitmap) DeleteObject(bitmap);
          if (buffer) DeleteDC(buffer);
        }
        EndPaint(window,&ps);
        return 0;
      }
      case WM_SIZE: InvalidateRect(window,nullptr,FALSE); return 0;
      case WM_DPICHANGED: {
        const auto* r=reinterpret_cast<const RECT*>(lparam);
        // An explicit work-area placement already has target-display units.
        if (r && (!proof || !proof->placing)) SetWindowPos(window,nullptr,
            r->left,r->top,r->right-r->left,r->bottom-r->top,SWP_NOZORDER | SWP_NOACTIVATE);
        InvalidateRect(window,nullptr,FALSE);
        return 0;
      }
      case WM_DISPLAYCHANGE:
        if (proof && !MonitorFromWindow(window,MONITOR_DEFAULTTONULL))
          Place(window,OwnerMonitor(proof->owner));
        InvalidateRect(window,nullptr,FALSE);
        return 0;
      case WM_GETMINMAXINFO: {
        auto* m=reinterpret_cast<MINMAXINFO*>(lparam);
        m->ptMinTrackSize.x=MulDiv(320,Dpi(window),96);
        m->ptMinTrackSize.y=MulDiv(260,Dpi(window),96);
        return 0;
      }
      case WM_LBUTTONDOWN: {
        if (!proof) break;
        const POINT p{GET_X_LPARAM(lparam),GET_Y_LPARAM(lparam)};
        const int i=Hit(Panes(window),p);
        if (i>=0) {
          proof->dragging=true; proof->activePane=i; proof->last=p;
          SetCapture(window);
        }
        return 0;
      }
      case WM_MOUSEMOVE: {
        if (!proof || !proof->dragging) break;
        const POINT p{GET_X_LPARAM(lparam),GET_Y_LPARAM(lparam)};
        const auto layout=Panes(window);
        const auto r=layout.panes[proof->activePane];
        if (Valid(r)) {
          proof->view=Pan(proof->view,r.right-r.left,r.bottom-r.top,
                          p.x-proof->last.x,p.y-proof->last.y);
          InvalidateRect(window,nullptr,FALSE);
        }
        proof->last=p;
        return 0;
      }
      case WM_LBUTTONUP:
        if (proof) proof->dragging=false;
        if (GetCapture()==window) ReleaseCapture();
        return 0;
      case WM_CAPTURECHANGED:
        if (proof) proof->dragging=false;
        return 0;
      case WM_LBUTTONDBLCLK:
        if (proof && proof->view.zoom==1.0) SetFit(window);
        else ZoomPointer(window,{GET_X_LPARAM(lparam),GET_Y_LPARAM(lparam)},1);
        return 0;
      case WM_MOUSEWHEEL: {
        if (!proof) break;
        POINT p{GET_X_LPARAM(lparam),GET_Y_LPARAM(lparam)};
        ScreenToClient(window,&p);
        const auto layout=Panes(window);
        const int i=Hit(layout,p);
        if(i>=0) {
          const auto r=layout.panes[i];
          const double scale=Scale(proof->view,r.right-r.left,r.bottom-r.top);
          ZoomPointer(window,p,scale*std::pow(1.2,GET_WHEEL_DELTA_WPARAM(wparam)/120.0));
        }
        return 0;
      }
      case WM_COMMAND:
        switch(LOWORD(wparam)) {
          case kFit: SetFit(window); return 0;
          case kNative: NativeZoom(window); return 0;
          case kNextDisplay: NextDisplay(window); return 0;
          case kClose: DestroyWindow(window); return 0;
        }
        break;
      case WM_KEYDOWN:
        switch(wparam) {
          case VK_ESCAPE: DestroyWindow(window); return 0;
          case 'F': SetFit(window); return 0;
          case '1': NativeZoom(window); return 0;
          case 'M': NextDisplay(window); return 0;
        }
        break;
      case WM_CLOSE: DestroyWindow(window); return 0;
      case WM_NCDESTROY:
        if (window==preview) { preview=nullptr; proof.reset(); }
        break;
    }
  } catch (...) { /* Never allow exceptions across a Win32 callback. */ }
  return DefWindowProcW(window,message,wparam,lparam);
}
std::wstring Caption(const EncodableMap& args, const char* key, const wchar_t* fallback) {
  const auto it = args.find(EncodableValue(std::string(key)));
  const auto* value = it == args.end() ? nullptr : std::get_if<std::string>(&it->second);
  if (!value || value->empty() || value->size() > 1024) return fallback;
  const int size = static_cast<int>(value->size());
  std::wstring caption(size, L'\0');
  const int length = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
      value->data(), size, caption.data(), size);
  if (!length) return fallback;
  caption.resize(length);
  return caption;
}
void InstallMenu(HWND window, const EncodableMap& args) {
  HMENU menu=CreateMenu(), view=CreatePopupMenu();
  if (!menu || !view) {
    if (menu) DestroyMenu(menu);
    if (view) DestroyMenu(view);
    return;
  }
  AppendMenuW(view,MF_STRING,kFit,Caption(args,"fitLabel",L"Fit (F)").c_str());
  AppendMenuW(view,MF_STRING,kNative,L"100% (1)");
  AppendMenuW(view,MF_SEPARATOR,0,nullptr);
  AppendMenuW(view,MF_STRING,kNextDisplay,Caption(args,"moveLabel",L"Move to next display (M)").c_str());
  AppendMenuW(view,MF_SEPARATOR,0,nullptr);
  AppendMenuW(view,MF_STRING,kClose,Caption(args,"closeLabel",L"Close (Esc)").c_str());
  if (!AppendMenuW(menu,MF_POPUP,reinterpret_cast<UINT_PTR>(view),Caption(args,"viewLabel",L"View").c_str())) {
    DestroyMenu(view); DestroyMenu(menu); return;
  }
  const HMENU previous = GetMenu(window);
  if (!SetMenu(window,menu)) DestroyMenu(menu);
  else if (previous) DestroyMenu(previous);
}
EncodableValue Open(HWND owner,const EncodableMap& args) {
  auto get=[&](const char* key)->const EncodableValue* {
    const auto it=args.find(EncodableValue(std::string(key)));
    return it==args.end()?nullptr:&it->second;
  };
  const auto* rendered=get("rendered");
  const auto* original=get("original");
  const auto* bytes=rendered?std::get_if<std::vector<uint8_t>>(rendered):nullptr;
  if (!bytes) throw std::runtime_error("Missing rendered proof");
  auto next=std::make_unique<ProofState>();
  next->owner=owner;
  next->source_label=Caption(args,"sourceLabel",L"Original crop");
  next->proof_label=Caption(args,"proofLabel",L"Rendered proof");
  next->rendered=Decode(*bytes);
  if (original) {
    const auto* source=std::get_if<std::vector<uint8_t>>(original);
    if (!source) throw std::runtime_error("Invalid original proof");
    next->original=Decode(*source);
  }
  if (const auto* live=get("liveToken")) {
    const auto* token=std::get_if<std::string>(live);
    if (!token || token->empty() || token->size()>128 || next->pair())
      throw std::runtime_error("Invalid live preview session");
    next->live_token=*token;
  }
  const auto title=Caption(args,"title",next->pair()?L"OpenReflection \u2014 Detached comparison (snapshot)":
    next->live_token.empty()?L"OpenReflection \u2014 Detached preview (snapshot)":
                               L"OpenReflection \u2014 Live preview (last approved proof)");
  const auto* another=get("anotherDisplay");
  const bool other=another && std::get_if<bool>(another) && std::get<bool>(*another);
  const auto monitors=Monitors();
  const auto ownerMonitor=OwnerMonitor(owner);
  HMONITOR target=ownerMonitor;
  if(other)for(auto monitor:monitors)if(monitor!=ownerMonitor){target=monitor;break;}
  // Decode both inputs before replacing any existing window contents.
  const bool fresh=!preview || !IsWindow(preview);
  if(fresh) {
    WNDCLASSEXW wc{};
    wc.cbSize=sizeof(wc); wc.style=CS_DBLCLKS;
    wc.lpfnWndProc=WindowProc; wc.hInstance=GetModuleHandleW(nullptr);
    wc.hIcon=LoadIconW(wc.hInstance,MAKEINTRESOURCEW(IDI_APP_ICON));
    wc.hCursor=LoadCursorW(nullptr,IDC_ARROW); wc.lpszClassName=kClass;
    if (!RegisterClassExW(&wc) && GetLastError()!=ERROR_CLASS_ALREADY_EXISTS)
      throw std::runtime_error("Could not register preview window");
    proof=std::move(next);
    const HWND created=CreateWindowExW(WS_EX_APPWINDOW,kClass,title.c_str(),
      WS_OVERLAPPEDWINDOW | WS_CLIPCHILDREN,CW_USEDEFAULT,CW_USEDEFAULT,950,750,
      owner,nullptr,wc.hInstance,nullptr);
    if (!created) { proof.reset(); preview=nullptr; throw std::runtime_error("Could not create preview window"); }
    preview=created;
  } else {
    if (GetCapture()==preview) ReleaseCapture();
    proof=std::move(next);
  }
  InstallMenu(preview,args);
  SetWindowTextW(preview,title.c_str());
  if(IsIconic(preview)||(other&&IsZoomed(preview)))ShowWindow(preview,SW_RESTORE);
  if(fresh||other)Place(preview,target);
  ShowWindow(preview,SW_SHOW);
  InvalidateRect(preview,nullptr,FALSE);
  SetForegroundWindow(preview);
  const auto actualMonitor=MonitorFromWindow(preview,MONITOR_DEFAULTTONEAREST);
  const bool onOther=actualMonitor && ownerMonitor && actualMonitor!=ownerMonitor;
  return EncodableValue(EncodableMap{
    {EncodableValue("opened"),EncodableValue(true)},
    {EncodableValue("onOtherDisplay"),EncodableValue(onOther)},
    {EncodableValue("displayCount"),EncodableValue(static_cast<int32_t>(monitors.size()))},
  });
}
// Match the session explicitly: a late update cannot reopen a user-closed
// window or overwrite a frozen comparison. Decode before replacing pixels;
// preserve HWND, monitor placement, viewport, focus and mouse capture.
bool IsLive(HWND owner,const std::string& token) {
  return preview && IsWindow(preview) && proof && proof->owner==owner &&
         !token.empty() && proof->live_token==token;
}
bool UpdateLive(HWND owner,const EncodableMap& args) {
  const auto token=args.find(EncodableValue("liveToken"));
  const auto pixels=args.find(EncodableValue("rendered"));
  if (token==args.end() || pixels==args.end())
    throw std::runtime_error("Missing live proof arguments");
  const auto* id=std::get_if<std::string>(&token->second);
  const auto* bytes=std::get_if<std::vector<uint8_t>>(&pixels->second);
  if (!id || !bytes) throw std::runtime_error("Invalid live proof arguments");
  if (!IsLive(owner,*id)) return false;
  auto next=Decode(*bytes);
  proof->rendered=std::move(next);
  InvalidateRect(preview,nullptr,FALSE);
  return true;
}
}  // namespace

std::unique_ptr<PreviewWindowChannel> RegisterOpenReflectionPreviewWindow(
    flutter::BinaryMessenger* messenger, HWND owner) {
  auto channel=std::make_unique<PreviewWindowChannel>(messenger,
      "org.openreflection/preview_window",&flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler([owner](const auto& call,auto result){
    try {
      if (call.method_name()=="open") {
        const auto* args=std::get_if<EncodableMap>(call.arguments());
        if (!args) throw std::runtime_error("Missing preview arguments");
        result->Success(Open(owner,*args));
      } else if(call.method_name()=="update") {
        const auto* args=std::get_if<EncodableMap>(call.arguments());
        if (!args) throw std::runtime_error("Missing live proof arguments");
        result->Success(EncodableValue(UpdateLive(owner,*args)));
      } else if(call.method_name()=="closeLive") {
        const auto* id=std::get_if<std::string>(call.arguments());
        if (id && IsLive(owner,*id)) DestroyWindow(preview);
        result->Success(EncodableValue(true));
      } else if(call.method_name()=="close") {
        CloseOpenReflectionPreviewWindow(owner); result->Success(EncodableValue(true));
      } else result->NotImplemented();
    } catch(const std::exception& error) {result->Error("preview_window",error.what());}
  });
  return channel;
}
void CloseOpenReflectionPreviewWindow(HWND owner) {
  if (preview && proof && proof->owner==owner && IsWindow(preview)) DestroyWindow(preview);
}
