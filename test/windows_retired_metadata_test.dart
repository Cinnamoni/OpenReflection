// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  testWidgets('Windows archived proof metadata identifies retired slots without relabelling or changing the image',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,const Size(1280,800));
    final profiles=List<String>.filled(54,'')..[0]='Default'..[34]='Skipper Balanced'
      ..[45]='Skipper Refined'..[53]='Skipper Smooth';
    final colors=List<String>.filled(45,'')..[0]='Off'..[40]='Skipper'..[42]='Skipper Refined'..[44]='Skipper Smooth';
    final calls=<String>[];
    final photos=[
      {'kind':'sent','id':'retired','date':1700000000000,'hash':'retired-proof','size':100,
        'edit':{'Profile':52,'Color':43,'Dither':1}},
      {'kind':'sent','id':'smooth','date':1700000000001,'hash':'smooth-proof','size':100,
        'edit':{'Profile':53,'Color':44,'Dither':1}},
    ];
    final index=jsonEncode({'tags':{},'trash':[],'photos':photos});
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':profiles,'Color':colors,'defaultColor':40,
          'Dither':['Profile default','Serpentine Floyd–Steinberg'],'Mono':['Profile default'],'Texture':['Off'],
          'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'libraryIndex':return index;
        case 'thumb':return f.png;
        case 'libraryBrowse':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-home-library')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    final metadata=find.byKey(const ValueKey('windows-image-metadata'));
    Finder field(String key)=>find.descendant(of:find.byKey(ValueKey('windows-metadata-field-$key')),matching:find.byType(SelectableText));
    Future<void> inspect(String id)async{
      await tester.tap(find.byKey(ValueKey('record-sent/$id')),buttons:2,kind:PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Image metadata'));await tester.pumpAndSettle();
      expect(metadata,findsOneWidget);
    }
    Future<void> close()async{
      final button=find.descendant(of:metadata,matching:find.text('Close'));
      await tester.ensureVisible(button);await tester.tap(button);await tester.pumpAndSettle();
    }
    calls.clear();
    await inspect('retired');
    expect(tester.widget<SelectableText>(field('Profile')).data,app.tr('Unavailable'));
    expect(tester.widget<SelectableText>(field('Color')).data,app.tr('Unavailable'));
    expect(tester.widget<SelectableText>(field('Dither')).data,app.catalogDisplayName('Dither','Serpentine Floyd–Steinberg'));
    await close();
    await inspect('smooth');
    expect(tester.widget<SelectableText>(field('Profile')).data,app.catalogDisplayName('Profile','Skipper Smooth'));
    expect(tester.widget<SelectableText>(field('Color')).data,app.catalogDisplayName('Color','Skipper Smooth'));
    await close();
    expect(calls.where((c)=>['render','draft','saveProject','libraryEdit','libraryPin','libraryAlbum','libraryTrash','libraryReview','libraryProof'].contains(c)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
