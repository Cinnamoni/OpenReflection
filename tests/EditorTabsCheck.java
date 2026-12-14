package org.openreflection.handoff;
class EditorTabsCheck {
 public static void main(String[] args){
  String[] names=EditorTabs.NAMES;
  assert names.length==10&&EditorTabs.ADVANCED==names.length-1;
  assert names[EditorTabs.TEXT].equals("Text");
  assert names[EditorTabs.DETAIL].equals("Detail");
  assert names[EditorTabs.TEXTURE].equals("Texture");
  assert names[EditorTabs.ADVANCED].equals("Advanced");
  for(boolean advanced:new boolean[]{true,false}){
   boolean[] seen=new boolean[names.length];
   for(int[] group:EditorTabs.GROUPS)for(int id:group){
    if(!advanced&&id==EditorTabs.ADVANCED)continue;
    assert !seen[id];seen[id]=true;
    assert !names[id].equals("Draw")&&!names[id].equals("Stickers");
   }
   for(int i=0;i<seen.length;i++)assert seen[i]==(advanced||i!=EditorTabs.ADVANCED);
  }
  System.out.println("Editor rail and menu groups passed");
 }
}
