part of 'main.dart';

const _colourGuides={
  'PhotoPainter':'Match six primary inks using PhotoPainter’s weighted colour and brightness formula.',
  'My Frame':'Correct Standard using the active camera calibration. Change measurements in Settings.',
  'Skipper':'Camera-calibrated Skipper colours with smoother gradients and preserved midtone detail. Try Adaptive regional.',
  'ESP32 Spectra E6':'Use the six BMP colours from shi-314 with local dithering.',
  'Skin Natural':'Soften red and yellow casts while preserving skin detail.',
  'Amber Light':'Enrich gold and orange in warm midtones.',
  'Leaf Green':'Separate yellow greens from deep forest greens.',
  'Petal Pink':'Lift pinks and violets without boosting orange.',
  'Shadow Detail':'Lift dark midtones while holding bright highlights.',
  'Neon Contrast':'Strengthen bright colours above a deep black point.',
  'Poster Colour':'Intensify saturated fills and separate light from dark.',
  'Reduced':'Match difficult Standard colours to nearby mixes of up to three inks.',
  'Adaptive':'Blend six styles across the image using local colour, light and detail.',
  'Imported':'Use your local Spectra 6 .bin colour table.',
  'Standard+':'Open up shadows, retain dark colours and smooth gradients.',
  'Standard':'Original Prism 6 colours with deep shadows and rich reds.',
  'Portrait Soft':'Gentle contrast for warm, natural skin tones.',
  'Landscape':'Stronger greens and blues for foliage, sea and sky.',
  'Cel Colour':'Bold reds, pinks and violets for illustrated artwork.',
  'Pastel Wash':'Light midtones and muted colours for watercolours.',
  'Night Glow':'Lift shadow detail and preserve neon colours.',
};
const _finishNames={'Profile default':'Automatic',
  'Adaptive regional':'Detailed','Adaptive ordered':'Clean','No Dithering':'Solid colours'};
const _simpleTitles={'Profile':'Image type','Color':'Colours','Dither':'Image finish','OLED lift':'Brighten dark artwork','Strength':'Pattern intensity','Clarity':'Detail contrast'};
const _firstFinishes=['Profile default','Adaptive regional','Adaptive ordered',
  'Floyd–Steinberg','Bayer 8 × 8','Atkinson','Sierra-3 RGB','No Dithering','Bayer 16 × 16','Adaptive Gradients','Silk'];

String optionName(String category,String name,bool pro){
  if(pro)return name;
  final names=category=='Dither'?_finishNames:null;
  final alias=names?[name];return alias==null?name:tr(alias);
}
int finishRank(String name,int index){
  final n=_firstFinishes.indexOf(name);
  if(n>=0)return n;
  final group=const ['Error diffusion','Ordered','Other','Artistic'].indexOf(_family(name));
  return 100+math.max(0,group)*1000+index;
}

extension _Labels on _StudioState {
  String sectionName(String key)=>tr(isTableBrightness(key)?'Table brightness':proEdit?key:(_simpleTitles[key]??key));
  String currentName(String key)=>optionName(key,options(key)[values[key]!.toInt()],proEdit);
}

Future<void> playTour(BuildContext context)async{
  await openPage<void>(context,const WelcomeTour());
  await bridge.invokeMethod('setting',{'key':'tourSeen','value':true});
}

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
      (Icons.add_photo_alternate_outlined,'Choose photo','Choose one picture from your phone. You can try edits without changing the original.',
        'Velg et bilde fra mobilen. Du kan prøve ulike endringer uten å endre originalen.'),
      (Icons.crop,'Frame your photo','Fit shows the whole picture. Fill covers the frame. Pinch to zoom and drag to reposition.',
        'Tilpass viser hele bildet. Fyll dekker rammen. Knip for å zoome og dra for å flytte bildet.'),
      (Icons.auto_awesome,'Try a look','The star marks a suggestion for your photo. Tap a preview to apply it. Undo takes you back.',
        'Stjernen viser et forslag for bildet ditt. Trykk på en stil for å bruke den. Angre tar deg tilbake.'),
      (Icons.visibility_outlined,'Check the preview','Try the realistic preview to estimate how colours will look on E Ink. Lighting can change the result.',
        'Prøv realistisk forhåndsvisning for å se hvordan fargene kan se ut på E Ink. Lyset påvirker resultatet.'),
      (Icons.nfc,'Send to frame','Turn on Bluetooth and NFC. Tap Send and hold the back of your phone against the NFC corner until it vibrates.',
        'Slå på Bluetooth og NFC. Trykk på Send og hold baksiden av mobilen mot NFC-hjørnet til den vibrerer.'),
    ];
    final last=page==steps.length-1;
    void close()=>Navigator.pop(context);
    return Scaffold(appBar:AppBar(title:Text(tr('Getting started')),automaticallyImplyLeading:false,
      actions:[TextButton(onPressed:close,child:Text(tr('Skip')))]),
      body:SafeArea(child:Column(children:[
        Expanded(child:PageView.builder(controller:pages,itemCount:steps.length,
          onPageChanged:(i)=>setState(()=>page=i),itemBuilder:(_,i){
            final step=steps[i];
            return Center(child:SingleChildScrollView(padding:const EdgeInsets.all(28),child:Column(children:[
              Container(width:156,height:190,decoration:BoxDecoration(color:surface,
                border:Border.all(color:_accentInk,width:4),borderRadius:BorderRadius.circular(20)),
                child:Icon(step.$1,size:80,color:_accentInk)),
              const SizedBox(height:32),
              Text(tr(step.$2),textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height:14),
              Text(norwegian?step.$4:step.$3,textAlign:TextAlign.center,style:const TextStyle(fontSize:17,height:1.45))
            ])));
          })),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          for(int i=0;i<steps.length;i++)Container(width:i==page?22:8,height:8,margin:const EdgeInsets.all(4),
            decoration:BoxDecoration(color:i==page?_accentInk:_hairline,borderRadius:BorderRadius.circular(6)))
        ]),
        Padding(padding:const EdgeInsets.all(20),child:SizedBox(width:double.infinity,
          child:FilledButton(onPressed:last?close:(){pages.nextPage(duration:const Duration(milliseconds:250),curve:Curves.easeOut);},
            child:Text(tr(last?'Get started':'Next')))))
      ])));
  }
}
