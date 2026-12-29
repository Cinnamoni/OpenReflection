// SPDX-License-Identifier: GPL-3.0-only
#ifndef OPENREFLECTION_FILE_DIALOG_H_
#define OPENREFLECTION_FILE_DIALOG_H_

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>

#include <memory>

// Owned by FlutterWindow, and removed before its engine is destroyed.
using FileDialogChannel = flutter::MethodChannel<flutter::EncodableValue>;
std::unique_ptr<FileDialogChannel> RegisterOpenReflectionFileDialogs(
    flutter::BinaryMessenger* messenger, HWND owner);

// Windows-only local UI settings, not part of a transferable workspace.
bool RestoreOpenReflectionWindowPlacement(HWND owner);
void SaveOpenReflectionWindowPlacement(HWND owner);

#endif  // OPENREFLECTION_FILE_DIALOG_H_
