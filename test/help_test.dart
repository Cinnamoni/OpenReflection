// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls=<MethodCall>[];
  void mockSettings(){
    calls.clear();
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark'};
      if(call.method=='catalog')return {'Profile':['Default'],'Color':['Off','Skipper'],'Dither':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'defaultColor':1};
      if(call.method=='setting')return true;
      return null;
    });
  }
  void viewport(WidgetTester tester,Size size,{double scale=1}){
    tester.view.physicalSize=size;tester.view.devicePixelRatio=1;
    tester.view.padding=const FakeViewPadding(top:24,bottom:24);
    tester.platformDispatcher.textScaleFactorTestValue=scale;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  Future<void> openSettings(WidgetTester tester,{bool nb=false,Brightness brightness=Brightness.dark})async{
    app.norwegian=nb;mockSettings();
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(brightness),home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
  }
  Future<void> visibleTap(WidgetTester tester,Finder item,{Finder? scrollable})async{
    if(item.evaluate().isEmpty)await tester.scrollUntilVisible(item,300,maxScrolls:100,scrollable:scrollable??find.byType(Scrollable).first);
    await tester.ensureVisible(item);await tester.pumpAndSettle();
    await tester.tap(item.hitTestable());await tester.pumpAndSettle();
  }
  tearDown((){messenger.setMockMethodCallHandler(app.bridge,null);app.norwegian=false;});
  const docs=[
    [('first','Send your first photo'),('home','Find your way around Home'),('frame','Fit, Fill and framing'),('transfer','Send and refresh the frame')],
    [('auto','Auto: choose a good result'),('profiles','Profiles and colour styles'),('colours','Colour tables explained'),('dither','Dithering and smooth gradients'),('adjust','Brightness, contrast and detail'),('compare','Preview, compare and history'),('pro','Quick Edit and advanced tools'),('patterns','Pattern controls and experimental finishes'),('local','Colour mixer and local adjustments'),('lab','Lab, test sheets and diagnostics')],
    [('projects','Projects, albums and favourites'),('saved','Saved photos: Favourites and Sent'),('looks','Save and reuse looks'),('collage','Build a photo collage'),('reading','Read and send book pages')],
    [('table_styles','Creative colour table reference'),('calibration','Camera calibration: when and why'),('wizard','Measure a calibration chart'),('lut','Calibration profiles and LUT files')],
    [('settings','Appearance and performance'),('frameprefs','Frame and transfer settings'),('updates','Updates and protecting your work'),('troubleshoot','Troubleshooting checklist')],
  ];
  testWidgets('Help menu contains all 27 illustrated guides; every chapter is readable and navigable',(tester)async{
    viewport(tester,const Size(393,851));await openSettings(tester);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    expect(find.widgetWithText(AppBar,'Help'),findsOneWidget);
    expect(find.text('Getting started'),findsOneWidget);
    final settingsReads=calls.length;
    for(final group in docs){
      await visibleTap(tester,find.text(group.first.$2));
      for(int i=0;i<group.length;i++){
        final (id,title)=group[i];
        final heading=find.byKey(ValueKey('help-title-$id'));
        final scroll=find.byKey(const ValueKey('help-document-scroll'));
        expect(heading,findsOneWidget);expect(tester.widget<Text>(heading).data,title);
        expect(find.text('Illustrations are examples, not actual panel output.'),findsOneWidget);
        // At least one illustrated panel and ordinary text are in the actual article.
        expect(find.byKey(const ValueKey('help-visual')),findsOneWidget);
        final step=find.text('Step by step');
        if(step.evaluate().isEmpty)await tester.scrollUntilVisible(step,150,scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
        await tester.ensureVisible(step);await tester.pumpAndSettle();
        expect(tester.takeException(),isNull,reason:id);
        if(i+1<group.length){
          await visibleTap(tester,find.byKey(const ValueKey('help-next-guide')),
            scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
          final position=tester.state<ScrollableState>(find.descendant(of:scroll,matching:find.byType(Scrollable)).first).position;
          expect(position.pixels,closeTo(0,0.01));
        }else{
          await visibleTap(tester,find.byKey(const ValueKey('help-contents')),
            scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
        }
      }
    }
    expect(calls.length,settingsReads,reason:'Reading articles is offline and read-only');
    expect(tester.takeException(),isNull);
  });
  testWidgets('Help searches full document contents in both languages and restores the category list',(tester)async{
    viewport(tester,const Size(360,780));await openSettings(tester);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final search=find.byKey(const ValueKey('help-search'));
    await tester.enterText(search,'patch detection');await tester.pumpAndSettle();
    final wizard=find.byKey(const ValueKey('help-guide-wizard'));
    expect(wizard,findsOneWidget);expect(find.byKey(const ValueKey('help-guide-first')),findsNothing);
    await visibleTap(tester,wizard);
    expect(find.byKey(const ValueKey('help-title-wizard')),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text,'patch detection');
    await tester.enterText(search,'feltgjenkjenning');await tester.pumpAndSettle();
    expect(wizard,findsOneWidget);
    await tester.enterText(search,'loading the selected image again');await tester.pumpAndSettle();
    final troubleshoot=find.byKey(const ValueKey('help-guide-troubleshoot'));
    expect(troubleshoot,findsOneWidget);expect(wizard,findsNothing);
    await tester.enterText(search,'laste inn valgt bilde på nytt');await tester.pumpAndSettle();
    expect(troubleshoot,findsOneWidget);
    await tester.enterText(search,'fine-grained GitHub token');await tester.pumpAndSettle();
    final updates=find.byKey(const ValueKey('help-guide-updates'));
    expect(updates,findsOneWidget);expect(troubleshoot,findsNothing);
    await tester.enterText(search,'finmasket GitHub-token');await tester.pumpAndSettle();
    expect(updates,findsOneWidget);
    await tester.enterText(search,'blends the pigment dots');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-saved')),findsOneWidget);
    // Search uses Unicode text, so non-Latin queries must not become empty or match everything.
    app.selectAppLanguage('zh');
    await tester.enterText(search,app.tr('Updates and protecting your work'));await tester.pumpAndSettle();
    expect(updates,findsOneWidget);expect(find.byKey(const ValueKey('help-guide-first')),findsNothing);
    app.selectAppLanguage('ar');
    await tester.enterText(search,app.tr('Dithering and smooth gradients'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-dither')),findsOneWidget);
    app.selectAppLanguage('en');
    await tester.enterText(search,'xyznonexistent');await tester.pumpAndSettle();
    expect(find.text('No matching help guides'),findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-first')),findsOneWidget);
    expect(find.text('Getting started'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('All articles fit narrow Bokmål layout at accessibility text size',(tester)async{
    viewport(tester,const Size(320,780),scale:1.8);
    await openSettings(tester,nb:true,brightness:Brightness.light);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    for(final group in docs){
      await visibleTap(tester,find.byKey(ValueKey('help-guide-${group.first.$1}')));
      for(int i=0;i<group.length;i++){
        final scroll=find.byKey(const ValueKey('help-document-scroll'));
        final heading=find.byKey(ValueKey('help-title-${group[i].$1}'));
        expect(heading,findsOneWidget);
        final visual=find.byKey(const ValueKey('help-visual'));
        if(visual.evaluate().isEmpty)await tester.scrollUntilVisible(visual,150,scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
        expect(visual,findsOneWidget);
        expect(tester.takeException(),isNull,reason:group[i].$1);
        final end=find.byKey(ValueKey(i+1<group.length?'help-next-guide':'help-contents'));
        await visibleTap(tester,end,scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
        expect(tester.takeException(),isNull,reason:group[i].$1);
      }
    }
  });
  testWidgets('Help supports Settings search, Bokmål, narrow displays and large text',(tester)async{
    viewport(tester,const Size(320,780),scale:1.8);
    await openSettings(tester,nb:true,brightness:Brightness.light);
    final search=find.byKey(const ValueKey('settings-search'));
    await tester.enterText(search,'Mål et kalibreringsark');await tester.pumpAndSettle();
    final result=find.widgetWithText(ListTile,'Mål et kalibreringsark');
    expect(result,findsOneWidget);
    await visibleTap(tester,result);
    // Settings search highlights the relevant article row inside Help.
    await visibleTap(tester,find.widgetWithText(ListTile,'Mål et kalibreringsark'));
    final scroll=find.byKey(const ValueKey('help-document-scroll'));
    expect(find.byKey(const ValueKey('help-title-wizard')),findsOneWidget);
    expect(find.text('Mål et kalibreringsark'),findsOneWidget);
    final semantics=tester.ensureSemantics();
    try{
      await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
    }finally{semantics.dispose();}
    final warning=find.text('Ikke fotografer hjelpeillustrasjonen. Bruk det ekte testarket som kalibreringsskjermen lager.');
    await tester.scrollUntilVisible(warning,220,scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
    expect(warning,findsOneWidget);expect(tester.takeException(),isNull);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-document-scroll')),findsNothing);
  });
  testWidgets('Help leaves the original interactive tour available',(tester)async{
    viewport(tester,const Size(360,780));await openSettings(tester);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    await visibleTap(tester,find.text('Getting started'));
    expect(find.byType(app.WelcomeTour),findsOneWidget);
    await tester.tap(find.text('Skip'));await tester.pumpAndSettle();
    expect(find.byType(app.WelcomeTour),findsNothing);
    expect(find.text('Send your first photo'),findsOneWidget);
  });
  for(final code in ['en','nb','zh','hi','es','ar','fr','ja','vi']){
    testWidgets('Animation timing help is searchable and readable ($code)',(tester)async{
      viewport(tester,const Size(320,780),scale:1.8);
      app.selectAppLanguage(code);mockSettings();
      final language=app.currentLanguage;
      expect(language.code,code);
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final search=find.byKey(const ValueKey('help-search'));
      final article=find.byKey(const ValueKey('help-guide-troubleshoot'));
      const title="Progress animation looks uneven";
      const body="The neon trail moves continuously around the visible artwork. It is an activity indicator, not a percentage or estimated finish time. Read the separate progress bar and number for completed work. The border briefly glows after success; Android motion settings may make it static. If motion is choppy, long-press Auto after it finishes or the OpenReflection title on Home to open Preview timing. After a direct send, open the three-dot menu › Transfer diagnostics. If available, share the timing report and describe when the stutter occurs.";
      final reads=calls.length;
      expect(search,findsOneWidget,reason:language.code);
      expect(language.strings.containsKey(title),isTrue,reason:language.code);
      expect(language.strings.containsKey(body),isTrue,reason:language.code);
      final heading=app.tr(title),detail=app.tr(body);
      expect(detail,contains(app.tr('Preview timing')));
      expect(detail,contains(app.tr('Transfer diagnostics')));
      await tester.enterText(search,heading);await tester.pumpAndSettle();
      final resultsScroll=find.descendant(of:find.byKey(const PageStorageKey('settings-help')),matching:find.byType(Scrollable)).first;
      if(article.evaluate().isEmpty)await tester.scrollUntilVisible(article,150,scrollable:resultsScroll,maxScrolls:100);
      expect(article,findsOneWidget,reason:language.code);
      await visibleTap(tester,article,scrollable:resultsScroll);
      final step=find.text(heading);
      final scroll=find.descendant(of:find.byKey(const ValueKey('help-document-scroll')),matching:find.byType(Scrollable)).first;
      if(step.evaluate().isEmpty)await tester.scrollUntilVisible(step,200,scrollable:scroll,maxScrolls:100);
      await tester.ensureVisible(step);await tester.pumpAndSettle();
      expect(step,findsOneWidget);
      expect(Directionality.of(tester.element(step)),direction);
      final text=find.text(detail);
      if(text.evaluate().isEmpty)await tester.scrollUntilVisible(text,200,scrollable:scroll,maxScrolls:100);
      await tester.ensureVisible(text);await tester.pumpAndSettle();
      expect(text,findsOneWidget);
      expect(tester.takeException(),isNull,reason:language.code);
      expect(calls.length,reads,reason:'Help stays local and read-only');
    });
  }

  for(final code in ['en','nb','zh','hi','es','ar','fr','ja','vi']){
    for(final guide in [
      ('projects',"Browse large libraries","In Manage, search with words from the title and album in any order. Common Latin accents are optional (cafe matches Café). Hold a shortened album name to see the full name. In Manage or View all for Favourites or Sent, scroll down to reveal Back to top in the toolbar.",'Back to top'),
      ('projects',"Keep your place while organising","Manage and the full Favourites and Sent grids keep the browsed artwork visible when the layout changes or earlier entries disappear. If the artwork itself is removed, the grid keeps a nearby one in view. Moving a project to another album in Manage keeps the current album open if it still contains other projects. Changing the search or sort order starts at the top.",'Manage'),
      ('auto',"Let Auto analyse","Open a photo and tap Auto. The app analyses colours, compares profiles and ink patterns, then verifies candidates. A neon trail circles the visible artwork while the separate progress bar shows completed work. Cancel Auto stops the search without contacting the frame.",'Cancel Auto'),
      ('transfer',"Bluetooth transfers data","Do not repeatedly tap while the frame is connecting or receiving. The neon trail circles the visible artwork; the separate percentage tracks confirmed transfer progress. It can pause near 99% while waiting for acceptance. Stop transfer cancels the attempt; use Retry or Send again when offered.",'Stop transfer'),
      ('colours',"Skin, blush and pinks","The built-in Skipper calibration softens excessive red in skin and helps pink petals stay rose-coloured rather than orange-red. Profiles that use Skipper share this correction without a new profile or LUT. Imported LUT and My Calibration remain separate. The six-ink panel still cannot reproduce every vivid pink.",'Imported LUT'),
    ]){
      testWidgets('Current library, calibration and progress Help is searchable and readable (${code}/${guide.$1})',(tester)async{
        viewport(tester,const Size(320,780),scale:1.8);
        app.selectAppLanguage(code);mockSettings();
        final language=app.currentLanguage;
        expect(language.code,code);
        final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
        await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
          builder:(_,child)=>Directionality(textDirection:direction,child:child!),
          home:const app.Workspace(null,null)));
        await tester.pumpAndSettle();
        await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
        final reads=calls.length;
        expect(language.strings.containsKey(guide.$2),isTrue);
        expect(language.strings.containsKey(guide.$3),isTrue);
        final heading=app.tr(guide.$2),detail=app.tr(guide.$3);
        expect(detail,contains(app.tr(guide.$4)));
        await tester.enterText(find.byKey(const ValueKey('help-search')),heading);await tester.pumpAndSettle();
        final result=find.byKey(ValueKey('help-guide-${guide.$1}'));
        final resultsScroll=find.descendant(of:find.byKey(const PageStorageKey('settings-help')),matching:find.byType(Scrollable)).first;
        if(result.evaluate().isEmpty)await tester.scrollUntilVisible(result,150,scrollable:resultsScroll,maxScrolls:100);
        expect(result,findsOneWidget);
        await visibleTap(tester,result,scrollable:resultsScroll);
        final scroll=find.descendant(of:find.byKey(const ValueKey('help-document-scroll')),matching:find.byType(Scrollable)).first;
        if(guide.$1=='auto'||guide.$1=='transfer'){
          expect(language.strings.containsKey('Neon activity trail'),isTrue);
          final trail=find.byKey(const ValueKey('help-art-neon-trail'));
          if(trail.evaluate().isEmpty)await tester.scrollUntilVisible(trail,150,scrollable:scroll,maxScrolls:100);
          await tester.ensureVisible(trail);await tester.pumpAndSettle();
          expect(trail,findsOneWidget);
          expect(find.text(app.tr('Neon activity trail')),findsOneWidget);
        }
        final step=find.text(heading);
        if(step.evaluate().isEmpty)await tester.scrollUntilVisible(step,180,scrollable:scroll,maxScrolls:100);
        await tester.ensureVisible(step);await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(step)),direction);
        final text=find.text(detail);
        if(text.evaluate().isEmpty)await tester.scrollUntilVisible(text,180,scrollable:scroll,maxScrolls:100);
        await tester.ensureVisible(text);await tester.pumpAndSettle();
        expect(text,findsOneWidget);
        expect(tester.takeException(),isNull);
        expect(calls.length,reads);
      });
    }
  }

}
