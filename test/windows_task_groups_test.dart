// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  List<List<String>> groups(String menu,List<String> ids,{bool editor=true,bool pro=false})=>
    app.desktopTaskGroups(menu,[for(final id in ids)app.DesktopCommand(id,menu,id)],
      editor:editor,pro:pro,ready:!editor).map((g)=>g.map((c)=>c.id).toList()).toList();

  test('File separates creation, output and navigation without losing new actions',(){
    final ids=['closeTab','save','open','saveProject','collage','futureCommand'];
    expect(groups('File',ids),[['open'],['collage'],['saveProject','save'],['closeTab'],['futureCommand']]);
    expect(groups('File',ids,editor:false).expand((g)=>g),isNot(contains('save')));
    expect(groups('Recent',ids,editor:false),[ids]);
  });
  test('Quick and Pro disclose applicable tools and keep undo beside redo',(){
    expect(groups('Tools',['auto','sectionOptions']),[['auto']]);
    expect(groups('Tools',['auto','sectionOptions'],pro:true),[['auto','sectionOptions']]);
    expect(groups('Edit',['paste','redo','undo','finish']),[['undo','redo'],['paste'],['finish']]);
  });
}
