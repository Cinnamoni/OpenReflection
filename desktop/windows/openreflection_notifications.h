// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "openreflection_recent_files.h"
#include <windows.h>
#include <shobjidl.h>
#include <shlobj.h>
#include <propkey.h>
#include <propvarutil.h>
#include <roapi.h>
#include <windows.ui.notifications.h>
#include <windows.data.xml.dom.h>
#include <wrl/client.h>
#include <wrl/wrappers/corewrappers.h>
#include <string>
#include <vector>

namespace openreflection {
using Microsoft::WRL::ComPtr;
using Microsoft::WRL::Wrappers::HStringReference;
using namespace ABI::Windows::UI::Notifications;
using namespace ABI::Windows::Data::Xml::Dom;

// A closed list of generic localized messages. The method channel accepts
// only a language code, never a file path, filename, image or arbitrary XML.
inline const wchar_t* ExportNotificationText(const std::string& code) {
  if (code=="nb") return L"PNG eksportert";
  if (code=="es") return L"PNG exportado";
  if (code=="fr") return L"PNG export\u00e9";
  if (code=="hi") return L"PNG \u0928\u093f\u0930\u094d\u092f\u093e\u0924 \u0915\u093f\u092f\u093e \u0917\u092f\u093e";
  if (code=="ja") return L"PNG \u3092\u66f8\u304d\u51fa\u3057\u307e\u3057\u305f";
  if (code=="vi") return L"\u0110\u00e3 xu\u1ea5t PNG";
  if (code=="zh") return L"PNG \u5df2\u5bfc\u51fa";
  if (code=="ar") return L"\u062a\u0645 \u062a\u0635\u062f\u064a\u0631 PNG";
  return L"PNG exported";
}
inline std::wstring ExportNotificationXml(const std::string& code) {
  return std::wstring(L"<toast><visual><binding template=\"ToastGeneric\"><text>OpenReflection</text><text>")+
      ExportNotificationText(code)+L"</text></binding></visual><audio silent=\"true\"/></toast>";
}
inline bool NotificationWindowActive() {
  DWORD process=0;
  const HWND foreground=GetForegroundWindow();
  if(foreground) GetWindowThreadProcessId(foreground,&process);
  return process!=0&&process==GetCurrentProcessId();
}

// Windows desktop toast identity (Microsoft Learn: sending a toast notification from the desktop).
// A classic desktop toast requires a real Start menu shortcut carrying the
// same explicit AppUserModelID. Portable copies do not claim this identity
// merely because another installation has a shortcut.
inline bool HasNotificationIdentity() {
  PWSTR process_id=nullptr;
  const HRESULT id_result=GetCurrentProcessExplicitAppUserModelID(&process_id);
  const bool correct=SUCCEEDED(id_result)&&process_id&&
      CompareStringOrdinal(process_id,-1,kOpenReflectionAppId,-1,FALSE)==CSTR_EQUAL;
  CoTaskMemFree(process_id);
  if(!correct)return false;
  PWSTR programs=nullptr;
  const HRESULT folder=SHGetKnownFolderPath(FOLDERID_Programs,KF_FLAG_DEFAULT,nullptr,&programs);
  if(FAILED(folder)||!programs){CoTaskMemFree(programs);return false;}
  const std::wstring shortcut=std::wstring(programs)+L"\\OpenReflection\\OpenReflection.lnk";
  CoTaskMemFree(programs);
  ComPtr<IShellLinkW> link;
  if(FAILED(CoCreateInstance(CLSID_ShellLink,nullptr,CLSCTX_INPROC_SERVER,IID_PPV_ARGS(&link))))return false;
  ComPtr<IPersistFile> persist;
  if(FAILED(link.As(&persist))||FAILED(persist->Load(shortcut.c_str(),STGM_READ)))return false;
  ComPtr<IPropertyStore> store;
  if(FAILED(link.As(&store)))return false;
  PROPVARIANT property;
  PropVariantInit(&property);
  const HRESULT property_result=store->GetValue(PKEY_AppUserModel_ID,&property);
  const bool same_id=SUCCEEDED(property_result)&&property.vt==VT_LPWSTR&&property.pwszVal&&
      CompareStringOrdinal(property.pwszVal,-1,kOpenReflectionAppId,-1,FALSE)==CSTR_EQUAL;
  PropVariantClear(&property);
  if(!same_id)return false;
  std::vector<wchar_t> target(32768),exe(32768);
  const DWORD length=GetModuleFileNameW(nullptr,exe.data(),static_cast<DWORD>(exe.size()));
  if(!length||length>=exe.size()||
      FAILED(link->GetPath(target.data(),static_cast<int>(target.size()),nullptr,SLGP_RAWPATH)))return false;
  return CompareStringOrdinal(target.data(),-1,exe.data(),-1,TRUE)==CSTR_EQUAL;
}
class NotificationApartment {
  HRESULT result_=RoInitialize(RO_INIT_SINGLETHREADED);
 public:
  ~NotificationApartment(){if(SUCCEEDED(result_))RoUninitialize();}
  bool ready()const{return SUCCEEDED(result_);}
};
inline const char* NotificationStatus(IToastNotifier** out) {
  if(!HasNotificationIdentity())return "unavailable";
  ComPtr<IToastNotificationManagerStatics> manager;
  if(FAILED(RoGetActivationFactory(HStringReference(RuntimeClass_Windows_UI_Notifications_ToastNotificationManager).Get(),
      IID_PPV_ARGS(&manager))))return "unavailable";
  ComPtr<IToastNotifier> notifier;
  if(FAILED(manager->CreateToastNotifierWithId(HStringReference(kOpenReflectionAppId).Get(),&notifier)))return "unavailable";
  NotificationSetting setting{};
  if(FAILED(notifier->get_Setting(&setting)))return "unavailable";
  if(setting!=NotificationSetting_Enabled)return "blocked";
  QUERY_USER_NOTIFICATION_STATE state{};
  if(FAILED(SHQueryUserNotificationState(&state)))return "unavailable";
  if(state!=QUNS_ACCEPTS_NOTIFICATIONS)return "blocked";
  if(out)*out=notifier.Detach();
  return "ready";
}
inline const char* NativeNotificationCapability() {
  NotificationApartment apartment;
  if(!apartment.ready())return "unavailable";
  return NotificationStatus(nullptr);
}
inline const char* SubmitExportNotification(const std::string& language) {
  // Recheck both the actual foreground process and the OS notification
  // policy at submission. Do not request OS banners for foreground exports.
  if(NotificationWindowActive())return "foreground";
  NotificationApartment apartment;
  if(!apartment.ready())return "unavailable";
  ComPtr<IToastNotifier> notifier;
  const char* status=NotificationStatus(notifier.GetAddressOf());
  if(std::string(status)!="ready")return status;
  ComPtr<IInspectable> object;
  if(FAILED(RoActivateInstance(HStringReference(RuntimeClass_Windows_Data_Xml_Dom_XmlDocument).Get(),&object)))
    return "failed";
  ComPtr<IXmlDocument> document;
  ComPtr<IXmlDocumentIO> io;
  if(FAILED(object.As(&document))||FAILED(object.As(&io)))return "failed";
  const std::wstring xml=ExportNotificationXml(language);
  if(FAILED(io->LoadXml(HStringReference(xml.c_str(),static_cast<UINT32>(xml.size())).Get())))return "failed";
  ComPtr<IToastNotificationFactory> factory;
  if(FAILED(RoGetActivationFactory(HStringReference(RuntimeClass_Windows_UI_Notifications_ToastNotification).Get(),
      IID_PPV_ARGS(&factory))))return "failed";
  ComPtr<IToastNotification> notification;
  if(FAILED(factory->CreateToastNotification(document.Get(),&notification)))return "failed";
  if(NotificationWindowActive())return "foreground";
  NotificationSetting setting{};
  QUERY_USER_NOTIFICATION_STATE state{};
  if(FAILED(notifier->get_Setting(&setting))||FAILED(SHQueryUserNotificationState(&state)))return "unavailable";
  if(setting!=NotificationSetting_Enabled||state!=QUNS_ACCEPTS_NOTIFICATIONS)return "blocked";
  // A successful Show means submitted, not guaranteed displayed: Windows
  // still decides presentation, Focus Assist, and notification delivery.
  return SUCCEEDED(notifier->Show(notification.Get()))?"submitted":"failed";
}
}  // namespace openreflection
