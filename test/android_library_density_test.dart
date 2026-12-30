// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart';

void main(){
  test('Android density respects text scaling and caps tablet columns',(){
    int count(DesktopLibraryThumbnailSize size,double scale)=>androidLibraryColumns(360,scale,8,size);
    expect(count(DesktopLibraryThumbnailSize.compact,1),5);
    expect(count(DesktopLibraryThumbnailSize.standard,1),4);
    expect(count(DesktopLibraryThumbnailSize.large,1),2);
    expect(count(DesktopLibraryThumbnailSize.standard,2),2);
    expect(androidLibraryColumns(2000,1,8,DesktopLibraryThumbnailSize.compact),12);
  });
}
