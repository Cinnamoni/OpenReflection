import 'collage_ink.dart';
import 'package:flutter/foundation.dart' show compute;
import 'collage_store.dart';
import 'dart:io' show Platform;
import 'tap_pairing.dart';
import 'package:qr_flutter/qr_flutter.dart' show QrImageView;
import 'dart:typed_data';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:convert';
import 'desktop_bridge.dart';
import 'desktop_notifications.dart';
import 'desktop_updates.dart';
import 'desktop_proof_analysis.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' as semantics show CustomSemanticsAction;
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/gestures.dart' show GestureBinding,DragStartBehavior,PointerScrollEvent,PointerDeviceKind,kMiddleMouseButton,kPrimaryMouseButton,kLongPressTimeout;
import 'package:flutter/physics.dart' show SpringDescription;
import 'package:flutter/foundation.dart' show listEquals,mapEquals,defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart' show Ticker, TickerProvider, SchedulerBinding;
import 'package:flutter_localizations/flutter_localizations.dart';

import 'editor_history.dart';
import 'editor_render_controller.dart';
import 'project_save_controller.dart';
import 'library_controller.dart';
import 'phone_transfer_controller.dart';
import 'editor_change.dart';
import 'editor_render_budget.dart';
import 'animation_policy.dart';

part 'studio.dart';
part 'settings.dart';
part 'launch.dart';
part 'neon_frame.dart';
part 'operation_mosaic.dart';
part 'collage.dart';
part 'options.dart';
part 'proof.dart';
part 'workbench.dart';
part 'local.dart';
part 'polish.dart';
part 'languages.dart';
part 'lab.dart';
part 'navigation.dart';
part 'beginner.dart';
part 'help.dart';
part 'help_ui.dart';
part 'help_documents.dart';
part 'catalog_names.dart';
part 'catalog_details.dart';
part 'sharing.dart';
part 'organise.dart';

part 'design.dart';
part 'motion.dart';
part 'transfer_motion.dart';
part 'controls.dart';
part 'auto_ui.dart';
part 'auto_suggestions.dart';
part 'desktop_batch.dart';
part 'drawer.dart';
part 'desktop_workspace.dart';
part 'desktop_station.dart';
part 'desktop_compare.dart';
part 'desktop_visual.dart';
part 'desktop_dialog.dart';
part 'desktop_cpu.dart';
part 'desktop_icons.dart';
part 'desktop_commands.dart';
part 'phone_tap.dart';
part 'gallery.dart';
part 'library.dart';
part 'home_groups.dart';
part 'library_sync.dart';
part 'desktop_smart_collections.dart';
part 'collections.dart';
part 'project_state.dart';
part 'audition.dart';
part 'calibration_wizard.dart';
part 'updates.dart';
part 'desktop_update_page.dart';
part 'inspection.dart';
part 'editor_options.dart';
const bridge = StudioBridge(translate:tr);
bool get _desktop => defaultTargetPlatform==TargetPlatform.windows;
String tableBrightnessKey(int id)=>'Table brightness $id';
bool isTableBrightness(String key)=>key.startsWith('Table brightness ');
// Stable colour IDs; retired entries are not exposed.
final tableLevels={
  tableBrightnessKey(35):const [-15,15,0], // Imported
  tableBrightnessKey(39):const [-15,15,-5], // My Frame
  tableBrightnessKey(41):const [-15,15,0], // Ideal
  tableBrightnessKey(42):const [-15,15,0], // Skipper Refined
  tableBrightnessKey(44):const [-15,15,0], // Skipper Smooth
  tableBrightnessKey(40):const [-15,15,0], // Skipper
  for(int id=18;id<=31;id++)tableBrightnessKey(id):const [-15,15,0],
};
final adjustments = {
  ...tableLevels,
  'Edge damping':[-1,1,-1],'Sharpening':[0,1,1],
  'Brightness': [-60,60,0], 'Contrast': [40,160,100],
  'Saturation': [0,200,100], 'Sharpness': [0,100,0], 'Adaptive sharpening':[0,100,0],
  'Clarity': [0,100,0], 'Strength': [0,100,100], 'Shadow cutoff':[16,128,64],
  'Smoothing':[0,100,65], 'Softness':[0,100,35], 'Ideal softening':[0,100,0],
  '1-bit ink':[0,4,0],'1-bit threshold':[0,2,0],'Invert 1-bit':[0,1,0],
};
const details={
  'Edges':[-1,100,-1],'Texture mix':[0,100,55],'Pattern size':[4,32,16],
  'Border':[0,120,0],'Lanczos3':[0,1,1],'PC-98':[0,1,0],'Pixel size':[2,10,4],
  'Red':[-100,100,0],'Yellow':[-100,100,0],'Green':[-100,100,0],'Cyan':[-100,100,0],'Blue':[-100,100,0],'Purple':[-100,100,0],'Shadows':[-100,100,0],'Highlights':[-100,100,0]
};
const pro={'OLED lift':[0,100,0],'Smart strength':[0,1,0],'Exposure':[-20,20,0],'S-curve':[0,100,0],'Lab range':[0,100,0],'Text protection':[0,1,0]};
const categories = {
  'Frame': Icons.crop_rotate_outlined, 'Profile': Icons.auto_awesome_outlined,
  'Looks': Icons.collections_bookmark_outlined, 'Color': Icons.palette_outlined, 'Dither': Icons.grain_outlined,
  'Adjust': Icons.tune_outlined, 'Filter': Icons.filter_vintage_outlined,
  'Mixer': Icons.color_lens_outlined, 'Texture': Icons.layers_outlined, 'Selective':Icons.brush_outlined, 'Simulation':Icons.light_mode_outlined, 'History':Icons.history_outlined, 'Lab':Icons.grid_view_outlined, 'Report':Icons.analytics_outlined,
};
final contrastMode=ValueNotifier<bool>(false);
bool get highContrast=>contrastMode.value;
void main([List<String> arguments=const []]){
  WidgetsFlutterBinding.ensureInitialized();
  final launchArguments=List<String>.unmodifiable(arguments);
  if(defaultTargetPlatform==TargetPlatform.android){
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)
      .catchError((_){/* Keep host defaults if the platform rejects the mode. */}));
  }
  final desktopNavigator=_desktop?GlobalKey<NavigatorState>():null;
  // Decoded photos are much larger than their compressed PNG thumbnails.
  // Bound the non-live Flutter cache; visible proofs retain full resolution.
  PaintingBinding.instance.imageCache
    ..maximumSize=_desktop?16384:128
    ..maximumSizeBytes=(_desktop?_desktopDefaultMemoryMiB:32)*1024*1024;
  runApp(ValueListenableBuilder<bool>(valueListenable:contrastMode,
  builder:(_,contrast,child)=>ValueListenableBuilder<String>(valueListenable:appearance,
  builder:(_,mode,child)=>ValueListenableBuilder<String>(valueListenable:appLanguageCode,
  builder:(_,language,child)=>ValueListenableBuilder<bool>(valueListenable:_proEditorActive,
  builder:(_,proEditor,child)=>ValueListenableBuilder<int>(valueListenable:_desktopVisualRevision,
  builder:(_,visualRevision,child)=>MaterialApp(
  navigatorKey:desktopNavigator,
  debugShowCheckedModeBanner:false,
  theme:studioTheme(_effectiveBrightness,proEditor:proEditor),
  themeAnimationDuration:Duration.zero,
  locale:widgetLocale,
  supportedLocales:widgetLocales,
  localizationsDelegates:GlobalMaterialLocalizations.delegates,
  builder:(_,child){
    final content=_MotionScope(child:Directionality(textDirection:currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr,
      child:_desktop?child??const SizedBox.shrink():
        DisplayFeatureSubScreen(child:Builder(builder:(ctx)=>Theme(
          data:androidCommandFeedback(Theme.of(ctx),animate:_decorativeMotionEnabled(ctx),quiet:_androidQuiet),
          child:child??const SizedBox.shrink())))));
    if(desktopNavigator==null)return content;
    // Focused menus and controls get first refusal. Never pop the app's
    // root, bypass PopScope, or interpret held Escape as multiple closes.
    return Focus(canRequestFocus:false,skipTraversal:true,onKeyEvent:(_,event){
      if(event.logicalKey!=LogicalKeyboardKey.escape)return KeyEventResult.ignored;
      if(event is KeyRepeatEvent)return KeyEventResult.handled;
      final keyboard=HardwareKeyboard.instance;
      final nav=desktopNavigator.currentState;
      if(event is! KeyDownEvent||keyboard.isAltPressed||keyboard.isControlPressed||
          keyboard.isShiftPressed||keyboard.isMetaPressed||nav==null||!nav.canPop()){
        return KeyEventResult.ignored;
      }
      unawaited(nav.maybePop());
      return KeyEventResult.handled;
    },child:content);
  },
  home:Studio(launchArguments:launchArguments),
)))))));
}


class Studio extends StatefulWidget {
  final List<String> launchArguments;
  const Studio({super.key,this.launchArguments=const []});
  @override State<Studio> createState()=>_StudioState();
}

// All geometry is expressed in the same frame pixels as the native renderer.
({Offset position,double zoom}) fillBounds(List source,Map<String,num> settings){
  final rotated=(settings['rotation']!.toInt()~/90).isOdd;
  final w=source[rotated?2:1] as int,h=source[rotated?1:2] as int;
  final innerW=1200-4*settings['Border']!,innerH=1600-4*settings['Border']!;
  final zoom=settings['zoom']!.clamp(1.0,6.0).toDouble();
  final sx=innerW/w,sy=innerH/h;
  final scale=(sx>sy?sx:sy)*zoom;
  double limit(String axis,double overflow){
    final extent=overflow>0?overflow/2:0.0;
    return settings[axis]!.clamp(-extent,extent).toDouble();
  }
  return (position:Offset(limit('x',w*scale-innerW),limit('y',h*scale-innerH)),zoom:zoom);
}

class _StudioState extends State<Studio> with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController snap;
  bool get hasTexture=>original!=null&&(original![0]>=0||(_desktop&&original!.length>4&&original![4] is Uint8List));
  void constrainFill(){
    if(values['fill']!=1||original==null)return;
    final target=fillBounds(original!,values);
    values.addAll({'x':target.position.dx,'y':target.position.dy,'zoom':target.zoom});
  }
  Future<void> releaseFrame()async{
    if(_motion(context,150)==Duration.zero||values['fill']!=1||!hasTexture){render();return;}
    final target=fillBounds(original!,values);
    final from=Offset(values['x']!.toDouble(),values['y']!.toDouble());
    final previous=values['zoom']!.toDouble();
    if((from-target.position).distance<.01&&previous==target.zoom){render();return;}
    void move(){
      final t=Curves.easeOutCubic.transform(snap.value);
      final pos=Offset.lerp(from,target.position,t)!;
      updatePreview(()=>values.addAll({'x':pos.dx,'y':pos.dy,'zoom':previous+(target.zoom-previous)*t}));
    }
    snap.addListener(move);
    try{
      await snap.forward(from:0).orCancel;
      if(mounted)render();
    }on TickerCanceled{
      // A new gesture or edit owns the preview now.
    }finally{snap.removeListener(move);}
  }

  Uint8List? reference;
  Map<String,num>? referenceSettings;
  double split=.5;
  Map catalog={};
  String openingProfile=_skipperRefined;
  bool advanced=false,confirmSend=false,openingTransfer=false;
  bool _proEdit=false,_editorAccentSuspended=false;
  // Windows always exposes the full tool set. Keep the Android preference independent.
  bool get proEdit=>_desktop||_proEdit;
  final desktopGroups=<String,bool>{};
  bool get includeLegacyProfiles=>!_desktop||desktopGroups['Legacy']==true;
  bool cataloguePro(String key)=>proEdit&&(key!='Profile'||includeLegacyProfiles);
  set proEdit(bool value){
    _proEdit=value;
    _publishEditorAccent();
  }
  void _publishEditorAccent(){
    if(identical(_accentOwner,this))_proEditorActive.value=editing&&proEdit&&!_editorAccentSuspended;
  }
  bool openingSelective=false,openingReport=false;
  int historyVisit=0;
  String sliderSection='Adjust';
  String menuProject='';
  PageStorageBucket menuPositions=PageStorageBucket();
  String memoryProject='';
  final adjustmentMemory=<(bool,String),String>{};
  // Session-only UI preferences; never part of an edit or renderer request.
  final optionPanelOffsets=<String,double>{};
  final cataloguePositions=<String,_CataloguePosition>{};
  final optionPanelExpanded=<String,bool>{};
  void resetAndroidPanelMemory(){
    if(_desktop)return;
    optionPanelOffsets.clear();
    optionPanelExpanded.clear();
    adjustmentMemory.clear();
    memoryProject=project;
  }
  Map<String,List<int>> get sliders=>{...adjustments,...details,'OLED lift':pro['OLED lift']!,if(proEdit||advanced)...pro};
  bool openingSettings=false;
  Future<void> studio({String? destination})async{
    if(openingSettings||autoLocked||!foreground)return;
    setState(()=>openingSettings=true);
    final id=project,ticket=generation,wasEditing=editing;
    bool currentVisit()=>mounted&&project==id&&generation==ticket&&editing==wasEditing&&
        !returningHome&&!picking&&!openingTransfer&&!autoLocked&&(ModalRoute.isCurrentOf(context)??true);
    try{
      await saveProject(flush:true);
      if(!currentVisit()||!foreground)return;
      final snap=await snapshot();
      // Preparing Settings may outlive the current foreground visit.
      // Do not open a route after focus is lost; once opened, keep the
      // existing result handling so an explicit saved look is not lost.
      if(!currentVisit()||!foreground)return;
      final workspace=Workspace(snap!=null?values:null,snap,catalog:catalog,
        initialCategory:destination,homeLibrary:values.isEmpty);
      dynamic output;
      if(_desktop&&destination==null&&MediaQuery.sizeOf(context).width>=900){
        output=await _motionActionDialog<dynamic>(context,(ctx)=>
          Dialog(key:const ValueKey('windows-preferences-dialog'),
            insetPadding:const EdgeInsets.all(24),
            clipBehavior:Clip.antiAlias,
            child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1000,maxHeight:780),
              child:workspace)),conserveMotion:false,barrierDismissible:false);
      }else{
        output=await openPage(context,workspace,waitForExit:true);
      }
      if(!currentVisit())return;
      savedShelfVersion++;
      libraryPhotoPreviews.clear();
      optionCache.clear();miniatures.clear();ideas=[];suggested=-1;
      await load();
      if(!currentVisit())return;
      if(reference==null&&referenceSettings!=null)await refreshPinnedProof();
      if(!currentVisit())return;
      if(values.isEmpty&&(output=='library-favourites'||output=='library-sent')){
        setState(()=>homeShelf=output=='library-favourites'?1:2);
        await libraryManager();
        return;
      }
      if(output=='myFrame'&&values.isNotEmpty&&_colourId(39,catalog['Color'])==39){
        change({'Color':39,'paper':1});
      }else if(output is Map){
        // Migration already validates a supplied colour index. A partial
        // saved look can omit Color entirely and should retain the current one.
        final preset=migrateLook(output,catalog,current:values)..removeWhere((key,_)=>_framing.contains(key));
        setState(()=>editing=true);
        change({for(int i=0;i<27;i++)'mix$i':0,...preset});
      }else if(values.isNotEmpty){render();}
    }finally{if(mounted)setState(()=>openingSettings=false);}
  }
  Map<String,num> values={};
  final _edits=EditorHistory();
  List<_Edit> get future=>_edits.future;
  int suggested=-1;
  bool didTour=false,launching=true,launchClaimResolved=false,launchStarted=false;
  bool sharedImportChecked=false,receivingShared=false,sharedImportPaused=false;
  bool initialProjectsRequested=false;
  String? openingLaunchDocument;
  late final AnimationController flight;
  Future<void> claimLaunch()async{
    // Native Android makes the claim once per cold process, including when
    // an Activity/engine is recreated while returning to an existing task.
    Object? allow;
    try{allow=await bridge.invokeMethod<Object?>('claimLaunchAnimation');}
    on PlatformException{/* Older hosts allow the Dart startup once. */}
    on MissingPluginException{/* Older hosts allow the Dart startup once. */}
    if(!mounted||!launching)return;
    launchClaimResolved=true;
    if(allow==false){finishLaunch();return;}
    startLaunchIfReady();
  }
  void startLaunchIfReady(){
    if(!mounted||!launching||launchStarted||!launchClaimResolved||!motionSettingsKnown||!foreground)return;
    if(!_decorativeMotionEnabled(context)){finishLaunch();return;}
    launchStarted=true;
    flight.forward();
  }
  void finishLaunch(){
    if(!mounted||!launching)return;
    flight.stop();
    setState(()=>launching=false);
    if(foreground)maybeTour();
  }
  Future<void> maybeTour()async{
    if(mounted&&foreground&&!launching&&sharedImportChecked&&hardware!=null&&hardware!=''&&catalog['showTour']==true&&values.isEmpty&&!didTour){
      didTour=true;
      await playTour(context);
    }
  }
  String? hardware;
  bool changingLanguage=false;
  bool startupFailed=false;
  Timer? ideaTimer;
  // Background suggestions are optional. A native cancellation may fail
  // while Android changes activity state; the foreground operation must
  // still continue and stale suggestions are already generation-checked.
  void cancelIdeas(){
    ideaTimer?.cancel();
    unawaited(bridge.invokeMethod<void>('cancelIdeas').catchError((Object _){}));
  }
  bool foreground=true;
  bool get canSuggest=>mounted&&foreground&&editing&&ready&&!analysing&&!dragging;
  void scheduleIdeas(){
    ideaTimer?.cancel();
    if(economy||!canSuggest||ideas.isNotEmpty&&ideaKey==ideasFor)return;
    final ticket=generation;
    ideaTimer=Timer(const Duration(milliseconds:750),(){
      if(canSuggest&&ticket==generation)prepareIdeas(ticket);
    });
  }
  String ideasFor='';
  List<_Edit> ideas=[];
  final miniatures=<String,Uint8List>{};
  final optionCache=<String,Uint8List>{};
  String project='';
  String? homeOpenedProject;
  bool homeAwaitingProof=false,homeNavigationRequest=false;
  // Home is prepared behind the still-live editor. Keep its normal palette
  // and input lock until the outgoing page and native source have retired.
  bool homeReturnPrepared=false;
  Completer<void>? homeReturnMotion;
  bool get homeVisualReady=>homeNavigating||homeReturnPrepared;
  void completeHomeReturn(){
    final pending=homeReturnMotion;
    if(pending!=null&&!pending.isCompleted)pending.complete();
  }
  bool get homeNavigating=>homeNavigationRequest||(editing&&homeOpenedProject==project);
  int homeDecodeTicket=0;
  final _saves=ProjectSaveController();
  int desktopSaveRevision=0;
  final desktopSaveNotice=ValueNotifier<(String,String)>(('',''));
  Uint8List? completedThumbnail;
  int thumbnailGeneration=-1;
  int? thumbnailToken;
  List projects=[];
  bool projectsLoading=true,projectsFailed=false;
  int projectRefreshEpoch=0;
  final projectPreviews=_ProjectPreviews();
  int homeShelf=0, savedShelfVersion=0;
  bool openingLibrary=false;
  final libraryOrders=<int,String>{};
  final libraryFilters=<int,Map<String,String>>{};
  final libraryPhotoPreviews=_SavedThumbnailCache(64);
  final homeSavedCaches=[_HomeSavedCache(true),_HomeSavedCache(false)];
  final homeBookmarks=List.generate(3,(_)=>_HomeShelfBookmark());
  Map looksBank={};
  Map tags={};
  final checkpoints=<_Edit>[];
  List<_Edit> get history=>_edits.past;
  final shelf=_Shelf();
  bool showOriginal=false;
  Timer? originalTimeout;
  DesktopWorkspaceLayout desktopLayout=const DesktopWorkspaceLayout();
  int desktopLayoutRevision=0;
  DesktopWorkspaceLayout? stationCustom;
  bool stationHistory=false,stationChanges=false,stationNames=false,stationSort=false;
  double stationHistoryHeight=210;
  final stationSelection=<String>{};
  String? stationAnchor;
  final stationProofKey=GlobalKey();
  String stationView='Rendered';
  Uint8List? stationRaster;
  int stationRequest=0,stationRevision=-1;
  String? stationCatalog;
  bool stationReviewing=false,stationFavourites=false,stationComfort=false;
  final stationExports=<String>{};
  final stationBookmarks=<String,String>{};
  int stationHover=0;
  Uint8List? stationHoverBytes;
  int stationHoverRevision=-1;
  final desktopRecentCommands=DesktopCommandHistory();
  bool desktopRecentCommandsRestored=false;
  Map<String,String> desktopShortcutOverrides={};
  bool desktopShortcutsRestored=false,desktopShortcutsSaving=false;
  List<String> desktopFavouriteIds=[];
  bool desktopFavouritesRestored=false,desktopFavouritesSaving=false;
  DesktopToolbarPreferences desktopToolbar=const DesktopToolbarPreferences();
  bool desktopToolbarRestored=false,desktopToolbarSaving=false;
  bool switchingEditorMode=false;
  bool desktopFocusMode=false;
  final desktopToolFocus=FocusScopeNode(debugLabel:'Editor tools');
  final desktopCanvasFocus=FocusScopeNode(debugLabel:'Editor canvas');
  final desktopPropertyFocus=FocusScopeNode(debugLabel:'Editor properties');
  final desktopToolsAnchor=GlobalKey(debugLabel:'Editor Tools menu');
  final desktopToolsMenu=MenuController();
  final desktopWorkspaceKey=GlobalKey(debugLabel:'Desktop editor workspace');
  bool desktopOptionsVisible=false;
  bool desktopHistoryVisible=false,desktopSnapNavigation=false;
  _Edit? desktopAdjustmentClipboard;
  // Home and the destination coexist during the artwork handoff.
  late final homeMenus=_DesktopMenus();
  late final editorMenus=_DesktopMenus();
  final desktopBatchStorage=PageStorageBucket();
  final desktopLibraryOffsets=<int,double>{};
  int? desktopLibraryTab;
  final desktopTabs=<String,int>{};
  int desktopTabSequence=0;
  ({int generation,Offset corner,Offset origin,double zoom,double factor,Offset delta})? desktopCropDrag;
  String? desktopLivePreviewToken,desktopLivePreviewProject;
  bool desktopFullscreen=false,desktopFullscreenChanging=false,desktopFocusBeforeFullscreen=false;
  int drawerLevel=1;
  double? drawerDrag;
  bool get folded=>drawerLevel==0;
  set folded(bool value){drawerLevel=value?0:1;drawerDrag=null;}
  bool inspectMode=false;
  String tab='Frame',adjust='Brightness';
  bool sliderPointer=false;
  bool _editing=false;
  bool get editing=>_editing;
  set editing(bool value){
    _editing=value;
    if(!value)desktopOptionsVisible=false;
    if(!value&&desktopFullscreen){
      // Navigation may occur inside setState; release native fullscreen
      // after that synchronous state transition has finished.
      scheduleMicrotask(()=>unawaited(desktopSetFullscreen(false)));
    }
    _publishEditorAccent();
  }
  bool busy=false,picking=false,failed=false,returningHome=false,finishingEditor=false;
  bool savingBookmark=false;
  Uint8List? proof;
  final _renders=EditorRenderController();
  int generation=0;
  double startZoom=1;
  bool? scaleGestureFraming;
  int? scaleGestureGeneration;
  Offset origin=Offset.zero, anchor=Offset.zero;
  bool get proofReady=>!busy&&!failed&&!picking&&!returningHome&&!finishingEditor&&(proof!=null||texture!=null);
  bool get ready=>proofReady&&!autoLocked;
  bool analysing=false,autoPresentPending=false,autoRetryPending=false,openingAutoResults=false;
  bool get autoLocked=>analysing||autoPresentPending;
  double progress=0;
  final desktopAutoClock=Stopwatch();
  int autoRun=0,autoStep=0,autoCount=0,autoWidth=0;
  Timer? autoProgressTimer;
  Duration? autoExpectedInterval;
  bool autoVisualFinishing=false;
  int autoCompletedRun=-1; // Presentation only: never mark a cancelled or failed run complete.
  _AutoResults? autoResults,savedSuggestions;
  bool reviewAuto=false,learnAuto=false,savingAutoPreferences=false;
  List<double> frameBias=const [0,0,0];
  List<double> autoBias=List.filled(6,0.0);
  String autoPreference='Balanced',autoSpeed='Thorough',renderBudget='Balanced';
  bool constrained=false;
  bool get economy=>constrained||renderBudget=='Power saving';
  bool get motionConserve=>_visualConserve(economy);
  bool motionSettingsKnown=false;
  void motionChanged(){if(mounted)setState((){});}
  Future<void> refreshBudget()async{
    try{
      final low=await bridge.invokeMethod<bool>('refreshBudget');
      if(mounted&&low!=null&&low!=constrained)setState(()=>constrained=low);
      if(_animationPolicy.mode!=null){
        final pressure=await bridge.invokeMethod<bool>('refreshMotionBudget');
        if(mounted&&pressure!=null)_updateMotionPressure(pressure);
      }
    }on PlatformException{/* Keep the last budget if the device is unavailable. */}
    on MissingPluginException{/* Older hosts do not publish separate motion pressure. */}
  }
  Set<String> autoLocks={'Framing'};
  Future<void> smartAuto()async{
    assert((){if(_desktop)debugPrint('TIMING ACTIVATION TRACE: ${StackTrace.current.toString().split('\n').take(12).join('\n')}');return true;}());
    if(_desktopTimingOpen||!ready||savingAutoPreferences||openingAutoResults||!editing||ModalRoute.isCurrentOf(context)!=true)return;
    final ticket=generation;
    cancelIdeas();
    final run=++autoRun;
    if(_desktop)desktopAutoClock..reset()..start();
    final fast=autoSpeed=='Fast',balanced=autoSpeed=='Balanced';
    final limited=fast||balanced&&economy;
    final preference=autoPreference,locks={...autoLocks},originalSettings={...values};
    autoProgressTimer?.cancel();
    ScaffoldMessenger.of(context).clearSnackBars();
    setState((){
      analysing=true;autoPresentPending=false;autoRetryPending=false;autoResults=null;autoVisualFinishing=false;
      progress=0;autoWidth=0;autoStep=autoCount=0;drawerDrag=null;
      originalTimeout?.cancel();showOriginal=false;lensPoint=null;lensTicket++;
      autoExpectedInterval=null;
    });
    try{
      final rows=await bridge.invokeListMethod<dynamic>('smartImage');
      if(!mounted||!editing||ticket!=generation||run!=autoRun||rows==null||rows.isEmpty)return;
      Map<String,num> settings(Map row){
        final result={...defaults,
          for(final k in values.keys)if(_framing.contains(k)||k.startsWith('@')||isTableBrightness(k)) k:values[k]!,
          for(final k in sliders.keys)if(row[k] is num) k:row[k] as num};
        int index(String key,String name){
          final id=(catalog[key] as List).indexOf(name);
          if(id<0)throw StateError('Missing $name');
          return id;
        }
        result['Profile']=index('Profile',row['profile']);
        result['Color']=values['Color']==0?0:index('Color',row['color']);
        result['Dither']=0;
        return result;
      }
      // Keep the user's framing, local edits and calibration Off decision.
      // Only references resolved against this device's catalogue are eligible.
      final candidates=<Map<String,num>>[];
      final seen=<String>{};
      final reserved=<int>[];
      void addDraft(Map<String,num> draft,{bool reserve=false}){
        // Candidate zero is the actual current edit, even for a saved
        // project. Only resolve new candidates against the active catalogue.
        if(candidates.isNotEmpty)draft=suggestionRecipe(catalog,draft);
        draft=autoLockedDraft(draft,originalSettings,locks);
        if(!seen.add(autoDraftKey(draft)))return;
        if(reserve)reserved.add(candidates.length);
        candidates.add(draft);
      }
      final profiles=catalog['Profile'] as List;
      final colours=catalog['Color'] as List;
      final analysis=rows.first as Map;
      final illustration=analysis['illustration']==true||analysis['profile']=='Anime';
      final mono=analysis['mono']==true||analysis['profile']=='Manga';
      final text=mono||analysis['text']==true;
      final autoScene=preference=='Night'?'night':preference=='Illustration'?'illustration':analysis['color']=='Night Glow'?'night':
          analysis['profile']=='Seascape'?'seascape':
          illustration||analysis['profile']=='Cel Shade'||analysis['profile']=='Manga'?'illustration':'general';
      final violet=analysis['violet']==true;
      void add(Map<String,num> base,{String? profile,String? colour,String? mode,
          int? strength,bool smart=false,int? smoothing,int? sharpen}){
        final p=profile==null?base['Profile']!.toInt():profiles.indexOf(profile);
        if(p<0||!_profiles.contains(profiles[p]))return;
        final modes=catalog[profiles[p]=='Manga'?'Mono':'Dither'] as List;
        final d=mode==null?0:modes.indexOf(mode);
        final c=colour==null||values['Color']==0?base['Color']!.toInt():colours.indexOf(colour);
        if(c<0||d<0||d>=modes.length||modes[d]=='')return;
        final candidate=<String,num>{...base,'Profile':p,'Dither':d,'Color':c,
          'Smart strength':smart?1:0,
          if(strength!=null)'Strength':strength,
          if(sharpen!=null)'Adaptive sharpening':sharpen,
          if(mode=='Kuwahara + Jarvis')'Smoothing':smoothing??base['Smoothing']!,
          if(mode=='Fractal Adaptive')'Pattern size':16,
        };
        addDraft(candidate);
      }
      final primary=settings(analysis);
      if(!mono){
        // Keep a neutral reference, but avoid compounding lightening and desaturation.
        primary['Saturation']=math.max(112,primary['Saturation']!);
        primary['Contrast']=math.max(104,primary['Contrast']!);
      }
      addDraft({...values},reserve:true);
      if(!text)for(final draft in skipperAutoDrafts(catalog,{...primary,'Color':values['Color']!})){
        addDraft(draft,reserve:true);
      }
      // Reserve a neutral reference with the same framing and local corrections.
      add({...defaults,for(final k in values.keys)
        if(_framing.contains(k)||k.startsWith('@'))k:values[k]!,
        if(values['Color']==0)'Color':0});
      for(final item in rows){
        final row=item as Map;
        final base=settings(row);
        if(!mono){
          base['Saturation']=math.max(110,base['Saturation']!);
          base['Contrast']=math.max(103,base['Contrast']!);
        }
        add(base);
        add(base,mode:'Adaptive');
        add(base,mode:'Adaptive ordered');
        if(!mono)add(base,profile:row['profile']=='Default'?'Nature':'Default');
        if(illustration||violet)add(base,profile:'Cel Shade',strength:100);
      }
      for(final mode in ['Adaptive','Adaptive ordered','Adaptive Gradients','Silk']){
        add(primary,mode:mode,smart:true);
      }
      if(!text){
        if(values['Color']!=0){
          final tailored=sceneRecipe(illustration?_animeOptimized:_photosOptimized,catalog,primary);
          if(tailored!=null)addDraft(tailored);
        }
        add({...primary,'Saturation':105,'Contrast':102,'Brightness':0,'Sharpness':0,
          'Adaptive sharpening':5,'Clarity':3},mode:'Silk',strength:100);
        // Each scene gets one complete first-pass draft, then competes
        // for the same shortlist and final five slots as other candidates.
        for(final name in _sceneRecipes.keys){
          if(_archived(catalog,'Profile',name))continue;
          final recipe=sceneRecipe(name,catalog,primary);
          // Keep the old city-light technique as an Auto-only Classic draft,
          // without offering a second named Neon profile.
          if(recipe!=null){
            if(name=='City Lights')recipe['Profile']=profiles.indexOf('Default');
            if(recipe['Profile']!>=0)addDraft(recipe);
          }
        }
        if(analysis['skinNatural']==true&&values['Color']!=0){
          final portrait=<String,num>{...primary,'Saturation':102,'Contrast':101,
            'Brightness':0,'Clarity':6,'Adaptive sharpening':10};
          for(final mode in ['Adaptive Gradients','Adaptive']){
            add(portrait,profile:'People',colour:'Skin Natural',mode:mode,smart:true);
          }
        }
        if(analysis['profile']=='Seascape'){
          add(primary,colour:'Reduced');
          add(primary,colour:'Reduced',mode:'Serpentine Jarvis');
        }
        add(primary,colour:'Adaptive');
        add(primary,colour:'Skipper',sharpen:0);
        if(analysis['mixed']==true||illustration){
          add(primary,colour:'Adaptive',mode:'Adaptive ordered',smart:true);
        }
        if(illustration||violet){
          add(primary,profile:'Anime',colour:'Cel Colour');
          add(primary,profile:'Cel Shade',colour:'Adaptive');
          add(primary,profile:'Cel Shade',mode:'Kuwahara + Jarvis',smoothing:65);
          add(primary,profile:'Cel Shade',mode:'Fractal Adaptive');
          if(violet)add(primary,profile:'Default',colour:'Cel Colour');
        }
        if(analysis['gradient']==true)add(primary,mode:'Gradient');
        add(primary,mode:'Kuwahara + Jarvis');
        add(primary,mode:'Tetrahedral');
      }else{
        add(primary,profile:'Default',mode:'No Dithering');
        if(mono){
          add(primary,profile:'Manga',mode:'Bayer 8 × 8');
          final gray=sceneRecipe(_grayscaleProfile,catalog,primary);
          if(gray!=null)addDraft(gray);
        }
      }
      for(final mode in ['Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov',
          'Floyd–Steinberg','Atkinson','Bayer 8 × 8']){
        add(primary,mode:mode);
      }
      final rich=<String,num>{...primary,
        if(!mono)'Saturation':illustration?140:130,
        'Contrast':math.max(112,primary['Contrast']!),
        'Brightness':math.min(0,primary['Brightness']!)};
      for(final base in [primary,rich]){
        add(base,mode:'Serpentine Jarvis',strength:100);
        add(base,mode:'Adaptive ordered',strength:100);
        add(base,mode:'Bayer 8 × 8',strength:100);
        add(base,mode:'Bayer 16 × 16',strength:100);
        add(base,mode:'Kuwahara + Jarvis',smoothing:85,sharpen:0);
        add(base,mode:'Atkinson',strength:95);
      }
      add(rich);
      if(!locks.contains('Framing')){
        for(final fill in [0,1]){
          addDraft({...primary,'fill':fill,'zoom':1,'x':0,'y':0});
        }
      }
      String family(int id){
        final v=candidates[id];
        final modes=catalog[profiles[v['Profile']!.toInt()]=='Manga'?'Mono':'Dither'] as List;
        final name=modes[v['Dither']!.toInt()] as String;
        return name=='Adaptive ordered'?'Ordered':_family(name);
      }
      // Screen at 150 px, check a diverse shortlist at 300 px, then
      // re-render finalists at comparison resolution.
      final ranked=<_AutoRank>[];
      final criteria=<int,List<double>>{};
      bool current()=>mounted&&editing&&ticket==generation&&run==autoRun;
      final cadence=OperationCadence(),stepClock=Stopwatch();
      bool batchSupported=true;
      int batchSize(int width)=>!batchSupported?1:width==150?8:width==300?4:2;
      int replyUnits(int width,int remaining)=>math.max(1,math.min(remaining,batchSize(width)));
      void beginStage(int width,int count){
        autoProgressTimer?.cancel();
        // Before the first result of a new resolution, approximate its
        // per-draft cost from the previous width's measured pixel throughput.
        // Actual timings replace the estimate as soon as the new stage reports.
        final prior=cadence.estimate(1);
        final ratio=autoWidth>0?width/autoWidth:1.0;
        final firstEstimate=prior==null?null:Duration(microseconds:
          (prior.inMicroseconds*ratio*ratio*replyUnits(width,count)).clamp(0.0,12e6).round());
        cadence.reset();
        setState((){
          autoWidth=width;autoCount=count;autoStep=0;autoExpectedInterval=firstEstimate;
        });
      }
      void reportStep(int step,double fraction,{Duration? elapsed,required int nextReplyUnits}){
        cadence.observe(elapsed??stepClock.elapsed);
        // Progress is reported in replies, not individual native scores.
        // Animate only the confirmed extent over the next reply interval.
        autoExpectedInterval=cadence.estimate(nextReplyUnits.toDouble());
        autoStep=step;progress=fraction;
        // Native scoring can complete many small drafts per second. Limit
        // editor rebuilds while the vsync animation remains independent.
        if(step==1){setState((){});return;}
        if(autoProgressTimer?.isActive==true)return;
        autoProgressTimer=Timer(const Duration(milliseconds:80),(){
          if(current()&&analysing)setState((){});
        });
      }
      Map<String,dynamic> scoreArgs(int id,int width)=>{...candidates[id],
        'previewWidth':width,'autoMetrics':true,'autoScene':autoScene,
        if(width==1200)'autoNative':true,
        if(width!=1200)'autoDetails':true};
      Future<List<List<num>?>> scoreBatch(List<int> ids,int width)async{
        if(batchSupported&&ids.length>1){
          try{
            final rows=await bridge.invokeListMethod<dynamic>('scorePreviewBatch',{
              'previewWidth':width,'candidates':[for(final id in ids)scoreArgs(id,width)],
            });
            if(rows!=null&&rows.length==ids.length){
              return [for(final row in rows)row is List&&row.every((n)=>n is num)?row.cast<num>():null];
            }
            if(!current())return [];
          }on MissingPluginException{/* Older native hosts use individual scores. */}
          on PlatformException{/* A failed batch can be retried individually. */}
          batchSupported=false;
        }
        final results=<List<num>?>[];
        for(final id in ids){
          if(!current())return [];
          results.add(await bridge.invokeListMethod<num>('scorePreview',scoreArgs(id,width)));
        }
        return results;
      }
      Future<void> evaluate(List<int> ids,int width,double start,double share)async{
        ranked.clear();
        beginStage(width,ids.length);
        for(int i=0;i<ids.length;){
          if(!current())return;
          final batch=ids.sublist(i,math.min(ids.length,i+batchSize(width)));
          stepClock..reset()..start();
          final rows=await scoreBatch(batch,width);
          stepClock.stop();
          if(!current())return;
          if(rows.length!=batch.length)throw StateError('Incomplete Auto scoring batch');
          final elapsed=Duration(microseconds:stepClock.elapsedMicroseconds~/batch.length);
          for(int j=0;j<batch.length;j++){
            final id=batch[j],metrics=rows[j];
            if(metrics!=null&&(metrics.length==3||metrics.length==9)&&metrics.every((n)=>n.isFinite)){
              if(metrics.length==9)criteria[id]=metrics.skip(3).map((n)=>n.toDouble()).toList();
              final quality=autoPreferenceScore(preference,metrics[0].toDouble(),criteria[id]??const [],vivid:metrics[2].toDouble());
              final shift=learnAuto?framePreferenceShift(frameBias,candidates[id],criteria[id]):0.0;
              ranked.add((id:id,score:(personalScore(quality,criteria[id])+shift).clamp(0,100).toDouble(),smooth:metrics[1].toDouble(),
                vivid:metrics[2].toDouble(),family:family(id)));
            }
            reportStep(i+j+1,start+share*(i+j+1)/ids.length,elapsed:elapsed,
                nextReplyUnits:replyUnits(width,ids.length-i-batch.length));
          }
          i+=batch.length;
        }
        ranked.sort((a,b)=>a.score==b.score?a.id.compareTo(b.id):b.score.compareTo(a.score));
      }
      String styleKey(int id){
        final v=candidates[id];
        return "${v['Profile']}/${v['Color']}/${v['Dither']}";
      }
      // Only expand the original first-pass list. Finalists are re-rendered
      // from their stored values, never re-rolled at higher resolution.
      final originalCount=candidates.length;
      for(int i=0;i<originalCount;i++){
        if(!reserved.contains(i))addDraft(controlledAutoDraft(candidates[i],i,text:text));
      }
      final difficult=text||illustration||violet||analysis['gradient']==true||
        analysis['skinNatural']==true||autoScene=='night';
      final screenLimit=limited?(difficult?40:32):balanced?(difficult?72:56):candidates.length;
      await evaluate(autoScreenIds(candidates.length,screenLimit,reserved),150,0,.24);
      if(!current())return;
      final drafts=ranked.length;
      bool clear(double gap)=>autoClearLead([for(final r in ranked.take(3))r.score],gap);
      final screenLeader=ranked.isEmpty?-1:ranked.first.id;
      final simple=!difficult&&clear(6);
      final shortlist=_autoShortlist(ranked,simple?(limited?8:balanced?12:18):limited?12:balanced?18:24,styleKey,reserve:reserved);
      if(shortlist.isEmpty)throw StateError('Could not score the photo. Try Auto again.');
      await evaluate(shortlist,300,.24,.22);
      if(!current())return;
      final steady=simple&&clear(5)&&ranked.first.id==screenLeader;
      final middleLeader=ranked.isEmpty?-1:ranked.first.id;
      final finalists=_autoShortlist(ranked,steady?5:limited?6:balanced?7:9,styleKey,reserve:reserved.take(1));
      if(finalists.isEmpty)throw StateError('Could not score the photo. Try Auto again.');
      // Use complementary leaders and change just one control per probe.
      // Do not expand a confident, stable shortlist on a straightforward image.
      final styles=<String>{};
      final leaders=ranked.where((r)=>styles.add(styleKey(r.id))).take(3).toList();
      if(!limited&&!steady){
        final budget=balanced?2:3;
        int added=0;
        for(final leader in leaders){
          final base=candidates[leader.id];
          final stats=criteria[leader.id];
          // Avoid spending probes on already strong runners-up with no
          // weak diagnostic. Keep one refinement for the provisional leader.
          if(leader.id!=middleLeader&&leader.score>=90&&stats!=null&&stats.every((v)=>v>=.70))continue;
          final detail=stats!=null&&stats.length==6&&stats[2]<stats[4];
          final trial=<String,num>{...base};
          if(autoScene=='night'&&!locks.contains('Brightness')){
            trial['Brightness']=(base['Brightness']!+4).clamp(adjustments['Brightness']!.first,adjustments['Brightness']![1]);
          }else if(text||detail){
            trial['Adaptive sharpening']=base['Adaptive sharpening']!>=20?0:30;
          }else{
            trial['Strength']=base['Strength']!>=95?88:100;
          }
          final variant=autoLockedDraft(trial,originalSettings,locks);
          if(seen.add(autoDraftKey(variant))){
            finalists.add(candidates.length);
            candidates.add(variant);
            if(++added==budget)break;
          }
        }
      }
      await evaluate(finalists,600,.46,.24);
      if(!current())return;
      if(ranked.isEmpty)throw StateError('Could not score the photo. Try Auto again.');
      final stable=ranked.first.id==middleLeader&&clear(4);
      final early=steady&&stable;
      final nativeLimit=limited?3:early?5:balanced?6:stable&&!difficult?7:8;
      final nativeIds=autoNativeCandidates([for(final r in ranked)r.id],
        [for(final r in _autoPicks(ranked))r.id],nativeLimit);
      int? channels;
      bool compatible=true;
      final checked=<_AutoRank>[];
      beginStage(1200,nativeIds.length);
      for(int i=0;i<nativeIds.length;){
        if(!current())return;
        final batch=nativeIds.sublist(i,math.min(nativeIds.length,i+batchSize(1200)));
        stepClock..reset()..start();
        final rows=await scoreBatch(batch,1200);
        stepClock.stop();
        if(!current())return;
        if(rows.length!=batch.length)throw StateError('Incomplete Auto fidelity batch');
        final elapsed=Duration(microseconds:stepClock.elapsedMicroseconds~/batch.length);
        for(int j=0;j<batch.length;j++){
          final id=batch[j],risk=rows[j];
          if(risk!=null&&(risk.length==4||risk.length==5)&&risk.every((v)=>v.isFinite)){
            channels??=risk.length;
            if(channels!=risk.length)compatible=false;
            final draft=ranked.firstWhere((r)=>r.id==id);
            final values=risk.map((v)=>v.toDouble()).toList();
            checked.add((id:id,score:autoVerifiedScore(draft.score,values),
              smooth:draft.smooth-.10*values[0]-.10*values[1],
              vivid:draft.vivid,family:draft.family));
          }
          final step=i+j+1;
          reportStep(step,.70+.30*step/nativeIds.length,elapsed:elapsed,
              nextReplyUnits:replyUnits(1200,nativeIds.length-i-batch.length));
        }
        i+=batch.length;
      }
      checked.sort((a,b)=>a.score==b.score?a.id.compareTo(b.id):b.score.compareTo(a.score));
      // A partial result must never put scores from different scales in competition.
      final verified=compatible&&checked.length==nativeIds.length;
      final finalRanks=verified?checked:ranked;
      final baseline=finalRanks.indexWhere((r)=>r.id==0);
      // Keep a near-tied current edit. Preserve numeric estimates for inspection.
      final keepCurrent=verified&&channels==5&&baseline>0&&finalRanks.first.score-finalRanks[baseline].score<=.5;
      if(keepCurrent){
        finalRanks.insert(0,finalRanks.removeAt(baseline));
      }
      final confidence=!verified||channels!=5||baseline<0?'Limited verification':
        finalRanks.first.id==0?'Current edit recommended':
        stable&&finalRanks.first.id==middleLeader&&autoClearLead([for(final r in finalRanks)r.score],3)?
          'Clear lead':'Similar results';
      final diverse=_autoPicks(finalRanks);
      final best=diverse.length==5?diverse:finalRanks.take(5).toList();
      if(best.isEmpty)throw StateError('Could not render suggestions. Try Auto again.');
      final labels=[keepCurrent?'Recommended':'Best score',
        if(diverse.length==5)..._autoLabels.skip(1) else for(var i=1;i<best.length;i++)'Alternative ${i+1}'];
      final choices=[for(final rank in best)candidates[rank.id]];
      final results=_AutoResults(choices,[for(final r in best)r.score],drafts,ranked.length,confidence:confidence,criteria:[for(final r in best)criteria[r.id]??const <double>[]],labels:labels)
        ..previous=originalSettings..scene=autoScene..identity=suggestionIdentity(this);
      if(!reviewAuto)change(choices.first,fromAuto:true);
      results.undoRecorded=!mapEquals(originalSettings,values);
      savedSuggestions=results;saveProject();
      autoResults=results;autoCompletedRun=run;autoPresentPending=true;folded=false;
      autoVisualFinishing=_operationArtworkEnabled(context);
    }catch(e){
      if(run==autoRun&&ticket==generation)error(e);
    }finally{
      if(mounted&&run==autoRun){
        autoProgressTimer?.cancel();
        setState(()=>analysing=false);
        presentAutoWhenReady();
      }
    }
  }
  Map<String,num> get defaults=>{
    ...editorDefaults(catalog['defaultColor']),
  };
  Timer? remoteTimer;
  final remoteRequests=PhoneTapRequests();

  @override void initState(){
    super.initState();
    _accentOwner=this;
    if(Platform.isWindows){
      DesktopWorker.instance.stopped.addListener(rendererStopped);
      DesktopWorker.instance.slow.addListener(rendererDelayed);
    }
    if(Platform.isAndroid){
      remoteTimer=Timer.periodic(const Duration(seconds:2),(_){
        unawaited(remoteRequests.check(
          ()=>mounted&&foreground&&!launching&&!openingTransfer,
          ()async{
            await showPhoneTap(context,conserveMotion:motionConserve,autoArm:true);
            if(mounted){
              savedShelfVersion++;
              await refreshProjects();
            }
          }));
      });
    }
    // A replaced Studio may have left a Pro route behind. Reset after the
    // mounting frame, without notifying an ancestor during build.
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted)_publishEditorAccent();
    });
    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addTimingsCallback(trackPreviewFrames);
    _motionLevel.addListener(motionChanged);
    final life=WidgetsBinding.instance.lifecycleState;
    foreground=life==null||life==AppLifecycleState.resumed||life==AppLifecycleState.detached;
    flight=AnimationController(vsync:this,duration:StartupMosaicTimeline.duration)
      ..addStatusListener((status){if(status==AnimationStatus.completed)finishLaunch();});
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted)unawaited(claimLaunch());
    });
    snap=AnimationController(vsync:this,duration:const Duration(milliseconds:150));
    load().whenComplete(checkAutomaticUpdates);
    if(_desktop){
      unawaited(restoreDesktopLayout());unawaited(_restoreDesktopVisual());
      unawaited(_refreshWindowsMotion());
      unawaited(_restoreDesktopCacheBudget());
      unawaited(restoreDesktopFilePreferences());
      unawaited(DesktopNotifications.restore(()=>bridge.invokeMethod<bool>('desktopNotifications')));
      unawaited(restoreDesktopRecentCommands());
      unawaited(restoreDesktopShortcuts());
      unawaited(restoreDesktopFavourites());
      unawaited(restoreDesktopToolbar());
      WindowsFileActions.picker.setMethodCallHandler((call)async{
        if(!mounted)return;
        if(call.method=='filesDropped')unawaited(desktopFilesDropped(call.arguments));
        if(call.method=='dropRejected')notice(context,tr('Choose 2–12 photos'));
        if(call.method=='systemAnimationsChanged')unawaited(_refreshWindowsMotion());
        if(call.method=='systemAccentChanged'&&_desktopVisual.fluent&&_desktopVisual.systemAccent){
          unawaited(_refreshWindowsSystemAppearance());
        }
      });
    }
  }
  String? notifiedUpdate;
  bool checkingUpdates=false;
  // A global snackbar outlives editor routes and native document pickers.
  // Its action must respect the same navigation locks as the editor itself.
  bool get canViewAutomaticUpdate=>mounted&&!autoLocked&&!openingTransfer&&
      !returningHome&&!finishingEditor&&!picking&&!openingSettings&&
      (ModalRoute.isCurrentOf(context)??true);
  Future<void> checkAutomaticUpdates()async{
    if(!mounted||checkingUpdates)return;
    if(_desktop){
      await WindowsAutomaticUpdates.instance.start();
      return;
    }
    checkingUpdates=true;
    try{
      final update=await updateBridge.invokeMethod<Map>('check',false);
      if(!canViewAutomaticUpdate||update?['automatic']!=true||update?['supported']!=true)return;
      final version=update?['version'] as String?;
      if(version==null||version==notifiedUpdate)return;
      notifiedUpdate=version;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:Text('${tr('Update available')} · $version'),
        action:SnackBarAction(label:tr('View update'),onPressed:()async{
          if(!canViewAutomaticUpdate){notifiedUpdate=null;return;}
          final id=project,ticket=generation,wasEditing=editing;
          final saved=await saveProject(flush:true);
          if(!canViewAutomaticUpdate||project!=id||generation!=ticket||editing!=wasEditing){
            notifiedUpdate=null;return;
          }
          if(!saved){
            notifiedUpdate=null;
            notice(context,tr('Could not save project. Please try again.'));
            return;
          }
          await openPage(context,const SoftwareUpdates());
        })));
    }catch(_){/* Offline startup and older hosts must remain usable. */}
    finally{checkingUpdates=false;}
  }
  @override void didChangePlatformBrightness(){
    if(!_desktop&&appearance.value=='System')_desktopVisualRevision.value++;
    if(_desktop)unawaited(_refreshWindowsSystemAppearance());
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    foreground=state==AppLifecycleState.resumed;
    if(foreground){
      if(_desktop){unawaited(_refreshWindowsSystemAppearance());unawaited(_refreshWindowsMotion());}
      startLaunchIfReady();
      if(!launching)unawaited(maybeTour());
      unawaited(refreshBudget());scheduleIdeas();unawaited(checkAutomaticUpdates());
      presentAutoWhenReady();
    }else{
      cancelIdeas();stopInspectionWheel();
      if(showOriginal||(!_desktop&&lensPoint!=null))endHold();
      // 'inactive' can be a transient initial focus change on Android. A
      // genuinely hidden/paused task skips the intro permanently on return.
      if(launching&&(state==AppLifecycleState.hidden||state==AppLifecycleState.paused||
        (state==AppLifecycleState.detached&&(launchStarted||launchClaimResolved))))finishLaunch();
    }
    if(state==AppLifecycleState.paused||state==AppLifecycleState.inactive){
      // Android can suspend the editor before a crop gesture or its snap
      // animation finishes. Persist the same settled crop as Home/Done,
      // rather than temporary overscroll that would shift on reopening.
      if(editing&&(snap.isAnimating||(dragging&&scaleGestureFraming==true)))render();
      // The bookmark transaction already owns an immediate flush. A second
      // lifecycle snapshot could persist its tentative list after rejection.
      if(!savingBookmark)saveProject(flush:true);
      if(!_desktop&&editing&&!dragging&&!picking&&!openingTransfer&&project.isNotEmpty){
        unawaited(saveAndroidPresentation());
      }
    }
  }
  @override void didHaveMemoryPressure(){
    _updateMotionPressure(true);
    // These are reproducible thumbnails/snapshots, not the active proof,
    // comparison reference, original source or persisted project state.
    miniatures.clear();optionCache.clear();savedSnapshot=null;
    projectPreviews.clear();libraryPhotoPreviews.clear();
    for(final cache in homeSavedCaches){cache.previews.clear();cache.ready.clear();}
    PaintingBinding.instance.imageCache.clear();
  }
  @override void dispose(){
    remoteTimer?.cancel();
    if(Platform.isWindows){
      DesktopWorker.instance.stopped.removeListener(rendererStopped);
      DesktopWorker.instance.slow.removeListener(rendererDelayed);
    }
    originalTimeout?.cancel();
    completeHomeReturn();
    if(_desktop){
      WindowsFileActions.picker.setMethodCallHandler(null);
      desktopStopLivePreview();
    }
    if(identical(_accentOwner,this)){
      _accentOwner=null;
      // Ancestor listeners can still be mounted during disposal.
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(_accentOwner==null)_proEditorActive.value=false;
      });
    }
    ideaTimer?.cancel();autoProgressTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    SchedulerBinding.instance.removeTimingsCallback(trackPreviewFrames);
    _motionLevel.removeListener(motionChanged);
    desktopSaveNotice.dispose();
    desktopToolFocus.dispose();desktopCanvasFocus.dispose();desktopPropertyFocus.dispose();
    previewMotion.dispose();sliderMotion.dispose();settledEditRevision.dispose();
    _saves.cancel();_renders.cancel();flight.dispose();snap.dispose();
    _inspectionWheelClock?.dispose();super.dispose();
  }
  bool recoveringRenderer=false;
  void rendererDelayed(){
    final worker=DesktopWorker.instance,id=worker.slow.value;
    if(!mounted||id==null)return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:Text(tr('The renderer is taking longer than expected.')),
      duration:const Duration(seconds:30),
      action:SnackBarAction(label:tr('Stop renderer'),onPressed:()=>worker.interrupt(id))));
  }
  void rendererStopped(){
    if(!mounted||!DesktopWorker.instance.stopped.value)return;
    _renders.cancel();_saves.cancel();ideaTimer?.cancel();
    generation++;desktopStopLivePreview();
    setState((){
      busy=false;failed=true;gpu=false;texture=null;proof=null;savedSnapshot=null;
      completedThumbnail=null;thumbnailToken=null;stationRaster=null;stationHoverBytes=null;
      optionCache.clear();miniatures.clear();
    });
    error(StateError('Renderer stopped'));
  }
  Future<void> recoverRenderer()async{
    if(!mounted||recoveringRenderer)return;
    recoveringRenderer=true;
    final id=original==null?'':project;
    try{
      final source=await DesktopWorker.instance.recover(id);
      if(!mounted)return;
      if(source!=null&&project==id){
        original=source;
        render();
      }else{
        await load();
        if(mounted)setState(()=>failed=false);
      }
    }catch(e){
      if(!mounted)return;
      final reset=await showDialog<bool>(context:context,builder:(_)=>const WindowsRendererRecoveryDialog());
      if(!mounted)return;
      if(reset==true){
        try{
          await DesktopWorker.instance.recover('');
          if(mounted)await leaveSavedEditor(null);
        }catch(failure){if(mounted)error(failure);}
      }else{error(e);}
    }finally{recoveringRenderer=false;}
  }
  void error(Object e){
    if(!mounted)return;
    final stopped=Platform.isWindows&&DesktopWorker.instance.stopped.value;
    ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(SnackBar(
      content:Text(stopped?tr('Renderer stopped. Recover the last saved photo to continue.'):e.toString()),
      action:stopped?SnackBarAction(label:tr('Retry'),onPressed:recoverRenderer):null));
  }
  bool desktopRecoveryNotified=false;
  Future<void> load()async{
    try{
      final languageLoad=_languagePacksLoaded?null:loadLanguagePacks();
      final data=await bridge.invokeMethod<Map>('catalog');
      final prefs=await bridge.invokeMethod<Map>('settings');
      if(languageLoad!=null)await languageLoad;
      if(!mounted)return;
      _readAppearance(prefs);
      _readMotionSettings(prefs);motionSettingsKnown=true;startLaunchIfReady();
      final model=prefs?['hardware'];
      if(!_frames.containsKey(model)){
        setState((){
          selectAppLanguage(savedAppLanguage(data));
          hardware='';
        });
        return;
      }
      setState((){
        hardware=model as String;
        projectPreviews.inkPreview=prefs?['libraryInkPreview'] as bool?;
        contrastMode.value=prefs?['highContrast']==true;
        looksBank=jsonDecode(prefs?['presets']??'{}');
        tags=jsonDecode(data?['projectTags']??'{}');
        final oldBase=(catalog['derivativeBase'],catalog['derivativeBaseIdentity']);
        final nextBase=(data?['derivativeBase'],data?['derivativeBaseIdentity']);
        final pinColor=referenceSettings?['Color']?.toInt();
        final oldColors=catalog['Color'];
        if(oldBase!=nextBase&&pinColor!=null&&oldColors is List&&pinColor>=0&&
          pinColor<oldColors.length&&_derivedColours.contains(oldColors[pinColor])){
          // A pinned edit remains valid, but its old pixels cannot depict the
          // same recipe under a different parent LUT. Retain the saved recipe.
          reference=null;
        }
        catalog=data!;selectAppLanguage(savedAppLanguage(catalog));shelf.restore(catalog['optionShelf']);advanced=catalog['advanced']==true;
        for(final edit in [values,...history,...future,...checkpoints,if(referenceSettings!=null)referenceSettings!]){
          if(edit['Profile']!=null)edit['Profile']=availableProfile(edit['Profile'],catalog);
          if(edit['Color']!=null)edit['Color']=_colourId(edit['Color']!.toInt(),catalog['Color']);
        }
        openingProfile=preferredOpeningProfile(prefs);
        proEdit=prefs?['proEdit']??advanced;
        confirmSend=prefs?['confirmSend']==true;
        if(autoSpeeds.contains(prefs?['autoSpeed']))autoSpeed=prefs!['autoSpeed'] as String;
        if(renderBudgets.contains(prefs?['renderBudget']))renderBudget=prefs!['renderBudget'] as String;
        constrained=prefs?['constrained']==true;
        reviewAuto=prefs?['reviewAuto']==true;
        learnAuto=prefs?['learnAuto']==true;
        frameBias=frameCorrections(prefs?['frameFeedback'] as String? ?? '[]');
        final bias=prefs?['autoBias'];
        if(bias is List&&bias.length==6)autoBias=bias.cast<num>().map((n)=>n.toDouble()).toList();
        final preference=prefs?['autoPreference'];
        if(autoPreferences.contains(preference))autoPreference=preference as String;
        final locks=prefs?['autoLocks'];
        if(locks is List)autoLocks=locks.whereType<String>().where(autoLockKeys.contains).toSet();
        if(!sliders.containsKey(adjust))adjust='Brightness';
      });
      await receiveSharedImport();
      // Project indexing and shared decoding use the same native worker.
      // Give the incoming photo priority over the initial library refresh.
      if(mounted&&sharedImportChecked&&!initialProjectsRequested){
        initialProjectsRequested=true;
        refreshProjects();
      }
      await maybeTour();
      final recovery=prefs?['desktopRecoveryStatus'];
      if(_desktop&&mounted&&!desktopRecoveryNotified&&recovery is String&&recovery.isNotEmpty){
        desktopRecoveryNotified=true;
        notice(context,tr(recovery));
      }
    } catch(e){
      if(mounted&&(!sharedImportChecked||hardware==null||hardware=='')){
        motionSettingsKnown=true;finishLaunch();setState(()=>startupFailed=true);
      }
      error(e);
    }
  }
  // A share launches its own editor host, so an existing editor or transfer
  // is never replaced. Wait for the normal device/catalogue setup before
  // importing, and use exactly the same new-photo recipe as Home.
  Future<void> receiveSharedImport()async{
    if(!mounted||sharedImportChecked||catalog.isEmpty)return;
    // Windows Explorer starts a new app instance with its selected photo
    // path. Consume once after normal catalogue/settings initialization,
    // before exposing Home or its startup tour, using the same import path.
    if(_desktop&&widget.launchArguments.isNotEmpty){
      final document=WindowsFileActions.launchDocumentPath(widget.launchArguments);
      setState((){sharedImportChecked=true;receivingShared=true;
        openingLaunchDocument=document==null?null:document.toLowerCase().endsWith('.orlook')?'Import .orlook':'Imported LUT';});
      didTour=true;
      if(launching)finishLaunch();
      try{
        if(values.isNotEmpty||busy||picking)return;
        if(document!=null){
          await importWindowsDocument(document);
          return;
        }
        final path=WindowsFileActions.launchPhotoPath(widget.launchArguments);
        if(path==null){
          if(mounted)notice(context,tr('Could not open photo'));
          return;
        }
        await pick(selected:()=>bridge.invokeMethod<bool>('pickPaths',[path]));
      }finally{if(mounted)setState((){receivingShared=false;openingLaunchDocument=null;});}
      return;
    }
    int? count;
    try{count=await bridge.invokeMethod<int>('sharedImportCount');}
    on MissingPluginException{/* Host predates Android share import. */}
    catch(e){
      // Don't briefly offer Home while the share is unresolved, or leave
      // startup stuck forever if the native lookup failed. Retry the check.
      if(mounted){setState(()=>startupFailed=true);error(e);}
      return;
    }
    if(!mounted)return;
    setState(()=>sharedImportChecked=true);
    if(count==null)return;
    didTour=true;
    if(launching)finishLaunch();
    if(count<1||count>12){
      notice(context,tr(count>12?'Choose 2–12 photos':'Could not open photo'));
      await bridge.invokeMethod<void>('finishSharedImport');
      return;
    }
    setState((){picking=true;receivingShared=true;});
    try{
      while(mounted){
        List? photos;
        try{
          if(count==1){
            if(await bridge.invokeMethod<bool>('importSharedPhoto')!=true)throw StateError('Missing shared photo');
          }else{
            photos=await bridge.invokeMethod<List>('importSharedCollage');
            if(photos==null||photos.length!=count)throw StateError('Missing shared photos');
          }
        }catch(_){
          if(await _retryPhotoImport('Try loading the selected image again. Your library has not changed.'))continue;
          return;
        }
        if(!mounted)return;
        if(count==1){
          await newPhoto();
        }else{
          if(await openPage<bool>(context,LayoutEditor(catalog:catalog,initialPhotos:photos,conserveMotion:motionConserve))==true&&mounted)await newPhoto();
        }
        return;
      }
    }finally{
      // Keep grants available throughout loading and collage cropping, then
      // consume the launch exactly once across reloads and activity restore.
      try{await bridge.invokeMethod<void>('finishSharedImport');}
      finally{if(mounted)setState((){picking=false;receivingShared=false;});}
    }
  }
  // An Explorer document is a request to import into the library, not
  // permission to apply a recipe or replace the user's calibration.
  Future<void> importWindowsDocument(String path)async{
    try{
      if(path.toLowerCase().endsWith('.orlook')){
        final bytes=await bridge.invokeMethod<String>('importLookPath',path);
        if(!mounted||bytes==null)return;
        final document=_readPortableLook(bytes,catalog);
        final name=await _nameDialog(context,tr('Import .orlook'),initial:document.name);
        if(!mounted||name==null||name.isEmpty)return;
        // Re-read settings after the naming dialog; never silently replace a
        // same-name look or discard changes made since startup.
        final prefs=await bridge.invokeMethod<Map>('settings');
        if(!mounted)return;
        final latest=jsonDecode(prefs?['presets']??'{}');
        if(latest is! Map)throw const FormatException('Invalid saved looks');
        if(latest.containsKey(name))throw StateError('Choose a different name');
        if(await bridge.invokeMethod<bool>('presets',jsonEncode({...latest,name:document.look}))!=true)
          throw StateError(tr('Could not save preferences'));
        await bridge.invokeMethod<void>('recordRecentFile',path);
      }else{
        final approved=await _motionActionDialog<bool>(context,(ctx)=>DesktopFormDialog(
          title:tr('Imported LUT'),width:440,
          content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            SelectableText(path.split(RegExp(r'[\\/]')).last,
              key:const ValueKey('windows-lut-import-filename'),textDirection:TextDirection.ltr,
              style:Theme.of(ctx).textTheme.titleSmall),
            const SizedBox(height:_WinSpace.panel),
            Text(tr('In Settings › Colour tables, Import .bin LUT accepts compatible EI41 v1 64³ tables. After import, select Imported LUT in the editor. A new import replaces the previous private Imported LUT; it does not replace your camera measurements.'),
              style:Theme.of(ctx).textTheme.bodyMedium),
          ]),
          actions:[
            TextButton(key:const ValueKey('windows-lut-import-cancel'),autofocus:true,
              onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
            FilledButton(key:const ValueKey('windows-lut-import-save'),
              onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Save'))),
          ]),conserveMotion:motionConserve);
        if(!mounted||approved!=true)return;
        // The native importer checks the entire EI41 payload and replaces
        // its private LUT atomically only after successful validation.
        if(await bridge.invokeMethod<bool>('importPlusPath',path)!=true)
          throw StateError(tr('Could not save preferences'));
      }
      if(mounted)await load();
    }catch(e){if(mounted)notice(context,e);}
  }
  Future<void> pick({_Edit? look,Future<bool?> Function()? selected})async{
    if(picking||busy||returningHome||catalog.isEmpty)return;
    setState(()=>picking=true);
    try{
      if(!await saveProject(flush:true)){
        if(mounted)notice(context,tr('Could not save project. Please try again.'));
        return;
      }
      while(mounted){
        bool? picked;
        try{picked=await (selected?.call()??bridge.invokeMethod<bool>('pick'));}
        catch(_){
          if(selected!=null){if(mounted)notice(context,tr('Could not open photo'));return;}
          if(await _retryPhotoImport('Try choosing the photo again. Your library has not changed.'))continue;
          return;
        }
        // A cancelled system picker is not a failed photo read.
        if(picked==false||!mounted)return;
        if(picked==null){
          if(selected!=null){notice(context,tr('Could not open photo'));return;}
          if(await _retryPhotoImport('Try choosing the photo again. Your library has not changed.'))continue;
          return;
        }
        await newPhoto(look:look);
        return;
      }
    }catch(e){error(e);}finally{if(mounted)setState(()=>picking=false);}
  }
  void remember()=>_edits.remember(values);
  bool displayRefreshActive=false;
  static const _displayOnlySettings={'paper','light','distanceSim'};
  void change(Map<String,num> delta,{bool fromAuto=false}){
    if(autoLocked&&!fromAuto)return;
    final next=resolveEditorChange(values,delta,()=>defaults.length);
    if(next==null)return;
    if(!MediaQuery.disableAnimationsOf(context))_studioHaptic();
    final displayOnly=delta.isNotEmpty&&delta.keys.every(_displayOnlySettings.contains)&&(ready||displayRefreshActive)&&!picking&&!returningHome;
    remember();
    values=next;
    if(displayOnly){refreshDisplay();return;}
    render(immediate:tab=='Frame');
  }
  // The approved six-ink frame already contains the expensive Skipper result.
  // Viewing distance and paper lighting only change how that frame is shown.
  Future<void> refreshDisplay()async{
    final ticket=++generation;
    _renders.cancel();
    cancelIdeas();

    savedSnapshot=null;
    setState((){busy=true;failed=false;displayRefreshActive=true;});
    final clock=Stopwatch()..start();
    try{
      final result=await bridge.invokeMethod<Map>('refreshProof',{
        'paper':values['paper'],'light':values['light'],
        'distanceSim':values['distanceSim'],'deferThumbnail':true,
      });
      if(!mounted||ticket!=generation)return;
      if(result==null){
        render();
        return;
      }
      finalTime=metrics(result,clock);
      setState((){
        displayResult(result);acceptThumbnail(result,ticket);
        if(_desktop)desktopRecordApprovedStatistics(result,clock.elapsedMicroseconds,ticket,displayOnly:true);
        busy=false;displayRefreshActive=false;
      });
      scheduleIdeas();
      saveProject();
      if(_desktop)unawaited(desktopRefreshLivePreview());
    }catch(_){
      if(mounted&&ticket==generation)render();
    }
  }
  int? texture;
  List? original;
  bool gpu=false,dragging=false;
  final previewBudget=EditorRenderBudget();
  double get draftCost=>previewBudget.cost;
  int get interactiveWidth=>previewBudget.interactive(economy:economy,performance:renderBudget=='Performance');
  int get settledWidth=>previewBudget.settled(economy:economy,performance:renderBudget=='Performance');
  void trackPreviewFrames(List<ui.FrameTiming> frames){
    if(!mounted||!foreground)return;
    final adaptive=_animationPolicy.mode=='Adaptive'&&!launching;
    final measuring=editing&&(dragging||busy);
    if(!adaptive&&!measuring)return;
    final raw=View.of(context).display.refreshRate;
    final hz=_desktop?raw:EditorRenderBudget.validatedRate(raw);
    if(adaptive){
      for(final frame in frames){
        _animationPolicy.observeFrame(frame.buildDuration,frame.rasterDuration,hz);
      }
      _publishMotionLevel();
    }
    if(measuring){
      for(final frame in frames){
        previewBudget.observeFrame(frame.buildDuration,frame.rasterDuration,
          refreshRate:_desktop?null:hz);
      }
    }
  }
  void acceptThumbnail(Map? result,int ticket){
    completedThumbnail=result?['thumb'] is Uint8List?result!['thumb'] as Uint8List:null;
    thumbnailToken=result?['thumbToken'] is int?result!['thumbToken'] as int:null;
    thumbnailGeneration=completedThumbnail!=null||thumbnailToken!=null?ticket:-1;
  }
  String draftTime='',finalTime='';
  Uint8List? savedSnapshot;
  Future<void> newPhoto({_Edit? look})async{
    // Photo and collage imports both prepare a source in the native host.
    // Retry a failed read without requiring another system-picker selection.
    while(mounted){
      List input;
      _Edit edit;
      try{
        input=await _readWorkingSource();
        final custom=openingProfile.startsWith('look:')?looksBank[openingProfile.substring(5)]:null;
        edit=openingPhotoDefaults(catalog,openingProfile,
          look:look??(custom is Map?Map<String,num>.from(custom):null));
      }catch(_){
        if(await _retryPhotoImport('Try loading the selected image again. Your library has not changed.'))continue;
        // A Ready replacement was saved before the picker. Its native source
        // has changed, so cancellation must restore that source or leave Ready.
        await restoreAfterFailedReplacement();
        return;
      }
      if(!mounted)return;
      savedSuggestions=null;project=DateTime.now().microsecondsSinceEpoch.toString();resetAndroidPanelMemory();
      homeOpenedProject=null;homeAwaitingProof=false;homeDecodeTicket++;
      optionCache.clear();ideas=[];ideasFor='';suggested=-1;miniatures.clear();future.clear();
      inspectMode=false;resetInspection();original=input;stationView='Rendered';stationRaster=null;stationCatalog=null;stationHoverBytes=null;stationHover++;reference=null;referenceSettings=null;values=edit;history.clear();checkpoints.clear();
      texture=null;proof=null;editing=true;folded=false;tab=_desktop?'Adjust':'Frame';if(_desktop)sliderSection='Adjust';
      if(Platform.isWindows){
        final id=project;
        try{
          await bridge.invokeMethod<bool>('checkpointImport',{'id':id,'epoch':input[3]});
        }catch(e){
          if(mounted&&!DesktopWorker.instance.stopped.value)notice(context,tr('Temporary photo recovery unavailable'));
        }
        if(!mounted||project!=id||DesktopWorker.instance.stopped.value)return;
      }
      render(immediate:true);
      return;
    }
  }
  Future<Uint8List?> snapshot()async{
    if(!ready)return null;
    if(proof?.isNotEmpty==true)return proof;
    if(savedSnapshot?.isNotEmpty==true)return savedSnapshot;
    final id=generation;
    try{
      final bytes=await bridge.invokeMethod<Uint8List>('snapshot');
      // An encoder failure can return an empty PNG. Never cache it as a
      // usable preview: the next attempt must ask the renderer again.
      if(mounted&&id==generation&&ready&&bytes!=null&&bytes.isNotEmpty)return savedSnapshot=bytes;
    }catch(_){
      // The requesting route owns the error, after checking that its edit
      // and navigation are still current. An obsolete snapshot must not
      // display a native exception over whatever the user opened next.
    }
    return null;
  }
  Future<void> sendDirect({Future<dynamic>? menuExit})async{
    if(!ready||!editing||!foreground||analysing||openingTransfer)return;
    final ticket=generation,id=project;
    // Encoding may run while the Tools sheet exits, but only for this
    // foreground editor visit. Messages and Review require its route too.
    bool currentVisit()=>mounted&&foreground&&ready&&editing&&!returningHome&&!picking&&
      ticket==generation&&id==project;
    bool current()=>currentVisit()&&ModalRoute.isCurrentOf(context)==true;
    _studioHaptic();
    setState(()=>openingTransfer=true);
    try{
      // Tools → Send bypasses Done, but must still protect the edited
      // project before leaving for the transfer. Keep the edit retryable.
      final saved=await saveProject(flush:true);
      if(!currentVisit())return;
      if(!saved){
        await menuExit;
        if(current())notice(context,tr('Could not save project. Please try again.'));
        return;
      }
      final image=await snapshot();
      if(!currentVisit())return;
      if(image==null){
        await menuExit;
        if(current())notice(context,tr('Preview unavailable'));
        return;
      }
      unawaited(precacheImage(MemoryImage(image),context));
      // Save and prepare the approved image while Tools exits, but do
      // not present or auto-start Transfer behind the departing menu.
      await menuExit;
      if(!current())return;
      // Direct Send keeps the edit open underneath Review. The transfer
      // itself still uses the regular app palette; restore Pro on return.
      _editorAccentSuspended=true;
      _publishEditorAccent();
      try{await reviewSettings(image,autoStart:!confirmSend);}
      finally{
        _editorAccentSuspended=false;
        if(mounted)_publishEditorAccent();
      }
    }finally{if(mounted)setState(()=>openingTransfer=false);}
  }
  Future<void> review()async{
    if(!ready||analysing||openingTransfer||!foreground)return;
    final ticket=generation,id=project;
    bool current()=>mounted&&foreground&&ready&&!editing&&!returningHome&&!picking&&
      ticket==generation&&id==project&&ModalRoute.isCurrentOf(context)==true;
    _studioHaptic();
    setState(()=>openingTransfer=true);
    try{
      // Settings can still update the current edit on the Ready screen
      // (for example, applying My Calibration). Never send a photo whose
      // editable recipe could not be saved.
      if(!await saveProject(flush:true)){
        if(current())notice(context,tr('Could not save project. Please try again.'));
        return;
      }
      if(!current())return;
      final bytes=await snapshot();
      // A completed save or encoding request belongs to the Ready visit
      // that requested it. Like Tools → Send, do not open Review or start
      // NFC behind an inactive app or an unrelated route.
      if(!current())return;
      if(bytes==null){notice(context,tr('Preview unavailable'));return;}
      unawaited(precacheImage(MemoryImage(bytes),context));
      await reviewSettings(bytes,autoStart:!confirmSend,seamless:true);
    }finally{if(mounted)setState(()=>openingTransfer=false);}
  }

  Future<void> saveReadyPhoto(String action,{Future<dynamic>? menuExit,List<String>? desktopInputs})async{
    if(!ready||openingTransfer)return;
    // The native export resolves the approved raster after the document
    // picker returns. Keep the same photo and edit until that reply arrives.
    final ticket=generation,id=project;
    bool current()=>mounted&&foreground&&ready&&!editing&&!returningHome&&!picking&&
      ticket==generation&&id==project&&ModalRoute.isCurrentOf(context)==true;
    setState(()=>openingTransfer=true);
    try{
      // Keep the ready stage locked while its outgoing menu settles. A
      // native file chooser or confirmation must never cover that menu.
      if(action!='star'){
        await menuExit;
        if(!current())return;
      }
      if(action=='batchZip'){
        ModalRoute<dynamic>? confirmationRoute;
        Widget dialog(BuildContext ctx){
          confirmationRoute=ModalRoute.of(ctx);
          final description=tr('Choose up to 12 photos. Apply this look with Fit or Fill to each photo and save a ZIP of PNGs. Rotation, zoom and local masks are excluded.');
          if(_desktop)return DesktopFormDialog(title:tr('Batch export'),width:420,
            content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              if(desktopInputs!=null)...[
                Text(trFormat('{count} selected',{'count':desktopInputs.length}),
                  key:const ValueKey('windows-batch-zip-count'),style:Theme.of(ctx).textTheme.titleSmall),
                const SizedBox(height:_WinSpace.related),
              ],
              Text(description,key:const ValueKey('windows-batch-zip-description'),
                style:Theme.of(ctx).textTheme.bodyMedium),
            ]),
            actions:[
              TextButton(key:const ValueKey('windows-batch-zip-cancel'),autofocus:true,
                onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
              FilledButton(key:const ValueKey('windows-batch-zip-continue'),
                onPressed:()=>Navigator.pop(ctx,true),child:Text(tr(desktopInputs==null?'Choose photos':'Save to file'))),
            ]);
          return AlertDialog(scrollable:true,
          title:Text(tr('Batch export')),
          content:Text(description),
          actions:[
            TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Cancel'))),
            FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr(desktopInputs==null?'Choose photos':'Save to file'))),
          ]);
        }
        final navigator=Navigator.of(context,rootNavigator:true);
        final confirmed=await (_desktop?_motionActionDialog<bool>(context,dialog,conserveMotion:motionConserve):
          motionConserve||!_decorativeMotionEnabled(context)?
          navigator.push<bool>(_InstantDialogRoute<bool>(context:context,builder:dialog,
            themes:InheritedTheme.capture(from:context,to:navigator.context),
            barrierColor:Theme.of(context).dialogTheme.barrierColor??Colors.black54)):
          showDialog<bool>(context:context,builder:dialog));
        if(confirmed!=true)return;
        await confirmationRoute?.completed;
        if(!current())return;
        final recipe={...values,'zoom':1.0,'x':0,'y':0,'rotation':0,'flip':0}
          ..removeWhere((k,v)=>k.startsWith('@'));
        final count=Platform.isAndroid?await androidBatchExport(context,recipe):
          await bridge.invokeMethod<int>(desktopInputs==null?'batchZip':'batchPaths',
          desktopInputs==null?recipe:{'recipe':recipe,'paths':desktopInputs});
        if(mounted&&count!=null)notice(context,Platform.isAndroid&&count==0?tr('Cancelled'):'$count PNG · ZIP');
        return;
      }
      if(await bridge.invokeMethod(action,false)==true&&mounted){
        if(_desktop&&(action=='export'||action=='exportDefault'))stationExports.add(id);
        // Only an explicitly successful single PNG export can request a
        // native toast; the native window decides if we are foreground.
        final result=_desktop&&(action=='export'||action=='exportDefault')
          ?await DesktopNotifications.exportCompleted(currentLanguage.code)
          :DesktopNotificationStatus.disabled;
        if(mounted&&DesktopNotifications.needsLocalNotice(result)){
          final path=WindowsFileActions.lastExportPath;
          if(_desktop&&action!='star'&&path!=null){
            ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(SnackBar(
              content:Text(tr('PNG exported')),action:SnackBarAction(label:tr('Reveal'),onPressed:(){
                if(current()&&WindowsFileActions.lastExportPath==path){
                  desktopExecuteCommand(desktopCommands().firstWhere((c)=>c.id=='reveal'));
                }
              })));
          }else{notice(context,tr(action=='star'?'Saved to Favourites':'PNG exported'));}
        }
      }
    }catch(e){
      if(_desktop&&current()&&(action=='export'||action=='exportDefault')){
        ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(SnackBar(
          content:Text(tr('Could not export PNG. Choose a writable folder.')),
          action:SnackBarAction(label:tr('Retry'),onPressed:(){
            if(current()&&!openingTransfer)unawaited(saveReadyPhoto('export'));
          })));
      }else if(mounted){notice(context,e);}
    }
    finally{if(mounted)setState(()=>openingTransfer=false);}
  }

  Widget sendShortcut(String label,IconData icon,VoidCallback? action,{String? command}){
    final button=TextButton(
      onPressed:action,style:TextButton.styleFrom(
        backgroundColor:_interactive,shape:const RoundedRectangleBorder(borderRadius:_cardRadius),
        padding:const EdgeInsets.symmetric(horizontal:2,vertical:5)),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        _StudioIcon(icon,size:19,color:action==null?_secondaryText:_accentInk),
        const SizedBox(height:3),
        Text(tr(label),textAlign:TextAlign.center,
          style:Theme.of(context).textTheme.labelMedium?.copyWith(fontSize:12)),
      ]));
    return Expanded(child:command==null?button:desktopCommandHint(label,command,button,enabled:action!=null));
  }

  Future<void> sendReadyToSkipper() async {
    if(!ready||openingTransfer)return;
    setState(()=>openingTransfer=true);
    try { await showPhoneTap(context,conserveMotion:motionConserve); }
    finally { if(mounted)setState(()=>openingTransfer=false); }
  }

  Future<void> openWindowsRemote() async {
    await showPhoneTap(context,conserveMotion:motionConserve);
    if(!mounted)return;
    savedShelfVersion++;
    await refreshProjects();
  }

  Widget readyToSend(BuildContext context,{required Animation<double> reveal})=>_GalleryTransferStage(
    hardware:hardware,
    reserveCompletion:hardware!='other'||_desktop,completionSummary:hardware!='other'||_desktop?describe(values):null,snugDock:true,
    artwork:preview(),
    caption:failed?'Preview could not be rendered':busy||picking?'Rendering preview':'Final frame preview',
    content:AnimatedBuilder(animation:reveal,
      builder:(_,child)=>Opacity(key:const ValueKey('ready-controls-reveal'),
        opacity:.72+.28*_Motion.settle.transform(reveal.value),child:child),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
      if(_desktop)...[
        _SkipperDestination(onPressed:ready&&!openingTransfer?sendReadyToSkipper:null),
        const SizedBox(height:12),
      ],
      compactSendSummary(openingTransfer||busy||picking?null:editSendSummary),
      if(failed)TextButton(onPressed:render,child:Text(tr('Retry preview'))),
      if((busy||picking)&&(ModalRoute.isCurrentOf(context)??true))const LinearProgressIndicator(minHeight:3),
      const SizedBox(height:8),
      Row(children:[
        sendShortcut('Replace',Icons.image_outlined,ready&&!openingTransfer?pick:null,command:'open'),
        const SizedBox(width:6),
        sendShortcut('Edit',Icons.tune_outlined,openingTransfer||picking?null:returnToEditor),
        const SizedBox(width:6),
        sendShortcut('Settings',Icons.settings_outlined,busy||picking||catalog.isEmpty||openingTransfer||openingSettings?null:studio,command:'settings'),
      ]),
    ])),
    action:FilledButton.icon(
      key:const ValueKey('gallery-send'),
      onPressed:ready&&!openingTransfer?review:null,
      style:_desktop?_desktopSaveStyle():FilledButton.styleFrom(minimumSize:const Size(0,56),shape:const StadiumBorder()),
      icon:_StudioIcon(openingTransfer?Icons.hourglass_top_rounded:_desktop?Icons.save_alt_rounded:hardware=='other'?Icons.share_outlined:Icons.nfc_outlined),
      label:Text(openingTransfer?tr('Preparing…'):_desktop?tr('Save to file'):confirmSend||hardware=='other'?tr('Review photo'):_sendToFrame(hardware),
        textAlign:TextAlign.center)));

  // The native host encodes comparison proofs as PNGs. Check their
  // signature, chunk boundaries and CRCs before caching or painting them.
  // This catches truncation and damaged transport/encoder output without
  // decoding a second full-resolution raster on the editor's hot path.
  static final _comparisonPngCrcTable=Uint32List.fromList(List<int>.generate(256,(value){
    var crc=value;
    for(int bit=0;bit<8;bit++)crc=(crc>>>1)^((crc&1)!=0?0xedb88320:0);
    return crc;
  }));
  bool _comparisonPngIntact(Uint8List? bytes){
    if(!mounted||bytes==null||bytes.length<45)return false;
    const signature=[137,80,78,71,13,10,26,10];
    for(int i=0;i<signature.length;i++)if(bytes[i]!=signature[i])return false;
    final data=ByteData.sublistView(bytes);
    int offset=8;
    bool imageData=false;
    while(offset<=bytes.length-12){
      final length=data.getUint32(offset);
      if(length>bytes.length-offset-12)return false;
      final type=data.getUint32(offset+4),end=offset+8+length;
      if(offset==8){
        if(type!=0x49484452||length!=13||data.getUint32(offset+8)==0||data.getUint32(offset+12)==0)return false;
      }else if(type==0x49484452)return false;
      var crc=0xffffffff;
      for(int i=offset+4;i<end;i++)crc=(crc>>>8)^_comparisonPngCrcTable[(crc^bytes[i])&255];
      if((crc^0xffffffff)!=data.getUint32(end))return false;
      if(type==0x49444154&&length>0)imageData=true; // IDAT
      if(type==0x49454e44)return length==0&&imageData&&end+4==bytes.length; // IEND
      offset=end+4;
    }
    return false;
  }
  Future<Uint8List?> _comparisonSnapshot()async{
    final bytes=await snapshot();
    if(_comparisonPngIntact(bytes))return bytes;
    if(identical(savedSnapshot,bytes))savedSnapshot=null;
    return null;
  }
  (int,String)? pendingPin;
  Future<void> pin()async{
    if(!ready||!editing)return;
    if(referenceSettings!=null){
      setState((){reference=null;referenceSettings=null;split=.5;});
      saveProject();
      return;
    }
    final request=(generation,project);
    if(pendingPin==request)return;
    pendingPin=request;
    final settings={...values};
    try{
      final bytes=await _comparisonSnapshot();
      if(!mounted||!editing||!ready||request!=(generation,project)||referenceSettings!=null)return;
      if(bytes==null||bytes.isEmpty){
        if(foreground&&ModalRoute.isCurrentOf(context)==true)notice(context,tr('Preview unavailable'));
        return;
      }
      setState((){reference=bytes;referenceSettings=settings;split=.5;});
      saveProject();
    }finally{
      // A repeated tap must not start a second capture that can restore A
      // after the first capture succeeded and the user explicitly cleared it.
      if(pendingPin==request)pendingPin=null;
    }
  }
  Future<void> refreshPinnedProof()async{
    final settings=referenceSettings;
    if(settings==null||reference!=null)return;
    final recipe={...settings},id=project,ticket=generation,wasEditing=editing;
    final base=(catalog['derivativeBase'],catalog['derivativeBaseIdentity']);
    bool valid()=>mounted&&project==id&&identical(referenceSettings,settings)&&
        mapEquals(settings,recipe)&&(catalog['derivativeBase'],catalog['derivativeBaseIdentity'])==base&&reference==null;
    Uint8List? bytes;
    try{bytes=await bridge.invokeMethod<Uint8List>('inkProof',recipe);}catch(_){}
    if(!valid())return;
    if(!_comparisonPngIntact(bytes)){
      // A restored pin is a reusable background proof, but its failure
      // belongs only to the editor visit that requested it.
      if(foreground&&generation==ticket&&editing==wasEditing&&!returningHome&&!picking&&
          ModalRoute.isCurrentOf(context)==true)notice(context,tr('Preview unavailable'));
      return;
    }
    setState(()=>reference=bytes);
  }
  String describe(Map<String,num> v){
    final name=catalog['Profile'][v['Profile']];
    final dither=catalog[name=='Manga'?'Mono':'Dither'][v['Dither']];
    return [optionName('Profile',name,proEdit),optionName('Color',catalog['Color'][v['Color']],proEdit),
      recipeLabel('Dither',dither,catalog,v),if(binaryInkDither(dither))tr(binaryInkName(v['1-bit ink'])),
      if(binaryThresholdDither(dither)&&v['PC-98']!=1)...[tr(binaryThresholdName(v['1-bit threshold'])),if(v['Invert 1-bit']==1)tr('Inverted')]].join(' · ');
  }
  bool comparingReference=false;
  Future<void> compare()async{
    if(!ready||!editing||!foreground||comparingReference||openingSettings||referenceSettings==null)return;
    final ticket=generation,id=project,current={...values},expectedSettings=referenceSettings;
    setState(()=>comparingReference=true);
    try{
      if(reference==null)await refreshPinnedProof();
      final a=reference,settings=referenceSettings;
      if(a==null||settings==null||!identical(settings,expectedSettings))return;
      // A new tool can become frontmost without changing the edit. Do
      // not let a delayed snapshot navigate over that tool.
      bool canPresent()=>mounted&&foreground&&editing&&project==id&&ModalRoute.isCurrentOf(context)==true;
      bool valid()=>canPresent()&&ready&&generation==ticket&&
          identical(reference,a)&&identical(referenceSettings,settings);
      if(!valid())return;
      final b=await _comparisonSnapshot();
      if(!valid())return;
      if(b==null||b.isEmpty){notice(context,tr('Preview unavailable'));return;}
      final choice=await openPage<int>(context,_ProofPair(a,b,describe(settings),describe(current),conserveMotion:motionConserve),waitForExit:true,conserveMotion:motionConserve);
      if(choice==null||!canPresent())return;
      // Auto may finish behind an open comparison. Its old proofs no longer
      // match the current edit: retain both recipes and explain how to retry.
      if(!valid()){
        notice(context,tr('The photo changed. Choose an option again.'));
        return;
      }
      setState((){
        reference=choice==2?b:null;
        referenceSettings=choice==2?current:null;
        split=.5;
      });
      if(choice!=1)change(settings);
      saveProject();
    }finally{if(mounted)setState(()=>comparingReference=false);}
  }
  bool comparingInk=false;
  Future<void> compareInk()async{
    if(!ready||!editing||comparingInk)return;
    final names=[for(final name in (catalog['Color'] as List).cast<String>())
      _archived(catalog,'Color',name)?'':name];
    final ticket=generation,id=project;
    setState(()=>comparingInk=true);
    try{
      final chosen=await openPage<int>(context,ColourComparison(names:names,settings:{...values},conserveMotion:motionConserve),waitForExit:true,conserveMotion:motionConserve);
      if(!mounted||!editing||project!=id||chosen==null)return;
      // Both comparison proofs depict the opening recipe. Auto can finish
      // behind the route; ask for a fresh choice rather than silently losing
      // the selection or applying a table based on an obsolete preview.
      if(ticket!=generation){
        notice(context,tr('The photo changed. Choose an option again.'));
        return;
      }
      if(chosen!=values['Color'])change({'Color':chosen});
    }finally{if(mounted)setState(()=>comparingInk=false);}
  }
  Future<void> mixer()async{
    final id=project,ticket=generation;
    _MixerRevision? current()=>mounted&&editing&&ready&&project==id?
      (generation:generation,settings:{...values}):null;
    final result=await openPage<Map<String,num>>(context,_Mixer({...values},ticket,current,lightweight:motionConserve),conserveMotion:motionConserve);
    // Auto may finish behind Mixer. Apply only the user's mixer deltas to
    // the current edit, and never return them to a different photo.
    if(!mounted||!editing||project!=id||result==null)return;
    if(result.entries.any((e)=>values[e.key]!=e.value))change(result);
  }
  bool _desktopTimingOpen=false;
  void timing(){
    if(_desktopTimingOpen)return;
    Widget dialog(BuildContext ctx){
      final report='${tr('Last completed requests, including queue time. Screen refresh is excluded.')}\n\n${tr('Draft')}\n${draftTime.isEmpty?"—":draftTime}\n\n${tr('Final')}\n${finalTime.isEmpty?"—":finalTime}'
        '${_lastHomeOpening.isEmpty?"":"\n\n$_lastHomeOpening"}'
        '${_lastHomeReturn.isEmpty?"":"\n\n$_lastHomeReturn"}'
        '${_lastAutoFrames.isEmpty?"":"\n\n${tr('Auto progress')}\n$_lastAutoFrames"}'
        '${_lastTransferFrames.isEmpty?"":"\n\n${tr('Transfer progress')}\n$_lastTransferFrames"}';
      if(_desktop){
        final theme=Theme.of(ctx),colors=theme.colorScheme;
        final sections=report.split('\n\n');
        // Keep the whole original report selectable in one operation, but
        // distinguish its headings from the raw metrics with desktop type.
        TextSpan section(int i){
          final text=sections[i],line=text.indexOf('\n');
          if(i==0)return TextSpan(text:text,style:theme.textTheme.bodyMedium?.copyWith(
            color:highContrast?colors.onSurface:colors.onSurfaceVariant));
          if(line<0)return TextSpan(text:text,style:theme.textTheme.titleSmall);
          return TextSpan(children:[
            TextSpan(text:text.substring(0,line),style:theme.textTheme.titleSmall),
            TextSpan(text:text.substring(line)),
          ]);
        }
        return DesktopFormDialog(title:tr('Preview timing'),width:480,
          content:SelectableText.rich(TextSpan(children:[
            for(int i=0;i<sections.length;i++)...[
              if(i>0)const TextSpan(text:'\n\n'),
              section(i),
            ],
          ]),key:const ValueKey('windows-preview-timing-report'),
            style:theme.textTheme.bodyMedium?.copyWith(fontFeatures:const [ui.FontFeature.tabularFigures()])),
          actions:[
            TextButton(key:const ValueKey('windows-preview-timing-close'),autofocus:true,
              onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close'))),
          ]);
      }
      return AlertDialog(title:Text(tr('Preview timing')),
        content:SingleChildScrollView(child:SelectableText(report)),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Close')))]);
    }
    if(_desktop){
      // A long-press can release while the modal's focus is entering.
      // Do not let that activation launch Auto behind the diagnostic.
      _desktopTimingOpen=true;
      unawaited(_motionActionDialog<void>(context,dialog,conserveMotion:motionConserve)
        .whenComplete((){_desktopTimingOpen=false;}));
    }else{
      showDialog(context:context,builder:dialog);
    }
  }
  String metrics(Map m,Stopwatch sw)=>'${m["width"]} px wide · ${sw.elapsedMilliseconds} ms\nResize ${m["resize"]} · ${m["cached"]==true?"cached raster":m["prepared"]==true?"reused adjustments":"new adjustments"}\nProcessing ${m["processing"]} ms · Output ${m["display"]} ms';
  void displayResult(dynamic result){
    final nextTexture=result is Map?result['texture']:null;
    final nextProof=result is Map?result['bytes']:result;
    final validTexture=nextTexture is int&&nextTexture>=0?nextTexture:null;
    final validProof=nextProof is Uint8List&&nextProof.isNotEmpty?nextProof:null;
    // Validate before replacing the last visible frame. A failed encoder
    // must not turn a good preview into an undecodable empty image.
    if(validTexture==null&&validProof==null)throw StateError('Missing preview');
    texture=validTexture;proof=validProof;
    gpu=false;
    if(homeAwaitingProof&&homeOpenedProject==project){
      final ticket=++homeDecodeTicket;
      if(validTexture!=null){homeAwaitingProof=false;}
      else if(validProof!=null){
        // Byte-backed hosts have no working texture. Keep Home on screen
        // until a real preview has decoded, not just until bytes arrive.
        unawaited(revealHomeProof(validProof,ticket,generation,project));
      }
    }
  }
  Future<void> revealHomeProof(Uint8List bytes,int ticket,int revision,String id)async{
    bool decoded=true;
    try{await precacheImage(MemoryImage(bytes),context,onError:(_,__)=>decoded=false);}
    catch(_){decoded=false;}
    if(!mounted||ticket!=homeDecodeTicket||revision!=generation||id!=project||!homeAwaitingProof)return;
    // A failing draft can be followed by an authoritative proof. If the
    // final preview also fails, reveal the normal editor retry state.
    if(!decoded&&busy)return;
    setState((){
      homeAwaitingProof=false;
      if(!decoded){proof=null;failed=true;}
    });
  }
  // Keep only the latest pending draft. Continuous sliders may display the
  // preceding low-resolution sample while the next one is being computed.
  Future<void> draft(int width)async{
    // A live GPU gesture does not need a CPU draft it will never display.
    if(dragging&&gpu)return;
    await _renders.draft(width,()=>mounted&&busy,(n)async{
        final ticket=generation;
        final clock=Stopwatch()..start();
        final data=await bridge.invokeMethod<Map>('draft',{...values,'previewWidth':n});
        if(!mounted||data==null||ticket!=generation||!busy)return;
        draftTime=metrics(data,clock);
        if(data['cached']!=true)previewBudget.observeDraft(n,clock.elapsedMilliseconds);
        if(!dragging||!gpu){
          if(proof!=null||texture!=null||gpu)updatePreview(()=>displayResult(data));
          else setState(()=>displayResult(data));
        }
    });
  }
  void invalidate(){
    _edits.gesture=null;
    ideaTimer?.cancel();
    autoResults=null;autoVisualFinishing=false;autoPresentPending=false;autoRetryPending=false;
    originalTimeout?.cancel();showOriginal=false;lensPoint=null;lensTicket++;
    snap.stop();stopInspectionWheel();
    generation++;_renders.cancel();
    busy=true;failed=false;savedSnapshot=null;displayRefreshActive=false;
    bridge.invokeMethod<void>('invalidate');
  }
  void beginDrag(bool showSource){
    final gesture=_edits.begin(values);
    invalidate();
    _edits.gesture=gesture;
    previewBudget.resetFramePressure();
    setState((){dragging=true;gpu=showSource&&hasTexture;});
  }
  // Modal routes are not rebuilt by the editor State. Notify only when a
  // settled recipe is submitted, not on every progress update or draft frame.
  final settledEditRevision=ValueNotifier<int>(0);
  int historyMotion=0;
  Future<void> presentCachedProof(Uint8List cached,int ticket)async{
    // The context-help miniature may be cached as bytes before Flutter has
    // decoded it. Keep the currently painted proof while it resolves, and
    // never let a late miniature replace a newer or completed edit.
    bool decoded=true;
    try{
      await precacheImage(MemoryImage(cached),context,onError:(_,__)=>decoded=false);
    }catch(_){return;}
    if(!decoded||!mounted||ticket!=generation||!busy)return;
    setState((){proof=cached;gpu=false;texture=null;});
  }
  void render({bool immediate=false,int direction=0}){
    historyMotion=direction;
    if(_desktop&&project.isNotEmpty)desktopTabs.putIfAbsent(project,()=>++desktopTabSequence);
    desktopCropDrag=null;
    if(_desktop&&desktopLivePreviewProject!=null&&desktopLivePreviewProject!=project)
      desktopStopLivePreview();
    final provisionalDrag=_edits.gesture;
    invalidate();
    constrainFill();
    // Only roll back this exact provisional entry, never an intervening
    // edit or an explicit Undo/Redo. The renderer still receives the settled edit.
    if(direction==0)_edits.settle(provisionalDrag,values);
    settledEditRevision.value++;
    final ticket=generation;
    setState((){
      dragging=false;
      if(immediate&&hasTexture)gpu=true;
    });
    saveProject();
    final cached=miniatures[jsonEncode(values)];
    if(cached!=null){unawaited(presentCachedProof(cached,ticket));}else{
      // A new photo has no previous proof to show during the full render.
      draft(proof==null&&texture==null?300:settledWidth);
    }
    // Only the expensive final pass waits for the control to settle.
    _renders.schedule(cached:cached!=null,draftCost:draftCost,render:()async{
      final clock=Stopwatch()..start();
      try{
        final result=await bridge.invokeMethod('render',{...values,'deferThumbnail':true});
        if(!mounted||ticket!=generation)return;
        if(result==null)throw StateError('Preview interrupted');
        if(result is Map){
          finalTime=metrics(result,clock);
          if(result['constrained'] is bool)constrained=result['constrained'] as bool;
          if(result['motionConstrained'] is bool)_updateMotionPressure(result['motionConstrained'] as bool);
        }
        setState((){
          displayResult(result);acceptThumbnail(result is Map?result:null,ticket);
          if(_desktop)desktopRecordApprovedStatistics(result,clock.elapsedMicroseconds,ticket,displayOnly:false);
          busy=false;
        });
        scheduleIdeas();
        saveProject();
        presentAutoWhenReady();
        if(_desktop)unawaited(desktopRefreshLivePreview());
      }catch(e){
        if(!mounted||ticket!=generation)return;
        setState((){failed=true;busy=false;gpu=false;homeAwaitingProof=false;homeDecodeTicket++;autoVisualFinishing=false;
          autoRetryPending=autoPresentPending;autoPresentPending=false;});error(e);
      }
    });
  }

  void retryEditorPreview(){
    if(Platform.isWindows&&DesktopWorker.instance.stopped.value){unawaited(recoverRenderer());return;}
    final results=autoRetryPending?autoResults:null;
    render();
    if(results!=null)setState((){
      autoResults=results;autoPresentPending=true;
      autoVisualFinishing=_operationArtworkEnabled(context);
    });
  }

  Widget fastView(BoxConstraints box,{bool clean=false}){
    final source=original!;
    final turns=values['rotation']!.toInt()~/90;
    final w=(source[turns.isOdd?2:1] as int).toDouble();
    final h=(source[turns.isOdd?1:2] as int).toDouble();
    final margin=values['Border']!*2*box.maxWidth/1200;
    final sx=(box.maxWidth-2*margin)/w,sy=(box.maxHeight-2*margin)/h;
    final scale=(values['fill']==1?(sx>sy?sx:sy):(sx<sy?sx:sy))*values['zoom']!;
    final sat=clean?1.0:values['Saturation']!/100,contrast=clean?1.0:values['Contrast']!/100;
    final shift=clean?0.0:128*(1-contrast)+values['Brightness']!;
    const luma=[54/256,183/256,19/256];
    final matrix=<double>[
      for(int i=0;i<3;i++)...[
        for(int j=0;j<3;j++)contrast*((i==j?sat:0)+(1-sat)*luma[j]),
        0,shift,
      ],0,0,0,1,0,
    ];
    return ColoredBox(color:Colors.white,child:Padding(padding:EdgeInsets.all(margin),
      child:ClipRect(child:OverflowBox(minWidth:0,minHeight:0,maxWidth:double.infinity,maxHeight:double.infinity,
        child:Transform.translate(offset:Offset(values['x']!*box.maxWidth/1200,values['y']!*box.maxHeight/1600),
          child:Transform.flip(flipX:values['flip']==1,child:SizedBox(width:w*scale,height:h*scale,
            child:ColorFiltered(colorFilter:ColorFilter.matrix(matrix),child:RotatedBox(quarterTurns:turns,
              child:_desktop&&source.length>4&&source[4] is Uint8List?Image.memory(source[4] as Uint8List,fit:BoxFit.fill,filterQuality:FilterQuality.low):Texture(textureId:source[0],filterQuality:FilterQuality.low))))))))));
  }
  List options(String key)=>catalog[key=='Dither'&&
    catalog['Profile'][values['Profile']]=='Manga'?'Mono':key];
  bool openingLooks=false;
  Future<void> looks()async{
    if(openingLooks||autoLocked)return;
    openingLooks=true;
    final projectId=project;
    bool samePhoto()=>mounted&&editing&&project==projectId&&!autoLocked;
    bool foreground()=>samePhoto()&&this.foreground&&!returningHome&&!openingTransfer&&
      !finishingEditor&&!picking&&ModalRoute.isCurrentOf(context)==true;
    try{
      final data=await bridge.invokeMapMethod<String,dynamic>('settings');
      // The settings read can outlive the editor's original menu. Do not
      // open Saved looks over a tool the user has since chosen.
      if(!foreground())return;
      final ticket=generation;
      final saved=jsonDecode(data?['presets']??'{}') as Map;
      final names=saved.keys.cast<String>().toList().reversed.toList();
      final base={...values};
      bool inspected=false;
      Map<String,num> candidate(int id,[Map<String,num>? current]){
        final edit=current??base;
        final look=migrateLook(saved[names[id]],catalog,current:edit);
        return {...edit,for(int i=0;i<27;i++)'mix$i':0,for(final e in look.entries)
          if(edit.containsKey(e.key)&&!_framing.contains(e.key))e.key:e.value};
      }
      final selected=List.generate(names.length,(i)=>i).indexWhere((i)=>
        candidate(i).entries.every((e)=>base[e.key]==e.value));
      ModalRoute<dynamic>? looksRoute;
      final choice=await _adaptiveTool<int>(context:context,
        sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),isScrollControlled:true,
        useSafeArea:true,showDragHandle:true,backgroundColor:surface,
        builder:(ctx){
          looksRoute=ModalRoute.of(ctx);
          final options=_OptionBrowser('Looks',names,selected,candidate,conserveMotion:motionConserve,onInspectedSelection:()=>inspected=true,
            position:cataloguePositions.putIfAbsent('Looks',_CataloguePosition.new));
          return motionConserve?options:_depthEntrance(looksRoute?.animation,options,sheet:true);
        });
      if(!samePhoto()||choice==null)return;
      if(choice<0){
        // Capture the edit at the explicit selection, but let the browser
        // finish closing before focusing the name field and its keyboard.
        final edit={...values};
        await looksRoute?.completed;
        if(!foreground())return;
        if(await saveLook(context,saved,edit,conserveMotion:motionConserve)&&samePhoto()){
          ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
            SnackBar(content:Text(tr('Look saved'))));
        }
      }else if(choice<names.length){
        // A named recipe can be applied to the current photo, preserving its
        // framing. An inspected proof must still match the edit it depicted.
        if(ticket!=generation&&inspected){
          notice(context,tr('The photo changed. Choose an option again.'));
          return;
        }
        change(candidate(choice,{...values}));
      }
    }catch(e){if(foreground())error(e);}finally{openingLooks=false;}
  }

  Future<void> browse({bool audition=false,String? initialGroup,String? category})async{
    if(!foreground||autoLocked)return;
    final ticket=generation,projectId=project;
    final key=category??tab;
    final list=List.of(options(key));
    final baseline={...values};
    bool inspected=false;
    bool samePhoto()=>mounted&&editing&&project==projectId&&!autoLocked;
    void retryChoice()=>notice(context,tr('The photo changed. Choose an option again.'));
    // Rendering and committing use identical settings, including profile resets.
    // An explicit catalogue choice can also be resolved against a newer edit.
    Map<String,num> candidate(int id,[Map<String,num>? current]){
      final base=current??baseline;
      if(key=='Profile')return profileEdit(id,catalog,base);
      return {...base,key:id,if(key=='Dither')'PC-98':0};
    }
    // Mono and colour dithering lists have different IDs and lengths. Quick
    // and Pro Edit also expose different options, so never share their offsets.
    final kind=key=='Dither'&&catalog['Profile'][baseline['Profile']]=='Manga'?'Mono':key;
    final position=initialGroup!=null?(_CataloguePosition()..group=initialGroup):cataloguePositions.putIfAbsent('$kind/${cataloguePro(key)}',_CataloguePosition.new);
    final browser=_OptionBrowser(key,list,baseline[key]!.toInt(),candidate,catalog:catalog,position:position,
      shelf:shelf,pro:cataloguePro(key),shared:optionCache,recommendation:recommendedOption(key),allowAudition:true,conserveMotion:motionConserve,
      onInspectedSelection:()=>inspected=true,
      derivativeBase:catalog['derivativeBase'] as String?);
    int? choice;
    if(!audition){
      ModalRoute<dynamic>? route;
      choice=await _adaptiveTool<int>(context:context,sheetAnimationStyle:motionConserve?AnimationStyle.noAnimation:_sheetMotion(context),isScrollControlled:true,
        useSafeArea:true,showDragHandle:true,backgroundColor:surface,builder:(ctx){route=ModalRoute.of(ctx);return motionConserve?browser:_depthEntrance(route?.animation,browser,sheet:true);});
      if(choice==-2||choice==-3)await route?.completed;
    }
    if(!samePhoto())return;
    // A catalogue shortcut opens a new route only after its sheet exits.
    // A focus loss during that exit must require a fresh foreground tap;
    // ordinary selected recipes retain their existing commit behavior.
    if((audition||choice==-2||choice==-3)&&(!foreground||returningHome||
        finishingEditor||openingTransfer||picking))return;
    if(choice==-3&&key=='Profile'){await looks();return;}
    if(audition||choice==-2){
      if(browser.quickProfile&&browser.availableIds.isEmpty)return;
      if(!_desktop&&proEdit&&key=='Dither'&&
          desktopDitherComparisonIds(catalog,baseline).length<2)return;
      if(ticket!=generation){retryChoice();return;}
      audition=true;
      choice=await openPage<int>(context,_Audition(browser),waitForExit:true,conserveMotion:motionConserve);
    }
    if(choice==null||choice<0||choice>=list.length||!samePhoto())return;
    if(audition&&!_desktop&&proEdit&&key=='Dither'&&
        !desktopDitherComparisonIds(catalog,baseline).contains(choice))return;
    final name=list[choice] as String;
    if(ticket!=generation){
      // Never apply a preview of a superseded edit. A plain catalogue tap
      // can still select its named option without reverting Auto's changes.
      if(audition||inspected){retryChoice();return;}
      final current=options(key);
      final id=choice<current.length&&current[choice]==name?choice:current.indexOf(name);
      if(id<0||name.isEmpty){retryChoice();return;}
      if(key=='Profile'){
        if(!await stationProfile(candidate(id,{...values})))return;
      }
      else change({key:id,if(key=='Dither')'PC-98':0});
    }else if(key=='Profile'){
      if(!await stationProfile(candidate(choice)))return;
    }else{change(candidate(choice));}
    try{
      await shelf.used(key,name);
    }on PlatformException catch(e){error(e);}
  }
  final previewMotion=ValueNotifier<int>(0),sliderMotion=ValueNotifier<int>(0);
  void updatePreview(VoidCallback update){
    if(!mounted)return;
    update();previewMotion.value++;
  }
  Offset? lensPoint;
  _ProofFrame? get editorFrame=>texture!=null?_ProofFrame.texture(texture!):
      proof==null?null:_ProofFrame.bytes(proof!);
  _ProofFrame? lensImage;
  int magnification=4,lensTicket=0;
  Future<void> inspectPixel(Offset point,double width)async{
    updatePreview((){
      lensPoint=point;
      lensImage=reference!=null&&point.dx<width*split?_ProofFrame.bytes(reference!):editorFrame;
    });
  }
  void hideLens(){
    lensTicket++;
    if(mounted&&lensPoint!=null)updatePreview((){lensPoint=null;lensImage=null;});
  }
  Widget loupe(Size size){
    final point=lensPoint!;
    final centre=Offset(size.width/2,size.height/2);
    final sample=editing&&!framing?(point-centre-inspectionOffset(size))/inspectionZoom+centre:point;
    final diameter=math.min(148.0,size.shortestSide*.52);
    final radius=diameter/2;
    final scale=magnification/MediaQuery.devicePixelRatioOf(context);
    final x=(sample.dx*1200/size.width).floor().clamp(0,1199);
    final y=(sample.dy*1600/size.height).floor().clamp(0,1599);
    return IgnorePointer(child:Stack(children:[
      Positioned(left:point.dx-9,top:point.dy-9,child:Container(width:18,height:18,
        decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:Colors.white,width:2),
          boxShadow:const [BoxShadow(color:Colors.black54,blurRadius:3)]))),
      Positioned(left:point.dx<size.width/2?size.width-diameter:0,
        top:point.dy<size.height/2?size.height-diameter:0,
        child:Container(width:diameter,height:diameter,
          foregroundDecoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:_proEditorActive.value?_accentInk:accent,width:3)),
          child:ClipOval(child:ColoredBox(color:surface,child:Stack(children:[
            if(lensImage!=null)Positioned(
              left:radius-(x+.5)*scale,top:radius-(y+.5)*scale,
              width:1200*scale,height:1600*scale,
              child:lensImage!.image())
            else Center(child:_StudioIcon(Icons.zoom_in_outlined,color:_proEditorActive.value?_accentInk:accent)),
            Align(alignment:const Alignment(0,.82),child:Chip(
              visualDensity:VisualDensity.compact,label:Text('$magnification×'))),
          ]))))),
    ]));
  }
  void endHold(){
    originalTimeout?.cancel();
    if(showOriginal)updatePreview(()=>showOriginal=false);
    hideLens();
  }
  // Inspection is viewport state, deliberately absent from values and undo.
  // Like the full A/B comparison, keep offsets relative to the unzoomed
  // proof so rotating or resizing the editor preserves its inspected region.
  double inspectionZoom=1,inspectionStart=1;
  Offset inspectionPan=Offset.zero,inspectionAnchor=Offset.zero,inspectionTap=Offset.zero;
  bool showGrid=false;
  void toggleCompositionGrid()=>setState(()=>showGrid=!showGrid);
  void toggleInspectionMode()=>setState(()=>inspectMode=!inspectMode);
  void returnToEditor()=>setState(()=>editing=true);
  int? desktopPanPointer,desktopPanGeneration;
  Offset inspectionOffset(Size size)=>Offset(inspectionPan.dx*size.width,inspectionPan.dy*size.height);
  Offset inspectionPoint(Offset point,Size size)=>Offset(point.dx/size.width-.5,point.dy/size.height-.5);
  Offset inspectionClamp(Offset pan,double zoom){
    final limit=math.max(0.0,zoom-1)/2;
    return Offset(pan.dx.clamp(-limit,limit),pan.dy.clamp(-limit,limit));
  }
  bool get framing=>editing&&section=='Frame';
  // Accumulate wheel impulses against the intended scale, not an intermediate
  // animated frame. Work in normalized proof coordinates so window resize
  // never shifts the inspected region or requests a new native render.
  AnimationController? _inspectionWheelClock;
  double? _inspectionWheelTarget;
  double _inspectionWheelStart=1;
  Offset _inspectionWheelPan=Offset.zero,_inspectionWheelPoint=Offset.zero;
  int? _inspectionWheelGeneration;
  bool get _inspectionWheelAnimated=>!dragging&&!motionConserve&&
      !WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations&&
      _decorativeMotionEnabled(context);
  void stopInspectionWheel(){
    _inspectionWheelClock?.stop();_inspectionWheelTarget=null;_inspectionWheelGeneration=null;
  }
  void _applyInspectionWheel(double next){
    updatePreview((){
      inspectionPan=inspectionClamp(_inspectionWheelPoint-
        (_inspectionWheelPoint-_inspectionWheelPan)*(next/_inspectionWheelStart),next);
      inspectionZoom=next;
    });
  }
  void _tickInspectionWheel(){
    final target=_inspectionWheelTarget;
    if(target==null)return;
    if(!desktopCommandsAvailable||!editing||framing||dragging||generation!=_inspectionWheelGeneration){
      stopInspectionWheel();return;
    }
    final t=_inspectionWheelAnimated?_Motion.settle.transform(_inspectionWheelClock!.value):1.0;
    // Interpolate log scale, so equal wheel impulses have equal visual weight.
    _applyInspectionWheel(_inspectionWheelStart*math.pow(target/_inspectionWheelStart,t).toDouble());
    if(t>=1)stopInspectionWheel();
  }
  void inspectionWheel(double delta,Offset point){
    if(!delta.isFinite||delta==0)return;
    final target=((_inspectionWheelTarget??inspectionZoom)*math.exp(-delta*.0018)).clamp(1.0,10.0).toDouble();
    stopInspectionWheel();
    _inspectionWheelStart=inspectionZoom;_inspectionWheelPan=inspectionPan;_inspectionWheelPoint=point;
    if(!_inspectionWheelAnimated||target==inspectionZoom){_applyInspectionWheel(target);return;}
    _inspectionWheelTarget=target;_inspectionWheelGeneration=generation;
    final clock=_inspectionWheelClock??=AnimationController(vsync:this,
      duration:const Duration(milliseconds:_Motion.fast))..addListener(_tickInspectionWheel);
    clock.forward(from:0);
  }
  void resetInspection(){stopInspectionWheel();inspectionZoom=1;inspectionPan=Offset.zero;desktopPanPointer=null;desktopPanGeneration=null;}
  Widget preview({Widget? frameLight}){
    if(proof==null&&texture==null&&!gpu)return Center(child:failed
      ?Text(tr('Preview unavailable'),textAlign:TextAlign.center)
      :const CircularProgressIndicator());
    // The rounded mask is presentation-only while Auto's perimeter light
    // is present. Idle editing still exposes every pixel of the actual crop.
    final rounded=frameLight!=null;
    final radius=rounded?BorderRadius.circular(NeonFramePainter.cornerRadius):BorderRadius.zero;
    final settledArtwork=!editing||homeOpenedProject==project;
    // Ready is the approved image, not a new preview. Keep it at its
    // final size; only the secondary Ready controls acknowledge arrival.
    return TweenAnimationBuilder<double>(key:ValueKey(project),duration:settledArtwork||motionConserve?Duration.zero:_motion(context,200),
      tween:Tween(begin:settledArtwork?1:.975,end:1),curve:_Motion.settle,
      builder:(_,scale,child){
        final proofView=Transform.scale(key:const ValueKey('editor-artwork-scale'),scale:scale,child:child);
        return _desktop?proofView:ColoredBox(color:rounded?Colors.transparent:_androidArtworkMat,child:proofView);
      },
      child:Center(child:HeroMode(enabled:editing&&!motionConserve&&_decorativeMotionEnabled(context),
        child:Hero(tag:_proofFlight,flightShuttleBuilder:(_,__,___,____,_____)=>editorFrame?.image()??const SizedBox.shrink(),child:AspectRatio(key:_desktop&&editing?stationProofKey:null,aspectRatio:.75,child:Stack(
        fit:StackFit.expand,clipBehavior:Clip.none,children:[RepaintBoundary(child:DecoratedBox(
      decoration:BoxDecoration(borderRadius:radius,boxShadow:!_desktop&&(_oled||highContrast)?null:const [
        BoxShadow(blurRadius:24,offset:Offset(0,6),color:Colors.black54)]),
      child:ValueListenableBuilder<int>(valueListenable:previewMotion,builder:(_,__,___)=>LayoutBuilder(builder:(_,box){
      final factor=1200/box.maxWidth;
      final size=box.biggest;
      final inspect=editing&&!framing&&!autoLocked;
      void nativeZoom(Offset anchor){
        updatePreview((){
          final native=(1200/(size.width*MediaQuery.devicePixelRatioOf(context))).clamp(1.0,10.0).toDouble();
          final next=(inspectionZoom-native).abs()<.01?1.0:native;
          inspectionPan=inspectionClamp(anchor-(anchor-inspectionPan)*(next/inspectionZoom),next);
          inspectionZoom=next;
        });
      }
      Widget originalControl(Widget child){
        if(_desktop)return child;
        return Semantics(container:true,button:true,label:tr('Hold for original'),
          key:const ValueKey('android-original-action'),
          onTap:(){
            if(!desktopCommandsAvailable||!editing||!hasTexture)return;
            if(showOriginal){endHold();return;}
            originalTimeout?.cancel();
            updatePreview(()=>showOriginal=true);
            originalTimeout=Timer(const Duration(seconds:3),(){
              if(mounted&&showOriginal)endHold();
            });
          },
          customSemanticsActions:inspect?{
            semantics.CustomSemanticsAction(label:'${tr("Zoom in")} · 1:1'):(){
              if(desktopCommandsAvailable&&editing&&!framing)nativeZoom(Offset.zero);
            },
          }:null,child:child);
      }
      Widget viewport(Widget child)=>inspect?Transform.translate(offset:inspectionOffset(size),
        child:Transform.scale(scale:inspectionZoom,child:child)):child;
      return ClipRect(child:Stack(fit:StackFit.expand,children:[
        Listener(
        onPointerDown:_desktop&&inspect?(event){
          stopInspectionWheel();
          if(event.kind!=PointerDeviceKind.mouse||!desktopCommandsAvailable)return;
          if((event.buttons&kMiddleMouseButton)!=0||
              (event.buttons&kPrimaryMouseButton)!=0&&HardwareKeyboard.instance.logicalKeysPressed.contains(LogicalKeyboardKey.space)){
            desktopPanPointer=event.pointer;desktopPanGeneration=generation;
          }
        }:null,
        onPointerMove:_desktop&&inspect?(event){
          if(event.pointer!=desktopPanPointer||desktopPanGeneration!=generation||!desktopCommandsAvailable)return;
          updatePreview(()=>inspectionPan=inspectionClamp(inspectionPan+
            Offset(event.delta.dx/size.width,event.delta.dy/size.height),inspectionZoom));
        }:null,
        onPointerUp:_desktop?(event){if(event.pointer==desktopPanPointer){desktopPanPointer=null;desktopPanGeneration=null;}}:null,
        onPointerCancel:_desktop?(event){if(event.pointer==desktopPanPointer){desktopPanPointer=null;desktopPanGeneration=null;}}:null,
        onPointerSignal:_desktop&&inspect?(event){
          if(event is! PointerScrollEvent||!desktopCommandsAvailable)return;
          GestureBinding.instance.pointerSignalResolver.register(event,(_){
            if(!desktopCommandsAvailable||framing)return;
            inspectionWheel(event.scrollDelta.dy,inspectionPoint(event.localPosition,size));
          });
        }:null,
        child:GestureDetector(
        onSecondaryTapUp:_desktop&&editing?(event)=>desktopPreviewMenu(event.globalPosition):null,
        onTap:editing&&ready&&!dragging&&!openingTransfer&&referenceSettings==null
          ?()=>fullPreview(immersive:true):null,
        onDoubleTapDown:inspect?(d)=>inspectionTap=inspectionPoint(d.localPosition,size):null,
        onDoubleTap:inspect?()=>nativeZoom(inspectionTap):null,
        onLongPressStart:editing&&ready?(d){
          if(!foreground)return;
          originalTimeout?.cancel();
          if(inspectMode||!hasTexture){inspectPixel(d.localPosition,box.maxWidth);}
          else{updatePreview(()=>showOriginal=true);}
        }:null,
        onLongPressMoveUpdate:editing&&ready&&(inspectMode||!hasTexture)?(d)=>updatePreview((){
          if(!foreground||lensPoint==null)return;
          lensPoint=d.localPosition;
          if(reference!=null)lensImage=d.localPosition.dx<box.maxWidth*split?_ProofFrame.bytes(reference!):editorFrame;
        }):null,
        onLongPressEnd:(_)=>endHold(),onLongPressCancel:endHold,
        onScaleStart:editing?(s){
          if(_desktop&&desktopPanPointer!=null)return;
          if(_desktop)stopInspectionWheel();
          // The gesture recognizer survives a section change. Keep its
          // original mode and generation rather than reading the new tab.
          scaleGestureFraming=!inspect;
          if(inspect){
            scaleGestureGeneration=generation;
            inspectionStart=inspectionZoom;
            inspectionAnchor=(inspectionPoint(s.localFocalPoint,size)-inspectionPan)/inspectionZoom;
            return;
          }
          beginDrag(true);scaleGestureGeneration=generation;
          startZoom=values['zoom']!.toDouble();
          origin=Offset(values['x']!.toDouble(),values['y']!.toDouble());
          anchor=s.localFocalPoint*factor-const Offset(600,800);
        }:null,
        onScaleUpdate:editing?(s){
          if(desktopPanPointer!=null||scaleGestureFraming!=(!inspect)||scaleGestureGeneration!=generation)return;
          if(inspect){
            updatePreview((){
              inspectionZoom=(inspectionStart*s.scale).clamp(1.0,10.0).toDouble();
              inspectionPan=inspectionClamp(inspectionPoint(s.localFocalPoint,size)-inspectionAnchor*inspectionZoom,inspectionZoom);
            });
            return;
          }
          final zoom=(startZoom*s.scale).clamp(.3,6.0);
          final offset=s.localFocalPoint*factor-const Offset(600,800)-(anchor-origin)*(zoom/startZoom);
          values.addAll({'zoom':zoom,'x':offset.dx.clamp(-1200,1200),'y':offset.dy.clamp(-1600,1600)});
          updatePreview((){});
        }:null,
        onScaleEnd:editing?(_){
          final settle=scaleGestureFraming==true&&scaleGestureGeneration==generation&&dragging;
          scaleGestureFraming=null;scaleGestureGeneration=null;
          if(settle)releaseFrame();
        }:null,
        child:ClipRRect(borderRadius:radius,clipBehavior:rounded?Clip.antiAlias:Clip.none,
          child:Stack(fit:StackFit.expand,children:[
          viewport(_desktop&&inspect&&stationHoverBytes!=null&&stationHoverRevision==generation&&
            (desktopHistoryVisible||stationHistory)
            ?Image.memory(stationHoverBytes!,fit:BoxFit.fill)
            :_desktop&&inspect&&stationInspecting
            ?Image.memory(stationRaster!,fit:BoxFit.fill,filterQuality:FilterQuality.none)
            :gpu?fastView(box):AnimatedSwitcher(duration:dragging||motionConserve?Duration.zero:_motion(context,historyMotion==0?100:120),
            transitionBuilder:(child,a)=>FadeTransition(opacity:a,child:SlideTransition(
              position:Tween(begin:Offset(historyMotion*.035,0),end:Offset.zero).animate(a),child:child)),
            layoutBuilder:(active,old)=>Stack(fit:StackFit.expand,children:[...old,if(active!=null)active]),
            child:texture!=null?Texture(key:ValueKey(texture),textureId:texture!,filterQuality:inspect&&inspectionZoom>1?FilterQuality.none:FilterQuality.medium)
              // Keep the byte-backed Image state across successive drafts and
              // final replies. Its gapless playback can retain the actual
              // painted proof until the new PNG decodes, without fading to
              // an empty frame. The enclosing project key still resets it
              // for a different photo.
              :_desktop?desktopBytePreview(proof!,inspect&&inspectionZoom>1?FilterQuality.none:FilterQuality.medium):
                Image.memory(proof!,key:const ValueKey('editor-byte-proof'),fit:BoxFit.fill,gaplessPlayback:true,filterQuality:inspect&&inspectionZoom>1?FilterQuality.none:FilterQuality.medium))),
          if(editing&&!autoLocked&&reference!=null)
            ClipRect(child:Align(alignment:Alignment.centerLeft,child:SizedBox(
              width:box.maxWidth,height:box.maxHeight,child:ClipPath(clipper:_Split(split),
                child:viewport(Image.memory(reference!,fit:BoxFit.fill)))))),
          if(editing&&!autoLocked&&showOriginal&&hasTexture)...[
            IgnorePointer(child:viewport(fastView(box,clean:true))),
            Positioned(top:10,left:0,right:0,child:IgnorePointer(child:Center(
              child:DecoratedBox(decoration:BoxDecoration(color:Colors.black87,borderRadius:_panelRadius),
                child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),
                  child:Text(tr('Original'),style:const TextStyle(color:Colors.white,fontSize:15,fontWeight:FontWeight.w600))))))),
          ],
          if((framing||_desktop&&editing)&&!autoLocked&&showGrid)Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:const _CompositionGrid()))),
        ])))),
          if(inspect&&inspectionZoom>1.01)Positioned(bottom:6,right:6,child:IconButton(tooltip:desktopCommandTooltip('Reset inspection zoom','resetZoom'),
            onPressed:()=>updatePreview(resetInspection),style:IconButton.styleFrom(backgroundColor:Colors.black54,foregroundColor:Colors.white),
            icon:const _StudioIcon(Icons.fit_screen_outlined))),
          if(_desktop&&framing&&!autoLocked&&hasTexture)
            ...desktopCropHandles(size),
          if(editing&&!autoLocked&&referenceSettings==null)Positioned(
            right:_desktop&&framing&&hasTexture?box.maxWidth/2-24:4,top:4,child:IconButton(
            tooltip:tr('Full screen'),onPressed:ready?fullPreview:null,
            style:IconButton.styleFrom(backgroundColor:Colors.black54,foregroundColor:Colors.white),
            icon:const _StudioIcon(Icons.fullscreen_outlined))),
          if(editing&&!autoLocked&&reference!=null)...[
            Positioned(left:split*box.maxWidth-(_desktop?20:24),top:0,bottom:0,width:_desktop?40:48,child:_desktopProofControl(GestureDetector(
              behavior:HitTestBehavior.opaque,onHorizontalDragUpdate:(d){
                // A pointer that began before Home/Done can keep delivering
                // updates while the save is pending. Do not move the saved A/B split.
                if(!editing||autoLocked||returningHome||finishingEditor||openingTransfer||picking)return;
                updatePreview((){
                  split=(split+d.delta.dx/box.maxWidth).clamp(.04,.96);
                  saveProject();
                });
              },child:Stack(alignment:Alignment.center,children:[
                Container(width:2,color:Colors.white),
                CircleAvatar(radius:16,backgroundColor:_proEditorActive.value?_accentInk:accent,
                  child:_StudioIcon(Icons.swap_horiz,color:_proEditorActive.value?_onAccent:Colors.black)),
              ])),label:'Split view',touchAdjustable:true,position:split,minimum:.04,maximum:.96,move:(step){
                if(!desktopCommandsAvailable||!editing||reference==null)return;
                updatePreview((){split=(split+step).clamp(.04,.96);saveProject();});
              })),
          ],
          if(editing&&!autoLocked&&referenceSettings!=null)
            Positioned(top:6,right:6,child:FilledButton.tonalIcon(
              onPressed:ready&&!comparingReference&&!openingSettings?compare:null,icon:const _StudioIcon(Icons.fullscreen_outlined),label:const Text('A/B'))),
          if(editing&&!autoLocked&&hasTexture)Positioned(top:5,left:5,child:originalControl(Tooltip(excludeFromSemantics:!_desktop,message:tr('Hold for original'),
            triggerMode:TooltipTriggerMode.manual,child:Listener(
              onPointerDown:(_){originalTimeout?.cancel();if(foreground)updatePreview(()=>showOriginal=true);},
              onPointerUp:(_)=>updatePreview(()=>showOriginal=false),
              onPointerCancel:(_)=>updatePreview(()=>showOriginal=false),
              child:CircleAvatar(radius:_desktop?22:24,backgroundColor:Colors.black54,
                child:const _StudioIcon(Icons.visibility_outlined,color:Colors.white,size:21)))))),
          if(editing&&!autoLocked&&lensPoint!=null)loupe(box.biggest),
      ]));
    })))),
      if(frameLight!=null)frameLight,
      ]))))));
  }
  bool cropPending=false;
  Future<void> suggestCrop()async{
    if(cropPending||!ready||autoLocked)return;
    final ticket=generation,id=project;
    bool current()=>mounted&&editing&&ready&&ticket==generation&&project==id&&tab=='Frame'&&
      !autoLocked&&!dragging&&!finishingEditor&&!returningHome&&ModalRoute.isCurrentOf(context)==true;
    setState(()=>cropPending=true);
    try{
      final offsets=await bridge.invokeListMethod<int>('smartFrame');
      if(!current())return;
      if(offsets==null||offsets.length!=2){notice(context,tr('Preview unavailable'));return;}
      change({'fill':1,'zoom':1,'x':offsets[0],'y':offsets[1]});
    }catch(e){if(current())error(e);}
    finally{if(mounted)setState(()=>cropPending=false);}
  }
  Widget tools(){
    const reset={'x':0,'y':0,'zoom':1};
    if(tab=='Frame')return Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
      for(final f in ['Fit','Fill'])Flexible(child:ChoiceChip(padding:EdgeInsets.zero,labelPadding:const EdgeInsets.symmetric(horizontal:6),label:FittedBox(fit:BoxFit.scaleDown,child:Text(tr(f))),showCheckmark:false,
        selected:values['fill']==(f=='Fit'?0:1),
        onSelected:(_)=>change({...reset,'fill':f=='Fit'?0:1}))),
      IconButton(key:const ValueKey('smart-frame'),tooltip:tr('Smart framing'),
        icon:_StudioIcon(cropPending?Icons.hourglass_top:Icons.center_focus_strong),
        onPressed:ready&&!cropPending?suggestCrop:null),
      IconButton(tooltip:tr('Rotate'),icon:const _StudioIcon(Icons.rotate_right_outlined),
        onPressed:()=>change({...reset,'rotation':(values['rotation']!+90)%360})),
      IconButton(tooltip:desktopCommandTooltip('Composition grid','grid'),isSelected:showGrid,icon:const _StudioIcon(Icons.grid_3x3),
        onPressed:toggleCompositionGrid),
      IconButton(tooltip:tr('Mirror'),isSelected:values['flip']==1,icon:const _StudioIcon(Icons.flip_outlined),
        onPressed:()=>change({'flip':1-values['flip']!})),
    ]);
    if(tab=='Dither'&&reason('Strength')==null)return precision('Strength',finish:true);
    if(tab=='Adjust')return precision(adjust);
    if(!_desktop&&!proEdit&&tab=='Profile'){
      return Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        SizedBox(height:48,child:TextButton(
          onPressed:()=>browse(initialGroup:'All'),onLongPress:()=>helpFor(tab),
          child:Row(children:[
            Expanded(child:Text(currentName(tab),maxLines:1,overflow:TextOverflow.ellipsis)),
            const _StudioIcon(Icons.expand_more),
          ]))),
        Row(key:const ValueKey('quick-profile-actions'),mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
          IconButton(tooltip:tr('Favourites'),onPressed:()=>browse(initialGroup:'Favourites'),icon:const _StudioIcon(Icons.favorite_outline)),
          IconButton(tooltip:tr('Recent'),onPressed:()=>browse(initialGroup:'Recent'),icon:const _StudioIcon(Icons.history)),
          IconButton(tooltip:tr('Saved looks'),onPressed:looks,icon:const _StudioIcon(Icons.bookmarks_outlined)),
        ]),
      ]);
    }
    return ListTile(shape:RoundedRectangleBorder(borderRadius:_cardRadius),
      tileColor:_interactive,onTap:browse,onLongPress:()=>helpFor(tab),leading:_StudioIcon(categories[tab],color:_accentInk),
      title:Text(currentName(tab),maxLines:2,overflow:TextOverflow.ellipsis),
      trailing:tab=='Color'&&catalogOptionIds('Color',catalog['Color'],catalog:catalog).length>1
        ?IconButton(tooltip:tr('Compare colours'),onPressed:ready&&!comparingInk?compareInk:null,
            icon:comparingInk?const SizedBox.square(dimension:18,child:CircularProgressIndicator(strokeWidth:2)):const _StudioIcon(Icons.compare_outlined))
        :_StudioIcon(Icons.expand_more,color:_accentInk));
  }
  Widget summary()=>SizedBox(height:math.max(48.0,MediaQuery.textScalerOf(context).scale(14)*2.5),child:Row(children:[
    for(final key in ['Profile','Color','Dither'])
      Expanded(flex:key=='Dither'?5:4,child:Padding(
        padding:const EdgeInsets.symmetric(horizontal:2),
        child:Builder(builder:(context){
          final name=currentName(key);
          return Tooltip(message:'${sectionName(key)} · $name',child:Material(
            color:tab==key?_accentInk:_interactive,
            borderRadius:_cardRadius,child:InkWell(
              borderRadius:_cardRadius,
              onTap:(){setState(()=>tab=key);browse();},
              child:Padding(padding:const EdgeInsets.symmetric(horizontal:5),
                child:Center(child:RichText(textAlign:TextAlign.center,maxLines:2,
                  overflow:TextOverflow.ellipsis,textScaler:MediaQuery.textScalerOf(context),
                  text:TextSpan(text:name,style:TextStyle(color:tab==key?_onAccent:_primaryText,
                    fontSize:14,height:1.15,fontWeight:FontWeight.w600))))))));
        }))),
  ]));

  Widget tray()=>Material(color:Colors.transparent,
    clipBehavior:Clip.antiAlias,borderRadius:_panelRadius,
    child:Column(mainAxisSize:MainAxisSize.min,children:[
            SizedBox(height:controlHeight(context),child:Padding(padding:const EdgeInsets.symmetric(horizontal:8),
              // Mode changes can rename and replace the selected tools without
              // changing the section. Reveal just the active new controls;
              // the framing tools are identical in both modes.
              child:Center(child:_EditorTrayReveal(tab:tab=='Frame'?tab:'$tab/$proEdit',animate:!motionConserve&&!highContrast,
                child:optionsBar())))),
            inlineHint(),
            Divider(height:1,color:_hairline),
            sectionBar(),
          ]));
  @override Widget build(BuildContext context)=>Theme(
    data:Theme.of(context),
    child:Builder(builder:(ctx){
      final page=studioBody(ctx);
      final showSplash=launching&&_decorativeMotionEnabled(ctx);
      if(launching&&!showSplash){
        WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)finishLaunch();});
      }
      final splashOpacity=showSplash?flight.drive(CurveTween(curve:StartupMosaicTimeline.fadeCurve))
          .drive(Tween<double>(begin:1,end:0)):null;
      // Keep the same element path through completion, Skip and motion
      // changes. Replacing the stack with page remounts the visible shelf.
      return Stack(fit:StackFit.expand,children:[
        // Home loads underneath, but don't allow taps or screen-reader
        // focus on controls hidden by the opaque startup splash.
        AnimatedBuilder(animation:flight,child:page,builder:(_,child){
          final covered=showSplash&&flight.value*StartupMosaicTimeline.duration.inMilliseconds<=
              StartupMosaicTimeline.fadeStartsAt;
          return ExcludeFocus(excluding:covered,
            child:ExcludeSemantics(excluding:covered,
              child:IgnorePointer(ignoring:covered,child:child)));
        }),
        if(splashOpacity!=null)...[
        Positioned.fill(child:IgnorePointer(child:ExcludeSemantics(
          child:FadeTransition(opacity:splashOpacity,
            child:DecoratedBox(key:const ValueKey('startup-backdrop'),
              decoration:const BoxDecoration(gradient:RadialGradient(
                radius:.72,colors:[Color(0xff202b40),Color(0xff161e2e),Color(0xff0b0b0e)])),
              child:RepaintBoundary(child:CustomPaint(painter:_CrystalFlight(flight)))))))),
        Align(alignment:Alignment.bottomCenter,child:SafeArea(child:Padding(
          padding:const EdgeInsets.only(bottom:12),
          child:AnimatedBuilder(animation:flight,
            child:FadeTransition(opacity:splashOpacity,
              child:TextButton(key:const ValueKey('startup-flight'),onPressed:finishLaunch,
                style:TextButton.styleFrom(foregroundColor:const Color(0xffe9f5ff),
                  backgroundColor:const Color(0xaf202b40)),
                child:Text(tr('Skip')))),
            builder:(_,child){
              // The retiring control belongs to the splash, not to Home.
              // Fade it with the artwork and free its hit/focus area when
              // the underlying page first becomes active.
              final retiring=flight.value*StartupMosaicTimeline.duration.inMilliseconds>
                  StartupMosaicTimeline.fadeStartsAt;
              return ExcludeFocus(excluding:retiring,child:ExcludeSemantics(excluding:retiring,
                child:IgnorePointer(ignoring:retiring,child:child)));
            })))),
        ],
      ]);
    }));
  Widget studioBody(BuildContext context){
    if(startupFailed)return Scaffold(body:Center(child:FilledButton(
      onPressed:(){setState(()=>startupFailed=false);load();},child:Text(tr('Retry')))));
    if(hardware==null)return const Scaffold(body:Center(child:_StudioIcon(Icons.photo_outlined,size:48)));
    if(hardware=='')return _FramePicker(onSaved:load);
    if((!sharedImportChecked||receivingShared)&&values.isEmpty)return Scaffold(
      appBar:AppBar(title:const Text('OpenReflection')),
      body:Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(
        mainAxisSize:MainAxisSize.min,children:[
          if(sharedImportPaused)const _StudioIcon(Icons.photo_outlined,size:42)
          else const CircularProgressIndicator(),
          const SizedBox(height:16),
          Text(tr(openingLaunchDocument??(sharedImportPaused?'Could not open photo':'Opening photos…')),textAlign:TextAlign.center),
        ]))));
    return editorBody(context);
  }
  Future<void> chooseLanguage()async{
    if(changingLanguage||returningHome||picking)return;
    setState(()=>changingLanguage=true);
    try{
      // Keep the active language at the top, even when the installed list
      // grows or accessibility text makes most choices scroll off screen.
      final selected=currentLanguage;
      final choices=[selected,...availableLanguages.where((p)=>p.code!=selected.code)];
      ModalRoute<dynamic>? languageRoute;
      final next=await _adaptiveTool<String>(context:context,
        sheetAnimationStyle:_sheetMotion(context),useSafeArea:true,isScrollControlled:true,
        showDragHandle:true,backgroundColor:surface,builder:(ctx){
          languageRoute=ModalRoute.of(ctx);
          return SafeArea(
          child:ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.78),
          child:ListView(shrinkWrap:true,padding:const EdgeInsets.fromLTRB(_inset,0,_inset,16),children:[
            Text(tr('Choose language'),style:Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height:8),
            for(final language in choices)ListTile(
              selected:language.code==currentLanguage.code,contentPadding:EdgeInsets.zero,
              leading:_StudioIcon(language.code==currentLanguage.code?Icons.radio_button_checked:Icons.radio_button_unchecked),
              title:Text(language.name,textDirection:language.rtl?TextDirection.rtl:TextDirection.ltr),
              subtitle:language.code==currentLanguage.code?Text(tr('Current language')):null,
              onTap:()=>Navigator.pop(ctx,language.code)),
          ])));});
      if(!mounted||next==null||next==currentLanguage.code)return;
      // Keep both the outgoing list and its backdrop in their original
      // language and direction until the picker has fully left the screen.
      await languageRoute?.completed;
      if(!mounted||next==currentLanguage.code)return;
      if(await bridge.invokeMethod<bool>('setLanguage',next)!=true)
        throw StateError('Could not save language');
      if(mounted)setState(()=>selectAppLanguage(next));
    }catch(_){
      if(mounted)notice(context,tr('Could not save language. Try again.'));
    }finally{if(mounted)setState(()=>changingLanguage=false);}
  }

  Widget editorBody(BuildContext context){
    final homeArrival=editing&&homeOpenedProject==project;
    final showHome=(!editing&&values.isEmpty)||(homeArrival&&homeAwaitingProof);
    return desktopCommandScope(showHome,PopScope(
    canPop:!editing&&!openingTransfer&&!returningHome&&!finishingEditor,
    onPopInvokedWithResult:(didPop,_){
      if(didPop||!editing||homeAwaitingProof||openingTransfer||returningHome||finishingEditor)return;
      if(analysing){cancelAuto();}else if(!autoLocked){finishEditing();}
    },
    child:_StudioHomeHandoff(showHome:showHome,homeArrival:homeArrival,
      homeReturning:homeReturnPrepared&&values.isNotEmpty&&homeReturnMotion!=null,
      onReturned:completeHomeReturn,conserveMotion:motionConserve,project:project,
      homeLocked:homeNavigating||returningHome,
      // During a Pro entrance the global editor palette has already
      // changed. Keep the retiring Home on its normal lilac palette.
      home:Theme(data:_proEditorActive.value?studioTheme(Theme.of(context).brightness):Theme.of(context),
        child:Builder(builder:(ctx)=>editorPage(ctx,showHome:true))),
      destination:showHome?const SizedBox.shrink():editorPage(context,showHome:false))));
  }
  Widget editorPage(BuildContext context,{required bool showHome}){
    final editVisible=editing&&!showHome,hasProject=!showHome&&values.isNotEmpty;
    final immersive=_desktop&&desktopFullscreen&&desktopFocusMode&&editVisible;
    final denseHeader=_desktop&&MediaQuery.sizeOf(context).width>=760&&
        MediaQuery.textScalerOf(context).scale(16)<=20.8;
    final single=denseHeader&&editVisible&&!desktopFocusMode&&desktopTabs.length==1;
    final headerCommands=denseHeader&&editVisible&&!immersive?desktopCommands():null;
    final showDestinations=headerCommands!=null&&MediaQuery.sizeOf(context).width>=960;
    Widget editorNavigationButton({required Key key,required String tooltip,
        required IconData icon,required VoidCallback? onPressed,Color? color})=>
      denseHeader?desktopEditorHeaderButton(key:key,tooltip:tooltip,icon:icon,color:color,onPressed:onPressed):
        IconButton(key:key,tooltip:tooltip,icon:_StudioIcon(icon,color:color),onPressed:onPressed);
    final openTools=autoLocked||returningHome||openingTransfer||finishingEditor?null:()=>editorMenu('Tools');
    Widget editorTitle(){
      final content=finishingEditor?Text(tr('Saving…'),maxLines:1,overflow:TextOverflow.ellipsis):
          _desktop?desktopAutoButton(denseHeader):autoButton();
      return headerCommands==null?content:desktopEditorTitle(content,headerCommands);
    }
    // Home has one leading action and two trailing actions. Unlike the
    // editor, its title need not compete with a changing set of commands.
    // Measure the safe title slot and grow the toolbar only when the app
    // name actually wraps. Flutter's AppBar otherwise caps title text at
    // 134%, even when Android accessibility text is set to 200%.
    final flexibleHomeTitle=!_desktop&&showHome;
    final homeTextScaler=MediaQuery.textScalerOf(context);
    final shortEditor=!_desktop&&editVisible&&
        MediaQuery.sizeOf(context).height-MediaQuery.paddingOf(context).vertical<700;
    double? homeToolbarHeight=shortEditor&&homeTextScaler.scale(16)<=18?_target:null;
    if(flexibleHomeTitle){
      final inset=MediaQuery.paddingOf(context);
      final available=math.max(1.0,MediaQuery.sizeOf(context).width-inset.horizontal-56-2*_target);
      final theme=Theme.of(context);
      final style=(theme.appBarTheme.titleTextStyle??theme.textTheme.titleLarge??const TextStyle(fontSize:20))
        .copyWith(fontWeight:FontWeight.w600);
      final title=TextPainter(text:TextSpan(text:'OpenReflection',style:style),
        textDirection:Directionality.of(context),textScaler:homeTextScaler)..layout(maxWidth:available);
      homeToolbarHeight=math.max(kToolbarHeight,title.height.ceilToDouble()+8);
      title.dispose();
    }
    return Scaffold(
      backgroundColor:editVisible&&analysing&&!_light&&!highContrast
          ?const Color(0xff050609):null,
      appBar:immersive?AppBar(toolbarHeight:44,
        leading:IconButton(key:const ValueKey('windows-exit-fullscreen'),
          tooltip:desktopCommandTooltip('Exit full-screen editing','fullscreen'),icon:const _StudioIcon(Icons.fullscreen_exit),
          onPressed:desktopFullscreenChanging?null:desktopToggleFullscreen),
        actions:[IconButton(key:const ValueKey('windows-fullscreen-controls'),
          tooltip:tr('Show editor controls'),icon:const _StudioIcon(Icons.tune),
          onPressed:()=>setState(()=>desktopFocusMode=false))],
      ):AppBar(
        toolbarHeight:denseHeader?_WinSpace.editorButton.height:homeToolbarHeight,
        leadingWidth:editVisible?(denseHeader?2*desktopHeaderButtonWidth:96.0)+
          (showDestinations?desktopNavigationWidth:0.0):null,
        leading:editVisible?Row(children:[
          editorNavigationButton(key:const ValueKey('windows-editor-home'),tooltip:desktopCommandTooltip('Home','home'),icon:Icons.home_outlined,
            onPressed:autoLocked||returningHome||openingTransfer||picking||finishingEditor?null:home),
          if(showDestinations)desktopEditorNavigation(headerCommands!),
          editorNavigationButton(key:const ValueKey('windows-editor-undo'),tooltip:desktopCommandTooltip('Undo','undo'),icon:Icons.undo_outlined,
            onPressed:autoLocked||history.isEmpty||returningHome||openingTransfer||finishingEditor?null:()=>step(false)),
        ]):
          hasProject?IconButton(tooltip:desktopCommandTooltip('Home','home'),icon:const _StudioIcon(Icons.home_outlined),
            onPressed:returningHome||openingTransfer||picking?null:home):
          IconButton(tooltip:desktopCommandTooltip('Settings','settings',
              enabled:!((!homeVisualReady&&(busy||picking))||catalog.isEmpty||(returningHome&&!homeReturnPrepared)||openingSettings)),
            icon:const _StudioIcon(Icons.settings_outlined),onPressed:(!homeVisualReady&&(busy||picking))||catalog.isEmpty||(returningHome&&!homeReturnPrepared)||openingSettings?null:studio),
        titleSpacing:0,
        title:editVisible?editorTitle():hasProject?Text(tr(_desktop?'Review photo':'Send photo')):Semantics(hint:tr('Long press for timing diagnostics'),
          child:GestureDetector(onLongPress:timing,behavior:HitTestBehavior.opaque,
            child:ConstrainedBox(constraints:const BoxConstraints(minHeight:48),
              child:Align(alignment:AlignmentDirectional.centerStart,
                child:Text('OpenReflection',maxLines:flexibleHomeTitle?null:1,
                  softWrap:flexibleHomeTitle,
                  overflow:flexibleHomeTitle?TextOverflow.clip:TextOverflow.ellipsis,
                  textScaler:flexibleHomeTitle?homeTextScaler:null,
                  style:const TextStyle(fontWeight:FontWeight.w600)))))),
        actions:editVisible?[
          if(single)...[
            desktopSingleDocument(context),
            desktopNewTabButton(),
          ],
          if(_desktop&&desktopFullscreen)IconButton(key:const ValueKey('windows-exit-fullscreen'),
            tooltip:desktopCommandTooltip('Exit full-screen editing','fullscreen'),icon:const _StudioIcon(Icons.fullscreen_exit),
            onPressed:desktopFullscreenChanging?null:desktopToggleFullscreen),
          if(!_desktop&&future.isEmpty)const SizedBox(width:48),
          // Keep document controls stationary across Undo and Redo.
          if(denseHeader||future.isNotEmpty)editorNavigationButton(
            key:const ValueKey('windows-editor-redo'),tooltip:desktopCommandTooltip('Redo','redo'),
            icon:Icons.redo_outlined,
            onPressed:future.isEmpty||autoLocked||returningHome||openingTransfer||finishingEditor?null:()=>step(true)),
          if(_desktop)MenuAnchor(key:desktopToolsAnchor,controller:desktopToolsMenu,
            menuChildren:desktopMenuGroups('Tools',headerCommands??desktopCommands(),TextButton.styleFrom(
              minimumSize:const Size(0,32),tapTargetSize:MaterialTapTargetSize.shrinkWrap),
              editor:true,ready:ready),
            builder:(_,controller,__)=>editorNavigationButton(key:const ValueKey('windows-editor-tools'),
              tooltip:desktopCommandTooltip('Tools','tools'),icon:Icons.tune_rounded,
              color:proEdit?_accentInk:null,onPressed:openTools==null?null:
                ()=>controller.isOpen?controller.close():controller.open()))
          else IconButton(tooltip:desktopCommandTooltip('Tools','tools'),onPressed:openTools,
            icon:Semantics(label:tr(proEdit?'Pro Edit':'Quick Edit'),child:ExcludeSemantics(
              child:SizedBox.square(dimension:32,child:FittedBox(child:Text(tr(proEdit?'Pro':'Quick'),
                style:TextStyle(fontWeight:FontWeight.bold,color:_accentInk))))))),
          if(MediaQuery.sizeOf(context).width<370&&MediaQuery.textScalerOf(context).scale(16)>22)
            IconButton(tooltip:desktopCommandTooltip('Done','finish'),icon:const _StudioIcon(Icons.check_rounded),
              onPressed:ready&&!analysing&&!openingTransfer?finishEditing:null)
          else desktopCommandHint('Done','finish',TextButton(style:TextButton.styleFrom(
            padding:_desktop?const EdgeInsets.symmetric(horizontal:14,vertical:2):const EdgeInsets.symmetric(horizontal:4),
            minimumSize:_desktop?const Size(64,28):null,
            visualDensity:_desktop?VisualDensity.standard:null,
            tapTargetSize:_desktop?MaterialTapTargetSize.shrinkWrap:null,
            alignment:Alignment.center,
            backgroundColor:ready&&!analysing&&!openingTransfer?_lilacWash:null,
            foregroundColor:_accentInk,shape:_desktop?null:const StadiumBorder()),
            onPressed:ready&&!analysing&&!openingTransfer?finishEditing:null,child:_desktop?Text(tr('Done'),style:const TextStyle(height:1.15,leadingDistribution:TextLeadingDistribution.even)):ConstrainedBox(
              constraints:BoxConstraints(maxWidth:math.max(48.0,MediaQuery.sizeOf(context).width-300)),
              child:FittedBox(fit:BoxFit.scaleDown,child:Text(tr('Done'))))),
            enabled:ready&&!analysing&&!openingTransfer),
          if(_desktop)const SizedBox(width:8),
        ]:!hasProject?[
          if(_desktop)DesktopExportDragHandle(enabled:desktopCommandsAvailable&&!busy),
          if(!_desktop)IconButton(key:const ValueKey('home-windows-nfc'),
            tooltip:'Windows NFC remote',icon:const _StudioIcon(Icons.nfc),
            onPressed:(!homeVisualReady&&(busy||picking))||(returningHome&&!homeReturnPrepared)||openingTransfer?null:openWindowsRemote),
          IconButton(key:const ValueKey('home-language'),
          tooltip:'${tr("Language")}: ${currentLanguage.name}',
          icon:const _StudioIcon(Icons.language_rounded),
          onPressed:(returningHome&&!homeReturnPrepared)||(!homeVisualReady&&picking)||changingLanguage?null:chooseLanguage)]:[
          if(_desktop)DesktopExportDragHandle(enabled:desktopCommandsAvailable&&!busy),
          _PhotoActionMenu(enabled:ready&&!openingTransfer,conserveMotion:motionConserve,
            items:[('star','Save to Favourites'),('export','Export PNG'),
              if(_desktop)...[('phoneTap','Send to Skipper via phone NFC'),('copy','Copy rendered image'),
                if(WindowsFileActions.lastExportPath!=null)('reveal','Reveal last export')],
              ('batchZip','Batch export')],
            onSelected:(action,exit)async{
              if(_desktop&&const ['phoneTap','copy','reveal'].contains(action)){
                final owner=project;
                await exit;
                if(!mounted||editing||project!=owner||!ready)return;
                desktopExecuteCommand(desktopCommands().firstWhere((item)=>item.id==action));
              }else{await saveReadyPhoto(action,menuExit:exit);}
            }),
        ]),
      // Absorbing touches alone does not stop a focused keyboard control.
      // Match the existing navigation lock for keyboard/switch traversal too.
      body:SafeArea(child:desktopMenuLayer(showHome,!editVisible&&hasProject?ExcludeFocus(excluding:returningHome,
        child:AbsorbPointer(absorbing:returningHome,child:_ReadyControlsArrival(
          key:ValueKey(project),animate:!motionConserve&&!highContrast,
          builder:(reveal)=>readyToSend(context,reveal:reveal)))):
        Padding(padding:shortEditor?const EdgeInsets.fromLTRB(6,2,6,_gap):
          EdgeInsets.fromLTRB(editVisible?6:16,denseHeader&&editVisible?0:6,editVisible?6:16,16),
          child:editVisible?ExcludeFocus(excluding:returningHome||openingTransfer||finishingEditor,
            child:AbsorbPointer(absorbing:returningHome||openingTransfer||finishingEditor,child:adaptiveEditorCanvas())):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Expanded(child:dashboard(context)),
            // Always reserve the progress gutter so tapping a saved project
            // never shifts the Home artwork during source preparation.
            SizedBox(height:3,child:!homeReturnPrepared&&(busy||picking||homeAwaitingProof)&&(ModalRoute.isCurrentOf(context)??true)
              ?const LinearProgressIndicator(minHeight:3):null),
            if(failed&&!editing)TextButton(onPressed:render,child:Text(tr('Retry preview'))),
          ])))));
  }
}




// Wait for a real native batch before showing progress. The two system pickers
// own the screen until then. Close only our route, never a later notification.
Future<int?> androidBatchExport(BuildContext context,Map recipe)async{
  final progress=ValueNotifier<Map>(const {});
  DialogRoute<void>? dialog;
  bool finished=false,reading=false;
  int? requestedRetry;
  Future<void> decide(bool retry,{int? retryId})async{
    if(finished)return;
    if(retry&&retryId!=null){
      if(retryId<=0||retryId!=(progress.value['retryId'] as int?)||requestedRetry==retryId)return;
      requestedRetry=retryId;
      progress.value=Map.of(progress.value);
    }
    try{await bridge.invokeMethod<bool>('batchDecision',retry?(retryId??true):false);}
    on PlatformException catch(e){
      if(!finished&&retryId!=null&&requestedRetry==retryId){
        requestedRetry=null;
        progress.value=Map.of(progress.value);
      }
      if(context.mounted)notice(context,e);
    }
  }
  final timer=Timer.periodic(const Duration(milliseconds:300),(_)async{
    if(finished||reading||!context.mounted)return;
    reading=true;
    try{
      final next=await bridge.invokeMethod<Map>('batchProgress');
      if(next==null||finished||!context.mounted)return;
      progress.value=next;
      if(dialog!=null)return;
      dialog=DialogRoute<void>(context:context,barrierDismissible:false,builder:(ctx)=>
        PopScope(canPop:false,child:ValueListenableBuilder<Map>(valueListenable:progress,
          builder:(_,state,__){
            final total=state['total'] as int,done=state['done'] as int;
            final failed=state['failed']==true,writing=state['writing']==true;
            final retryId=state['retryId'] as int?;
            final current=math.min(total,done+1);
            return AlertDialog(scrollable:true,title:Text(tr('Batch export')),
              content:Column(mainAxisSize:MainAxisSize.min,children:[
                Semantics(liveRegion:true,child:Text(writing?'ZIP · $total / $total':
                  '${failed?tr("Could not open photo"):tr("Photo")} $current / $total')),
                const SizedBox(height:12),
                LinearProgressIndicator(value:writing?null:done/total),
              ]),actions:[
                if(!writing)TextButton(onPressed:()=>decide(false),child:Text(tr('Cancel'))),
                if(failed)FilledButton(onPressed:retryId!=null&&requestedRetry==retryId?null:
                  ()=>decide(true,retryId:retryId),child:Text(tr('Retry'))),
              ]);
          })));
      unawaited(Navigator.of(context,rootNavigator:true).push<void>(dialog!));
    }on PlatformException{/* A transient status failure does not cancel the export. */}
    on MissingPluginException{/* An older host has no progress API. */}
    finally{reading=false;}
  });
  try{return await bridge.invokeMethod<int>('batchZip',recipe);}
  finally{
    finished=true;timer.cancel();
    final route=dialog;
    if(route!=null&&route.isActive)route.navigator?.removeRoute(route);
    if(route!=null)await route.completed;
    progress.dispose();
  }
}
