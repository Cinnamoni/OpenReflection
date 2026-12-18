part of 'main.dart';

bool norwegian=false;
String tr(String text)=>norwegian?(_nb[text]??text):text;
const _nb=<String,String>{
  'Solid colours':'Ensfarget',
  'Clean':'Ren',
  'Detailed':'Detaljert',
  'Automatic':'Automatisk',
  'Perceptual Colour':'Perseptuell farge',
  'Ocean':'Hav',
  'Purple & Pink':'Lilla og rosa',
  'Rose':'Rosa',
  'Soft Portrait':'Mykt portrett',
  'Deep Shadows':'Dype skygger',
  'Velvet':'Fløyel',
  'High Contrast':'Høy kontrast',
  'Pastel':'Pastell',
  'Bright':'Lys',
  'Soft':'Mild',
  'Rich Colour':'Rike farger',
  'Natural':'Naturlig',
  'Vibrant':'Fargesterk',
  'Compare colours':'Sammenlign farger',
  'Brighten dark artwork':'Lysne mørke motiv',
  'Image finish':'Bildeuttrykk',
  'Colours':'Farger',
  'Image type':'Bildetype',
  'Check the preview':'Sjekk forhåndsvisningen',
  'Try a look':'Prøv en stil',
  'Frame your photo':'Tilpass bildet',
  'Next':'Neste',
  'Get started':'Start',
  'Skip':'Hopp over',
  'Getting started':'Kom i gang',
  'Settings':'Innstillinger',
  'Tools':'Verktøy','Quick Edit':'Enkel redigering','Pro Edit':'Avansert redigering',
  'Switch to Quick Edit':'Bytt til enkel redigering','Switch to Pro Edit':'Bytt til avansert redigering',
  'Send':'Send','Confirm editor sends':'Bekreft sending fra redigering','Saved looks':'Lagrede stiler',
  'Smart strength':'Smart styrke','Dithering method':'Rastreringsmetode',
  'Your studio':'Ditt studio','Home':'Hjem','Continue editing':'Fortsett å redigere',
  'Recent projects':'Nylige prosjekter','Create collage':'Lag kollasj','Frame tools':'Rammeverktøy',
  'Calibration and diagnostics':'Kalibrering og diagnostikk','Favourite looks':'Favorittstiler',
  'Projects are saved on this device.':'Prosjektene lagres på denne enheten.',
  'Duplicate':'Lag kopi','Delete':'Slett','Delete project?':'Slette prosjektet?',
  'The photo in your gallery stays unchanged.':'Bildet i galleriet forblir uendret.',
  'Choose photo':'Velg bilde','Continue to send':'Gå til sending','Open Studio':'Åpne studio',
  'Edit':'Rediger','Replace':'Bytt bilde','Undo':'Angre','Redo':'Gjør om','Reset':'Tilbakestill',
  'Done':'Ferdig','Frame':'Utsnitt','Profile':'Profil','Color':'Farge','Dither':'Rastrering',
  'Filter':'Filter','Texture':'Tekstur','Adjust':'Juster','Mixer':'Fargemikser','Looks':'Stiler',
  'Simulation':'Simulering','Selective':'Lokalt','Ideas':'Forslag','History':'Historikk',
  'Start':'Start','Restore':'Gjenopprett','Compare with current':'Sammenlign med gjeldende',
  'Branch into new project':'Fortsett i nytt prosjekt','Fit':'Tilpass','Fill':'Fyll',
  'Faithful':'Tro','Vivid':'Livlig','Smooth':'Myk','Pin A':'Fest A','Clear A':'Fjern A',
  'E Ink preview':'Vis E Ink','Hold for original':'Hold for original','Apply':'Bruk','Cancel':'Avbryt',
  'Brightness':'Lysstyrke','Saturation':'Metning','Contrast':'Kontrast','Sharpness':'Skarphet',
  'Strength':'Styrke','Clarity':'Klarhet','Border':'Kant','Edges':'Kanter','Exposure':'Eksponering',
  'brightness':'Lysstyrke','contrast':'Kontrast','saturation':'Metning','radius':'Radius','feather':'Myk kant',
  'Clear mask':'Fjern maske','Brush':'Pensel','Linear':'Lineær','Radial':'Radiell',
  'Paint on the photo · Soft brush':'Mal på bildet med myk pensel',
  'Drag from full effect toward zero':'Dra fra full effekt mot null',
  'Frame simulation':'Simuler rammen','Lighting':'Belysning','Daylight':'Dagslys','Warm':'Varmt',
  'Cool':'Kaldt','Dim':'Dempet','Viewing distance':'Seeravstand','Pixels':'Piksler',
  'Preview on frame':'Simuler visning','Turn off':'Slå av',
  'Preview only · Uses camera measurements when available':'Kun forhåndsvisning · Bruker tilgjengelige kameramålinger',
  'All':'Alle','Recent':'Nylige','Favourites':'Favoritter','Recommended':'Anbefalt','Ordered':'Ordnet',
  'Artistic':'Kunstnerisk','Other':'Andre','Error diffusion':'Feilspredning','Color calibration':'Fargekalibrering',
  'Search options':'Søk i alternativer','Tap to apply · Hold to enlarge':'Trykk for å velge · Hold for å forstørre',
  'Review photo':'Se over bildet','Send to frame':'Send til rammen','Stop':'Stopp','Preparing…':'Klargjør…',
  'Start sending, then tap the frame.':'Start sendingen og hold telefonen mot rammen.',
  'Tap the NFC corner of your frame':'Hold telefonen mot NFC-hjørnet',
  'Hold the back of your phone against the NFC mark until it vibrates.':'Hold baksiden av telefonen mot NFC-merket til telefonen vibrerer.',
  'Move your phone away from the NFC corner':'Flytt telefonen vekk fra NFC-hjørnet',
  'Connecting to frame':'Kobler til rammen','Sending photo':'Sender bilde','Waiting for the frame':'Venter på rammen',
  'Allow the frame to finish refreshing.':'Vent til rammen er ferdig med oppdateringen.',
  'Create a layout':'Lag et oppsett','Open book':'Åpne bok','Continue reading':'Les videre',
  'Sent photos':'Sendte bilder','Keep sent photos':'Lagre sendte bilder','Save current look':'Lagre gjeldende stil',
  'Six-way test sheet':'Testark med seks varianter','Review calibration chart':'Vis kalibreringskart',
  'Photograph chart':'Ta bilde av kartet','Choose chart photo':'Velg bilde av kartet',
  'Reset camera calibration':'Tilbakestill kamerakalibrering','Advanced adjustments':'Avanserte justeringer',
  'Fast Bluetooth transfer':'Rask Bluetooth-overføring','Start with calibration Off':'Start uten kalibrering',
  'Classic Studio':'Klassisk studio','Compare':'Sammenlign','Use A':'Bruk A','Use B':'Bruk B',
  'Swap and edit A':'Bytt og rediger A','Back':'Tilbake','Thumbnail size':'Miniatyrstørrelse',
};

class _LoadingTile extends StatelessWidget{
  const _LoadingTile();
  @override Widget build(BuildContext context)=>TweenAnimationBuilder<double>(
    tween:Tween(begin:-2.0,end:2.0),duration:const Duration(milliseconds:850),
    builder:(_,v,child)=>DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(
      begin:Alignment(v-1,-1),end:Alignment(v+1,1),
      colors:const [Color(0xff292730),Color(0xff453c50),Color(0xff292730)]))));
}

String _guide(String name){
  if(name=='Perceptual')return norwegian?'Balanserer farger og synlige prikker ved valgt seeravstand.':
    'Balances colour and visible grain at the selected viewing distance.';
  if(name=='Adaptive regional')return norwegian?'Beskytter konturer og jevner ut fargeflater.':
    'Protects outlines and smooths flat fills. Try this for illustrations.';
  if(name=='No Dithering')return norwegian?'Bruker én av seks farger per piksel uten blanding.':
    'Chooses a single pigment per pixel. Gradients may show bands.';
  return switch(_family(name)){
    'Ordered'=>norwegian?'Bruker et regelmessig mønster.':'Uses a regular pattern for even, predictable shading.',
    'Error diffusion'=>norwegian?'Fordeler fargefeil til nabopiksler.':'Passes colour error to nearby dots to smooth gradients.',
    'Artistic'=>norwegian?'Lager et dekorativt mønster.':'Uses a decorative pattern that is visible up close.',
    _=>norwegian?'Forstørr for å se prikkmønsteret.':'Zoom in to inspect the pigment pattern before applying.',
  };
}
