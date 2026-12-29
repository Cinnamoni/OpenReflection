// SPDX-License-Identifier: GPL-3.0-only
#include "openreflection_notifications.h"
#include <string>
int main(){
    using namespace openreflection;
    const auto fallback=ExportNotificationXml("en");
    if(!(fallback.find(L"OpenReflection")!=std::wstring::npos))return 1;
    if(!(fallback.find(L"PNG exported")!=std::wstring::npos))return 1;
    if(!(ExportNotificationXml("C:/private/example.png")==fallback))return 1;
    if(!(ExportNotificationXml("<image src='private'/>")==fallback))return 1;
    if(!(ExportNotificationXml("nb")!=fallback))return 1;
    if(!(fallback.find(L"<image")==std::wstring::npos))return 1;
    // No actual notification or shell registration during headless CI.
    return 0;
}
