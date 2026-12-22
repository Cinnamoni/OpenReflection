part of 'main.dart';



class _LoadingTile extends StatelessWidget{
  const _LoadingTile();
  @override Widget build(BuildContext context)=>TweenAnimationBuilder<double>(
    tween:Tween(begin:-2.0,end:2.0),duration:_motion(context,850),
    builder:(_,v,child)=>DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(
      begin:Alignment(v-1,-1),end:Alignment(v+1,1),
      colors:[_interactive,_lilacWash,_interactive]))));
}

String _guide(String name){
  if(name=='Fractal Adaptive')return tr('Photo patterns shrink around detail. Start with a 16 px maximum.');
  if(name=='Fractal Miniature')return tr('Repeats a silhouette of the photo. Try 24–32 px for clearer copies.');
  if(name=='Fingerprint')return tr('Curved ridges, loops and whorls. Increase Pattern size for wider spacing.');
  if(name=='Kuwahara + Jarvis')return tr('Smooth colour fills before serpentine Jarvis. Adjust Smoothing in the image finish options.');
  if(name=='Serpentine Jarvis')return tr('Wide 12-neighbour diffusion for soft gradients.');
  if(name=='Serpentine Sierra')return tr('Ten neighbours with contour protection for fine detail.');
  if(name=='Spectra Ostromoukhov')return tr('Changes diffusion weights with brightness for six inks.');
  if(name=='Adaptive ordered')return tr('Smooth gradients with fewer white dots in coloured shadows.');
  if(name=='Silk')return tr('Smooths colour noise and softens gradients while protecting strong boundaries.');
  if(name=='Adaptive Gradients')return tr('Blends similar colours within two pixels for smoother gradients and softer edges.');
  if(name=='Adaptive')return tr('Protects outlines and smooths flat fills; damping and sharpening are off in shadows.');
  if(name=='No Dithering')return tr('Chooses a single pigment per pixel. Gradients may show bands.');
  return switch(_family(name)){
    'Ordered'=>tr('Uses a regular pattern for even, predictable shading.'),
    'Error diffusion'=>tr('Passes colour error to nearby dots to smooth gradients.'),
    'Artistic'=>tr('Uses a decorative pattern that is visible up close.'),
    _=>tr('Zoom in to inspect the pigment pattern before applying.'),
  };
}

