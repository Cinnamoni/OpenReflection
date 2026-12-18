import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Collections classify canonical renderer names',(){
    expect(app.collectionFor('Color','Amethyst 6'),'Illustration');
    expect(app.collectionFor('Profile','Nature'),'Photography');
    expect(app.collectionFor('Dither','Perceptual'),'Everyday');
    expect(app.collectionFor('Dither','Honeycomb'),'Artistic');
    expect(app.collectionFor('Dither','Lab full'),'Technical');
  });
  for(final width in [320.0,412.0,768.0]){
    testWidgets('Tour layout at $width logical pixels',(tester)async{
      tester.view.devicePixelRatio=1;
      tester.view.physicalSize=Size(width,640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),home:const app.WelcomeTour()));
      await tester.pumpAndSettle();
      expect(find.text('Next').hitTestable(),findsOneWidget);
      expect(find.text('Skip').hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
}
