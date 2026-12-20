import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' show sceneRecipe, migrateLook;
void main(){
  test('Paperlesspaper V3 preserves crop and uses coupled calibration', () {
    const catalog={'Profile':['Default','Standard+','','Paperlesspaper V3'], 'Color':['Off','Standard'], 'Dither':['Profile default'], 'Mono':['Profile default']};
    final edit=sceneRecipe('Paperlesspaper V3',catalog,{'Color':1,'zoom':2,'PC-98':1})!;
    expect(edit['Profile'],3);expect(edit['Color'],0);expect(edit['Dither'],0);expect(edit['PC-98'],0);expect(edit['zoom'],2);expect(migrateLook(edit,catalog),edit);
  });
}
