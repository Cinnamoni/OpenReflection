// SPDX-License-Identifier: GPL-3.0-only
#ifndef OPENREFLECTION_PREVIEW_WINDOW_H_
#define OPENREFLECTION_PREVIEW_WINDOW_H_
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>
#include <memory>

using PreviewWindowChannel = flutter::MethodChannel<flutter::EncodableValue>;
std::unique_ptr<PreviewWindowChannel> RegisterOpenReflectionPreviewWindow(
    flutter::BinaryMessenger* messenger, HWND owner);
void CloseOpenReflectionPreviewWindow(HWND owner);
#endif
