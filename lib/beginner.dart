part of 'main.dart';

const _colourGuides={
  'Ideal':'Experimental optical colour model. Use the Skipper Quality profile for its scene-aware finish. Bypassed for Manga and PC-98.',
  'Skipper Smooth':'Warmer midtones and smooth gradients.',
  'Skipper Refined':'Experimental spectral colour table for hue and brightness. Choose the Skipper Balanced profile for its dedicated finish.',
  'My Frame':'Personal camera measurements. Change measurements in Settings.',
  'Skipper':'Independent Skipper camera calibration with smoother gradients and preserved midtone detail.',
  'Skin Natural':'Soften red and yellow casts while preserving skin detail.',
  'Amber Light':'Enrich gold and orange in warm midtones.',
  'Leaf Green':'Separate yellow greens from deep forest greens.',
  'Petal Pink':'Lift pinks and violets without boosting orange.',
  'Shadow Detail':'Lift dark midtones while holding bright highlights.',
  'Neon Contrast':'Strengthen bright colours above a deep black point.',
  'Poster Colour':'Intensify saturated fills and separate light from dark.',
  'Reduced':'Match base colours to nearby mixes of up to three inks.',
  'Adaptive':'Blend six styles across the image using local colour, light and detail.',
  'Imported':'Use your local Spectra 6 .bin colour table.',
  'Portrait Soft':'Gentle contrast for warm, natural skin tones.',
  'Landscape':'Stronger greens and blues for foliage, sea and sky.',
  'Cel Colour':'Bold reds, pinks and violets for illustrated artwork.',
  'Pastel Wash':'Light midtones and muted colours for watercolours.',
  'Night Glow':'Lift shadow detail and preserve neon colours.',
};
const _simpleTitles={'Profile':'Image type','Color':'Colours','Dither':'Image finish','OLED lift':'Brighten dark artwork','Strength':'Pattern intensity','Clarity':'Detail contrast'};
const _firstFinishes=['Profile default','Adaptive','Adaptive ordered',
  'Floyd–Steinberg','Bayer 8 × 8','Atkinson','Sierra-3 RGB','No Dithering','Bayer 16 × 16','Adaptive Gradients','Silk',_grayDither,_oneBitDither];

// Quick and Pro Edit share one set of names. Keep the old signature for callers.
String optionName(String category,String name,bool pro)=>catalogDisplayName(category,name);
int finishRank(String name,int index){
  if(experimentalDithers.contains(name))return 6000+index;
  final n=_firstFinishes.indexOf(name);
  if(n>=0)return n;
  final group=const ['Error diffusion','Ordered','Other','Artistic'].indexOf(_family(name));
  return 100+math.max(0,group)*1000+index;
}

extension _Labels on _StudioState {
  String sectionName(String key)=>tr(isTableBrightness(key)?'Table brightness':proEdit?key:(_simpleTitles[key]??key));
  String currentName(String key)=>recipeLabel(key,options(key)[values[key]!.toInt()],catalog,values);
}

Future<void> playTour(BuildContext context)async{
  await openPage<void>(context,const WelcomeTour());
  await bridge.invokeMethod('setting',{'key':'tourSeen','value':true});
}

/// The original five-step onboarding tour. Keep it short and independent
/// of the full, searchable Help guide catalog.
class WelcomeTour extends StatefulWidget {
  const WelcomeTour({super.key});
  @override State<WelcomeTour> createState()=>_TourState();
}

class _TourState extends State<WelcomeTour>{
  final pages=PageController();
  int page=0;
  @override void dispose(){pages.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final steps=[
      (Icons.add_photo_alternate_outlined,'Choose photo',_desktop?'Open a picture from your computer. Edits never change the original.':'Choose one picture from your phone. You can try edits without changing the original.'),
      (Icons.crop,'Frame your photo','Fit shows the whole picture. Fill covers the frame. Pinch to zoom and drag to reposition.'),
      (Icons.auto_awesome,'Try a look','The star marks a suggestion for your photo. Tap a preview to apply it. Undo takes you back.'),
      (Icons.visibility_outlined,'Check the preview','Try the realistic preview to estimate how colours will look on E Ink. Lighting can change the result.'),
      if(_desktop)(Icons.save_alt_rounded,'Save to file','Choose Done, review the final image and save a PNG to your computer.')
      else (Icons.nfc,'Send to frame','Turn on Bluetooth and NFC. Tap Send and hold the back of your phone against the NFC corner until the app confirms the tap.'),
    ];
    final last=page==steps.length-1;
    void close()=>Navigator.pop(context);
    return Scaffold(appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,
      centerTitle:_desktop?false:null,title:Text(tr('Getting started')),automaticallyImplyLeading:false,
      actions:[TextButton(onPressed:close,child:Text(tr('Skip')))]),
      body:SafeArea(child:LayoutBuilder(builder:(context,viewport){
        // Preserve the original portrait tour. In a short, wide window put
        // the same framed icon beside the scrollable text, not above it.
        final scale=MediaQuery.textScalerOf(context).scale(16)/16;
        final wide=viewport.maxWidth>=520&&viewport.maxHeight<420||
          _desktop&&viewport.maxWidth>=math.max(740,440*scale);
        Widget next()=>FilledButton(onPressed:last?close:(){
          if(!pages.hasClients)return;
          if(!_decorativeMotionEnabled(context)){pages.jumpToPage(page+1);}
          else{pages.animateToPage(page+1,duration:_motion(context,_Motion.emphasis),curve:_Motion.settle);}
        },child:Text(tr(last?'Get started':'Next'),textAlign:TextAlign.center));
        return Column(children:[
          Expanded(child:PageView.builder(controller:pages,itemCount:steps.length,
            onPageChanged:(i)=>setState(()=>page=i),itemBuilder:(context,i){
              final step=steps[i];
              Widget illustration(double width,double height)=>ExcludeSemantics(child:Container(
                width:width,height:height,decoration:BoxDecoration(color:surface,
                  border:Border.all(color:_accentInk,width:4),borderRadius:BorderRadius.circular(20)),
                child:_StudioIcon(step.$1,size:math.min(80,width*.55),color:_accentInk)));
              Widget copy(TextAlign align)=>Column(
                mainAxisSize:MainAxisSize.min,crossAxisAlignment:wide?CrossAxisAlignment.start:CrossAxisAlignment.center,
                children:[
                  Semantics(header:true,child:Text(tr(step.$2),textAlign:align,style:Theme.of(context).textTheme.headlineSmall)),
                  SizedBox(height:wide?_WinSpace.related:14),
                  Text(tr(step.$3),textAlign:align,style:_desktop?Theme.of(context).textTheme.bodyMedium:
                    const TextStyle(fontSize:17,height:1.45)),
                ]);
              if(wide)return LayoutBuilder(builder:(context,box){
                final height=math.min(190.0,math.max(0.0,box.maxHeight-16));
                return Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:720),
                  child:Padding(padding:const EdgeInsets.symmetric(horizontal:28,vertical:8),
                    child:Row(children:[
                      illustration(height*156/190,height),
                      const SizedBox(width:24),
                      Expanded(child:SingleChildScrollView(
                        key:PageStorageKey('tour-slide-scroll-$i'),child:copy(TextAlign.start))),
                    ]))));
              });
              return Center(child:SingleChildScrollView(
                key:PageStorageKey('tour-slide-scroll-$i'),padding:const EdgeInsets.all(28),
                child:Column(children:[illustration(156,190),const SizedBox(height:32),copy(TextAlign.center)])));
            })),
          _TourPageDots(controller:pages,page:page,count:steps.length,keyPrefix:'tour-dot'),
          if(_desktop)Padding(padding:_WinSpace.panelInsets,child:ConstrainedBox(
            constraints:const BoxConstraints(maxWidth:720),child:SizedBox(width:double.infinity,
              child:Align(alignment:AlignmentDirectional.centerEnd,child:ConstrainedBox(
                constraints:BoxConstraints(minWidth:math.min(140*scale,math.min(360.0,math.max(0.0,viewport.maxWidth-24))),
                  maxWidth:math.min(360.0,math.max(0.0,viewport.maxWidth-24))),child:next())))))
          else Padding(padding:EdgeInsets.symmetric(horizontal:20,vertical:wide?8:20),
            child:SizedBox(width:double.infinity,child:next()))
        ]);
      })));
  }
}

// Getting Started and its illustrated Help pages use the same page-position
// acknowledgement. Read the actual swipe rather than starting a second timer.
class _TourPageDots extends StatelessWidget{
  final PageController controller;
  final int page,count;
  final String keyPrefix;
  const _TourPageDots({required this.controller,required this.page,required this.count,required this.keyPrefix});
  @override Widget build(BuildContext context)=>Semantics(label:'${page+1}/$count',
    child:AnimatedBuilder(animation:controller,builder:(context,_){
      final actual=_decorativeMotionEnabled(context)&&controller.hasClients&&controller.position.hasContentDimensions?
        (controller.page??page.toDouble()):page.toDouble();
      final position=actual.clamp(0.0,count-1.0);
      return Row(mainAxisAlignment:MainAxisAlignment.center,children:[
        for(int i=0;i<count;i++)() {
          final weight=(1-(position-i).abs()).clamp(0.0,1.0).toDouble();
          return Container(key:ValueKey('$keyPrefix-$i'),width:8+14*weight,height:8,
            margin:const EdgeInsets.all(4),decoration:BoxDecoration(
              color:Color.lerp(_hairline,_accentInk,weight),borderRadius:BorderRadius.circular(6)));
        }(),
      ]);
    }));
}
