// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

class _HelpText {
  final String en;
  const _HelpText(this.en);
  String get current=>tr(en);
  Iterable<String> get searchable=>translationsOf(en);
}
class _HelpPanel {
  final _HelpText label;
  final IconData icon;
  final String art;
  const _HelpPanel(this.label,this.icon,this.art);
}
class _HelpStep {
  final _HelpText title,body;
  const _HelpStep(this.title,this.body);
}
// All installed languages remain searchable; normalise each immutable guide once.
final _helpSearchIndex=<String,String>{};
class _HelpGuide {
  final String id;
  final _HelpText title,summary,tip;
  final IconData icon;
  final List<_HelpPanel> panels;
  final List<_HelpStep> steps;
  final bool warning;
  const _HelpGuide(this.id,this.title,this.summary,this.icon,this.panels,this.steps,this.tip,
    {this.warning=false});
  bool matches(String query){
    final text=_helpSearchIndex.putIfAbsent('${_desktop?'windows':'android'}/$id',()=>normalizedLanguageSearch([
      ...title.searchable,...summary.searchable,...tip.searchable,
      for(final step in steps)...[...step.title.searchable,...step.body.searchable],
      for(final panel in panels)...panel.label.searchable,
    ].join(' ')));
    return normalizedLanguageSearch(query).split(RegExp(r'\s+')).every(text.contains);
  }
}
class _HelpGroup {
  final _HelpText title;
  final List<_HelpGuide> guides;
  const _HelpGroup(this.title,this.guides);
}

// Windows exports are recorded as files, not physical frame deliveries.
// Keep every shared Auto tool and teach its real local refresh action
// instead of a physical-frame rating that the desktop edition cannot offer.
_HelpGuide _windowsGuide(_HelpGuide guide){
  // The shared guides describe Android's separate modes. Keep desktop
  // instructions and search results aligned with the single inspector.
  const desktopSteps={
    'Choose a profile':'Choose a profile in the Editor. Enable Legacy profiles to include older choices.',
    'Ideal softening':'With Skipper Quality and Hybrid Diffusion, turn off PC-98 and try 20% Ideal softening in the dithering options. Set it to 0% to compare.',
    'Strength and pattern scale':'Strength controls dot mixing. Pattern size changes the spacing for compatible methods.',
    'Find the extra tools':'Open the colour controls for Mixer or the adjustments for Selective.',
    'Compare four options':'Open Lab and select a panel from A to D. Change its profile, colour table or dithering to compare the results.',
    'Use reports as clues':'Enable advanced adjustments and open the report in Tools. Colour accuracy estimates differences from the edited source, not the physical frame.',
    'Colour accuracy':'Green indicates a close match, yellow a moderate difference, orange a large difference and red a very large difference.',
    'Keep the controls simple':'Start with a profile, then adjust brightness and contrast. Expand a section to see more controls.',
  };
  if(const {'profiles','dither','patterns','local','lab','settings'}.contains(guide.id)){
    guide=_HelpGuide(guide.id,guide.title,guide.id=='local'?const _HelpText('Open the colour controls for Mixer or the adjustments for Selective.'):guide.summary,
      guide.icon,guide.panels,[
        for(final step in guide.steps)
          if(desktopSteps.containsKey(step.title.en))_HelpStep(step.title,_HelpText(desktopSteps[step.title.en]!))
          else step,
      ],guide.tip,warning:guide.warning);
  }
  if(guide.id=='home'){
    return _HelpGuide(guide.id,guide.title,guide.summary,guide.icon,[
      ...guide.panels.take(2),
      const _HelpPanel(_HelpText('Favourites and exported photos'),Icons.favorite_border,'gallery'),
    ],[
      ...guide.steps.take(2),
      const _HelpStep(_HelpText('Switch library tabs'),_HelpText('Favourites shows saved photos; Exported shows completed file saves if local copies are enabled. View all opens the full collection. Use the arrows to browse more photos.')),
      guide.steps[3],
    ],guide.tip,warning:guide.warning);
  }
  if(guide.id=='projects'){
    return _HelpGuide(guide.id,guide.title,guide.summary,guide.icon,guide.panels,[
      ...guide.steps.take(2),
      const _HelpStep(_HelpText('Browse large libraries'),_HelpText('In Manage, search with words from the title and album in any order. Common Latin accents are optional (cafe matches Café). Hold a shortened album name to see the full name. In Manage or View all for Favourites or Exported, scroll down to reveal Back to top in the toolbar.')),
      guide.steps[3],guide.steps[4],
      const _HelpStep(_HelpText('Library'),_HelpText('Tap the Library heading on Home to open the combined Recent, Favourites and Exported library. Use Sort and filter or search by photo or album. Manage and View all open the same Library, with All projects showing every working copy.')),
      guide.steps[6],
    ],const _HelpText('Deleting a project removes its saved edits and working copy, not your original photo or exported PNG. Uninstalling or clearing app storage can erase local projects.'),warning:guide.warning);
  }
  if(guide.id=='saved'){
    // The desktop edition has the same Favourites and gallery browser.
    // Export history contains local file saves, not physical transfers.
    return _HelpGuide(guide.id,const _HelpText('Favourites and exported photos'),
      const _HelpText('Keep a local copy of saved images.'),guide.icon,[
        const _HelpPanel(_HelpText('Favourites'),Icons.favorite_border,'art'),
        guide.panels[1],
        const _HelpPanel(_HelpText('Exported photos'),Icons.history_outlined,'exported-library'),
        ...guide.panels.skip(3),
      ],[
        guide.steps[0],
        const _HelpStep(_HelpText('Exported photos'),_HelpText('Settings › Photo library › Keep exported photos keeps local copies of successful saves. Find them in Library › Exported. Export history limit defaults to 24.')),
        guide.steps[2],
        const _HelpStep(_HelpText('Save to file'),_HelpText('Tap a saved photo for Preview or Save to file. The paper-colour preview does not change the stored PNG.')),
        const _HelpStep(_HelpText('Export if needed'),_HelpText('Export PNG saves the prepared image to a folder on your computer. To reuse editable settings, save a look instead.')),
        const _HelpStep(_HelpText('Export several photos'),_HelpText('Tap Done or the checkmark, then open the three-dot menu on Save photo. Choose Batch export, select up to 12 photos and save the ZIP of PNGs. Fit or Fill is applied separately to each photo; manual zoom, pan, rotation, flip and local masks are not copied.')),
        ...guide.steps.skip(7),
      ],guide.tip,warning:guide.warning);
  }
  if(guide.id=='lab'){
    return _HelpGuide(guide.id,guide.title,
      const _HelpText('Compare render settings and save a test sheet.'),guide.icon,guide.panels,[
        guide.steps[0],
        const _HelpStep(_HelpText('Save a comparison'),_HelpText('Lab › Test sheet prepares a four-way comparison. Select Save to file and choose a folder for the PNG. Settings › Editor & rendering › Six-way test sheet is another comparison for an open photo.')),
        ...guide.steps.skip(2),
      ],const _HelpText('Test sheets intentionally show comparisons side by side. Open the saved PNG to inspect differences.'),warning:guide.warning);
  }
  if(guide.id=='pro'){
    return _HelpGuide(guide.id,const _HelpText('Editor'),
      const _HelpText('Start with a profile, then adjust brightness and contrast. Expand a section to see more controls.'),guide.icon,[
      const _HelpPanel(_HelpText('Profile'),Icons.tune,'icon'),
      const _HelpPanel(_HelpText('Advanced adjustments'),Icons.settings_suggest_outlined,'icon'),
      guide.panels[2],
    ],[
      const _HelpStep(_HelpText('Choose a profile'),_HelpText('Choose a profile in the Editor. Enable Legacy profiles to include older choices.')),
      ...guide.steps.skip(1).take(2),
      const _HelpStep(_HelpText('Use specialist tools when needed'),_HelpText('Settings › Editor & rendering › Advanced adjustments makes legacy tools and some diagnostics available. Six-way test sheet compares settings in an exportable PNG. Shadow inspection appears for eligible Regional Diffusion settings; its overlays explain the method, not changes to the picture.')),
    ],guide.tip,warning:guide.warning);
  }
  if(guide.id=='collage'){
    return _HelpGuide(guide.id,guide.title,guide.summary,guide.icon,[
      ...guide.panels,
      const _HelpPanel(_HelpText('Save to file'),Icons.save_alt_rounded,'collage-save'),
    ],[
      const _HelpStep(_HelpText('Choose several pictures'),_HelpText('Select Create collage on Home, then Choose 2–12 photos. Choose images from your computer. Use the collage menu to Add photos or Replace all photos, staying within the limit.')),
      const _HelpStep(_HelpText('Choose a layout and style'),_HelpText('Use Layout to choose a template. In Photo, select a picture on the preview, drag to reposition it and use the zoom slider. Spacing controls margins, gaps and corners; Paper changes the background. Scroll sideways through the controls if they do not all fit.')),
      guide.steps[2],
      const _HelpStep(_HelpText('Review and save'),_HelpText('Select Done and Save to file, review the combined image, then select Save to file again and choose a folder for the PNG. The combined working copy appears in Recent. Your original files remain unchanged.')),
      guide.steps[4],
    ],guide.tip,warning:guide.warning);
  }
  if(guide.id=='settings'){
    return _HelpGuide(guide.id,guide.title,
      const _HelpText('Make the app comfortable to use on your computer.'),guide.icon,[
        const _HelpPanel(_HelpText("Light / Dark / OLED"),Icons.palette_outlined,"icon"),
        const _HelpPanel(_HelpText("High contrast"),Icons.contrast,"icon"),
        ...guide.panels.skip(2).take(2),
        const _HelpPanel(_HelpText('Desktop CPU utilisation'),Icons.memory,'windows-cpu-budget'),
        const _HelpPanel(_HelpText('Image cache budget'),Icons.image_outlined,'windows-cache-budget'),
      ],[
        const _HelpStep(_HelpText('Appearance'),_HelpText('Open Tools › Settings (Ctrl+Comma). Appearance › Theme offers Light, Dark and OLED. Windows appearance controls window style and density; High contrast increases text and control separation.')),
        ...guide.steps.skip(1).take(2),
        const _HelpStep(_HelpText('Device conditions'),_HelpText('A smaller interactive preview does not reduce the final image resolution. Windows system motion settings still apply.')),
        const _HelpStep(_HelpText('Desktop CPU utilisation'),_HelpText('Limits parallel render work, including the caller. Power saving may use fewer threads. Serial dithering and other app tasks are unchanged.')),
        const _HelpStep(_HelpText('Image cache budget'),_HelpText('Limit cached decoded images; visible previews and rendering quality are unchanged.')),
        guide.steps[4], // Startup animation applies equally on both platforms.
      ],guide.tip,warning:guide.warning);
  }
  if(guide.id!='auto')return guide;
  return _HelpGuide(guide.id,guide.title,guide.summary,guide.icon,[
    for(final panel in guide.panels)
      if(panel.art=='auto-feedback')
        const _HelpPanel(_HelpText('Refresh scores'),Icons.refresh_rounded,'auto-refresh')
      else panel,
    const _HelpPanel(_HelpText('Run Auto from the options panel'),Icons.auto_awesome_outlined,'windows-auto-entry'),
  ],[
    // Removing the physical step leaves the existing Refresh scores step
    // at index 8, so its illustration retains its caption mapping.
    for(final step in guide.steps)
      if(step.title.en=='Compare alternatives')
        const _HelpStep(_HelpText('Compare alternatives'),_HelpText('Auto suggestions recommends a result or the current edit. In a wide window, sort the grid by Quality, Saturation, Detail or Smoothness. Pin candidate keeps a suggestion at the top; Inspect scores shows its scores and changed settings. Select Apply to use a result or Compare any two. Scores are estimates. Use Previous and Next or the arrow keys to browse.'))
      else if(step.title.en=='Inspect changes')
        const _HelpStep(_HelpText('Inspect changes'),_HelpText('Select Compare on a candidate or Compare any two to see the proofs side by side. Choose Use A or Use B to apply that result. In the main preview, use Hold to compare, Inspect changes and Reset zoom to examine detail. Use Swap to reverse the pair, and choose E Ink preview or Ink pixels.'))
      else if(step.title.en=='Refine')
        const _HelpStep(_HelpText('Refine'),_HelpText('Use Generate variations and choose Refine to explore a goal. Open More options for Combine or Save as Profile. Auto respects locks. Select Apply to use a result or Previous suggestions to revisit an earlier set.'))
      else if(step.title.en!='Rate frame result')step,
    const _HelpStep(_HelpText('Run Auto from the options panel'),_HelpText('Choose Auto at the top of the right options panel; the nearby gear opens Auto preferences. If the panel is hidden, use Auto in the header. Apply, Use A or Use B returns to the editor after the result is applied. Back from Compare returns to the suggestions.')),
  ],guide.tip,warning:guide.warning);
}

// The phone handoff is available on both devices, but the Windows
// first-save guide remains the ordinary, local export workflow.
const _phoneTapHelp=_HelpGuide('phone-tap',_HelpText('Send from Windows with a phone tap'),
  _HelpText('Use Android for NFC; choose Windows or phone Bluetooth to send the photo to Skipper.'),
  Icons.nfc_outlined,[
    _HelpPanel(_HelpText('Pair Windows'),Icons.computer,'phone-pc-pair'),
    _HelpPanel(_HelpText('Pair and tap with Android'),Icons.nfc_outlined,'phone-android-tap'),
    _HelpPanel(_HelpText('Follow Windows transfer progress'),Icons.bluetooth,'phone-pc-transfer'),
    _HelpPanel(_HelpText('Check Windows and the frame'),Icons.check_circle_outline,'phone-pc-accepted'),
    _HelpPanel(_HelpText('Receive paired requests'),Icons.notifications_active_outlined,'phone-locked-request'),
    _HelpPanel(_HelpText('Use phone Bluetooth'),Icons.phone_android,'phone-bluetooth-relay'),
  ],[
    _HelpStep(_HelpText('Pair Windows'),_HelpText('Use matching builds, trusted private Wi-Fi, phone NFC and Bluetooth on the sending device. Finish editing in Windows, then choose File › Send to Skipper via phone NFC › Pair and wait for tap.')),
    _HelpStep(_HelpText('Pair and tap with Android'),_HelpText('On Android Home, tap the NFC icon (Windows NFC remote), then Scan QR code. Allow camera access, check the PC address, choose Start NFC and tap the NFC corner of Skipper. For manual pairing choose Enter manually.')),
    _HelpStep(_HelpText('Follow Windows transfer progress'),_HelpText('If enabled, vibration confirms the NFC tap, not delivery. With Windows Bluetooth, you can close the phone remote after the tap and follow Sending photo on Windows. Keep the Android remote open if using phone Bluetooth. Speed and written bytes show transfer activity, not panel refresh. If PC sending stalls, switch off Fast Bluetooth transfer and choose Try again.')),
    _HelpStep(_HelpText('Check Windows and the frame'),_HelpText('Wait for Photo accepted, then check the physical panel. Choose Done or Send again with a new tap. Windows saves accepted photos in Exported when Keep exported photos is enabled. Library sync handles copies between devices.')),
    _HelpStep(_HelpText('Receive paired requests'),_HelpText('For later sends, Wait for tap opens the paired remote when Android is active. For screen-off alerts, enable Listen while locked and allow notifications. Tap the alert, unlock and tap Skipper. Deep sleep may delay alerts; open the app and retry on Windows. Stop the listener from its ongoing notification.')),
    _HelpStep(_HelpText('Use phone Bluetooth'),_HelpText('Before Wait for tap, open Transfer options and turn on Use phone Bluetooth. Keep the Android remote open near Skipper and both devices connected to Wi-Fi until Photo accepted. Android uses its own Bluetooth settings; allow Nearby devices if asked. The phone keeps no extra Library copy. Windows Bluetooth remains the default.')),
  ],_HelpText('Keep the QR code and pairing key private; use Forget pairing on both devices if exposed. Physical hardware testing is still needed.'),warning:true);

// Sync uses the existing pairing, but neither a frame tap nor Bluetooth.
const _librarySyncHelp=_HelpGuide('library-sync',_HelpText('Library sync'),
  _HelpText('Keep projects and saved photos in sync.'),Icons.sync,[
    _HelpPanel(_HelpText('Sync now'),Icons.sync,'sync-manual'),
    _HelpPanel(_HelpText('Automatic Library sync'),Icons.refresh,'sync-automatic'),
    _HelpPanel(_HelpText('Review copy'),Icons.compare_outlined,'sync-conflict'),
    _HelpPanel(_HelpText('Allow reimport'),Icons.restore,'sync-reimport'),
  ],[
    _HelpStep(_HelpText('Sync now'),_HelpText('Pair with the Windows NFC remote first. On each device open Library › Project options › Library sync. Choose the PC address for your private Wi-Fi, select Sync now on Windows, then Sync now on Android within 90 seconds. The frame is not involved.')),
    _HelpStep(_HelpText('Automatic Library sync'),_HelpText('In Settings › Photo library, turn on Automatic Library sync on both devices (off by default). Keep Windows running, even minimised. Android may defer sync to save battery. Reopen Library to refresh the list.')),
    _HelpStep(_HelpText('Review copy'),_HelpText('Sync complete shows imported, sent, skipped and conflict counts. A Conflict copy keeps both edited versions; choose Review copy in History to inspect it. Projects, Favourites and saved outputs (Sent on Android, Exported on Windows) are shared; settings and calibrations are not.')),
    _HelpStep(_HelpText('Allow reimport'),_HelpText('Deletion stays local. Kept deleted locally in History means sync will not bring the record back. Allow reimport permits the next sync to restore it; it does not start sync. You can also Restore from Recently deleted.')),
  ],_HelpText('Sync is not a backup or a frame delivery confirmation. Keep originals and review conflicts.'),warning:true);

// Windows workspace changes are optional and take effect only on restart.
const _windowsStorageHelp=_HelpGuide('windows-storage',_HelpText('Desktop storage locations'),
  _HelpText('Move or protect your local projects on Windows.'),Icons.storage_outlined,[
    _HelpPanel(_HelpText('Workspace location'),Icons.folder_outlined,'windows-storage-settings'),
    _HelpPanel(_HelpText('Copy workspace to another folder'),Icons.folder_copy_outlined,'windows-storage-move'),
    _HelpPanel(_HelpText('Pending restart'),Icons.restart_alt,'windows-storage-pending'),
  ],[
    _HelpStep(_HelpText('Workspace location'),_HelpText('Open Tools › Settings › Photo library › Desktop storage locations. Back up workspace creates a separate ZIP before moving projects.')),
    _HelpStep(_HelpText('Copy workspace to another folder'),_HelpText('Choose a new destination and Apply on restart. The previous workspace stays intact. Choose cache folder changes only the cache. Enable portable mode copies the workspace beside the app and requires a writable application folder. Downloading the portable ZIP alone does not enable this mode.')),
    _HelpStep(_HelpText('Pending restart'),_HelpText('Cancel pending change if the destination is wrong. If interrupted writes need review, storage changes pause; existing files and recovery data are retained.')),
  ],_HelpText('Keep your previous workspace until the new one opens with the projects you expect.'),warning:true);

// Backups are archives, distinct from the active workspace location.
const _windowsBackupHelp=_HelpGuide('windows-backup',_HelpText('Back up and restore workspace'),
  _HelpText('Keep a separate copy of your projects and preferences.'),Icons.archive_outlined,[
    _HelpPanel(_HelpText('Back up workspace'),Icons.archive_outlined,'windows-backup-create'),
    _HelpPanel(_HelpText('Restore workspace'),Icons.restore,'windows-backup-restore'),
  ],[
    _HelpStep(_HelpText('Back up workspace'),_HelpText('Open Tools › Settings › Photo library › Back up workspace. Select the groups to include, including Saved collages for editable boards. Continue and save the ZIP in a safe location. The archive is not encrypted.')),
    _HelpStep(_HelpText('Restore workspace'),_HelpText('Choose Restore workspace and select the groups you need. For media only, leave LUT and Settings unchecked. Continue and select your own backup ZIP. Existing files or conflicting settings stop the restore. Restart after a successful restore.')),
  ],_HelpText('A backup cannot recover edits made after it was saved. Keep your original files.'),warning:true);

// The Windows installer can update itself on normal exit; portable ZIP
// copies have a manual workflow. The Android APK guide stays separate.
const _windowsUpdatesHelp=_HelpGuide('windows-updates',_HelpText('Software updates on Windows'),
  _HelpText('Keep the installed or portable edition up to date.'),Icons.system_update_outlined,[
    _HelpPanel(_HelpText('Automatic updates'),Icons.system_update_outlined,'windows-updates-auto'),
    _HelpPanel(_HelpText('Ready to install on exit'),Icons.restart_alt,'windows-updates-ready'),
    _HelpPanel(_HelpText('Open official stable release'),Icons.open_in_new,'windows-updates-manual'),
    _HelpPanel(_HelpText('Portable mode active'),Icons.folder_outlined,'windows-updates-portable'),
    _HelpPanel(_HelpText('Read-only GitHub access'),Icons.lock_outline,'windows-updates-access'),
  ],[
    _HelpStep(_HelpText('Automatic updates'),_HelpText('Open Tools › Settings › Software updates. Installer copies with automatic updates enabled check for stable releases on startup and daily. Check for updates also starts a manual check.')),
    _HelpStep(_HelpText('Ready to install on exit'),_HelpText('When Ready to install on exit appears, finish your edits and close all OpenReflection windows. Wait for Setup to finish before reopening. Turn off Automatic updates to cancel the pending installation.')),
    _HelpStep(_HelpText('Open official stable release'),_HelpText('Portable ZIP copies update manually. Open the official stable release, verify SHA256SUMS, close OpenReflection and extract the entire ZIP to a new folder. For an installed copy, use the Windows x64 installer.')),
    _HelpStep(_HelpText('Portable mode active'),_HelpText('ZIP copies normally share a workspace. Check Settings › Photo library › Desktop storage locations. If Portable mode active is shown, keep the old app folder until the new copy shows your projects and Favourites.')),
    _HelpStep(_HelpText('Read-only GitHub access'),_HelpText('For private releases, sign in to GitHub in your browser. If an older installed copy cannot update, install the official Setup once. For in-app checks, use Set up private release access with a fine-grained token for this repository and read-only Contents permission. Windows Credential Manager stores it. Removing access affects all copies under this Windows account.')),
  ],_HelpText('If the update fails, reopen the app and check Software updates again.'),warning:true);

// Exclude Android-only instructions from the Windows help catalogue.
List<_HelpGroup> get _platformHelpGroups {
  // Keep the optional Windows handoff separate from the existing guided
  // first-photo walkthrough, including its final Contents action.
  const phoneGroup=_HelpGroup(_HelpText('Windows'),[_phoneTapHelp,_librarySyncHelp]);
  if(!_desktop)return [_helpGroups.first,phoneGroup,..._helpGroups.skip(1)];
  const excluded={'first','transfer','reading','calibration','wizard','lut','frameprefs','updates','troubleshoot'};
  return [
    const _HelpGroup(_HelpText('Getting started'),[
      _HelpGuide('windows-save',_HelpText('Save your first photo'),
        _HelpText('Edit and export a full-resolution PNG without a frame.'),
        Icons.save_alt_rounded,[
          _HelpPanel(_HelpText('Choose photo'),Icons.add_photo_alternate_outlined,'windows-choose'),
          _HelpPanel(_HelpText('Edit'),Icons.tune_outlined,'windows-edit'),
          _HelpPanel(_HelpText('Final frame preview'),Icons.visibility_outlined,'windows-ready'),
          _HelpPanel(_HelpText('Save to file'),Icons.save_alt_rounded,'windows-export'),
        ],[
          _HelpStep(_HelpText('Choose photo'),_HelpText('Open an image on your computer.')),
          _HelpStep(_HelpText('Edit'),_HelpText('Choose a profile, adjust the crop and tap Done.')),
          _HelpStep(_HelpText('Final frame preview'),_HelpText('Check the final preview, then select Save to file.')),
          _HelpStep(_HelpText('Save to file'),_HelpText('Select Save to file again and choose a folder for the PNG.')),
        ],_HelpText('The original photo stays unchanged.')),
    ]),
    phoneGroup,
    const _HelpGroup(_HelpText('Storage'),[_windowsStorageHelp,_windowsBackupHelp]),
    const _HelpGroup(_HelpText('Updates'),[_windowsUpdatesHelp]),
    for(final group in _helpGroups)
      if(group.guides.any((g)=>!excluded.contains(g.id)))
        _HelpGroup(group.title,group.guides.where((g)=>!excluded.contains(g.id)).map(_windowsGuide).toList()),
  ];
}

/// A short, offline slide tour, with the complete article available on demand.
class _HelpDocumentPage extends StatefulWidget {
  final _HelpGroup group;
  final int initial;
  const _HelpDocumentPage(this.group,this.initial);
  @override State<_HelpDocumentPage> createState()=>_HelpDocumentPageState();
}
class _HelpDocumentPageState extends State<_HelpDocumentPage> {
  late int position=widget.initial;
  int direction=0;

  void go(int index){
    if(index<0||index>=widget.group.guides.length||index==position)return;
    setState((){direction=index>position?1:-1;position=index;});
  }

  @override Widget build(BuildContext context){
    final guide=widget.group.guides[position];
    final hasNext=position+1<widget.group.guides.length;
    return _toolKeys(Scaffold(
      appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr('Help'),maxLines:1,overflow:TextOverflow.ellipsis)),
      body:SafeArea(child:_HelpVisual(
        key:ValueKey(guide.id),guide:guide,chapterDirection:direction,
        hasNextGuide:hasNext,
        previousGuide:position>0?()=>go(position-1):null,
        finish:hasNext?()=>go(position+1):()=>Navigator.pop(context),
        read:()=>openPage<void>(context,_HelpDetailsPage(guide)),
      )),
    ),{
      const SingleActivator(LogicalKeyboardKey.pageUp):()=>go(position-1),
      const SingleActivator(LogicalKeyboardKey.pageDown):()=>go(position+1),
    });
  }
}

/// Keep the complete searchable guide and warnings, but never repeat them
/// beneath the introductory slides. Opening Help itself stays read-only.
class _HelpDetailsPage extends StatelessWidget {
  final _HelpGuide guide;
  const _HelpDetailsPage(this.guide);
  @override Widget build(BuildContext context){
    final theme=Theme.of(context),text=theme.textTheme;
    return Scaffold(
      appBar:AppBar(toolbarHeight:_desktop?_WinSpace.toolbarHeight(context):null,title:Text(tr('Step by step'))),
      body:SafeArea(child:LayoutBuilder(builder:(ctx,box){
        // Keep a comfortable reading measure, with more room for enlarged
        // desktop text instead of creating a narrow column on a wide monitor.
        final scale=MediaQuery.textScalerOf(ctx).scale(16)/16;
        final measure=_desktop?(700.0*scale).clamp(700.0,900.0).toDouble():700.0;
        final maxWidth=math.min(measure,box.maxWidth);
        final inset=math.max(16.0,(box.maxWidth-maxWidth)/2+16);
        double? badgeSize;
        if(_desktop){
          final digits=TextPainter(text:TextSpan(text:'${guide.steps.length}',style:text.labelMedium),
            textDirection:TextDirection.ltr,textScaler:MediaQuery.textScalerOf(ctx))..layout();
          badgeSize=math.max(28.0,math.max(digits.width,digits.height)+2*_WinSpace.micro);
          digits.dispose();
        }
        return SingleChildScrollView(
          key:const ValueKey('help-document-scroll'),
          padding:EdgeInsets.fromLTRB(inset,12,inset,24),
          child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Semantics(header:true,child:Text(guide.title.current,style:text.headlineSmall)),
            SizedBox(height:_desktop?_WinSpace.group:20),
            for(int i=0;i<guide.steps.length;i++)...[
              _HelpStepRow(index:i+1,step:guide.steps[i],desktopBadgeSize:badgeSize),
              if(i!=guide.steps.length-1)SizedBox(height:_desktop?_WinSpace.group:18),
            ],
            SizedBox(height:_desktop?_WinSpace.section:24),
            _HelpNote(guide),
          ]),
        );
      })),
    );
  }
}
class _HelpNote extends StatelessWidget {
  final _HelpGuide guide;
  const _HelpNote(this.guide);
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    return Container(padding:_desktop?_WinSpace.panelInsets:const EdgeInsets.all(12),
      decoration:BoxDecoration(color:surface,borderRadius:_desktop?_panelRadius:_cardRadius,
        border:Border.all(color:guide.warning?theme.colorScheme.error:_hairline)),
      child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        _StudioIcon(guide.warning?Icons.info_outline:Icons.lightbulb_outline,
          color:guide.warning?theme.colorScheme.error:theme.colorScheme.primary,size:_desktop?_WinSpace.icon:24),
        SizedBox(width:_desktop?_WinSpace.related:_gap),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Semantics(header:true,child:Text(tr(guide.warning?'Important':'Good to know'),style:theme.textTheme.titleSmall)),
          SizedBox(height:_desktop?_WinSpace.micro:_gap),
          Text(guide.tip.current,style:theme.textTheme.bodyMedium),
        ])),
      ]),
    );
  }
}

class _HelpStepRow extends StatelessWidget{
  final int index;
  final _HelpStep step;
  final double? desktopBadgeSize;
  const _HelpStepRow({required this.index,required this.step,this.desktopBadgeSize});
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    return Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      ExcludeSemantics(child:Container(key:ValueKey('help-step-badge-$index'),
        width:desktopBadgeSize??30,height:desktopBadgeSize??30,alignment:Alignment.center,
        decoration:BoxDecoration(color:_lilacWash,
          borderRadius:_desktop?_desktopControlRadius:BorderRadius.circular(16),
          border:Border.all(color:_hairline)),
        child:Text('$index',textScaler:_desktop?null:TextScaler.noScaling,
          textDirection:_desktop?TextDirection.ltr:null,
          style:(_desktop?theme.textTheme.labelMedium:theme.textTheme.titleSmall)?.copyWith(color:_accentInk)))),
      SizedBox(width:_desktop?_WinSpace.related:12),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Semantics(header:true,label:'$index. ${step.title.current}',excludeSemantics:true,
          child:Text(step.title.current,key:ValueKey('help-step-title-$index'),style:theme.textTheme.titleMedium)),
        SizedBox(height:_desktop?_WinSpace.micro:5),
        Text(step.body.current,style:theme.textTheme.bodyMedium?.copyWith(height:1.5)),
      ])),
    ]);
  }
}

// Zero-based article steps associated with each illustrated example.
const _exampleSteps = <String,List<int>>{
  'windows-save':[0,1,2,3], 'windows-storage':[0,1,2], 'windows-backup':[0,1], 'windows-updates':[0,1,2,3,4], 'phone-tap':[0,1,2,3,4,5], 'library-sync':[0,1,2,3], 'first':[2,3,2,4], 'home':[0,1,2], 'frame':[0,1,2], 'transfer':[1,2,3,4,5],
  'auto':[0,1,4,5,6,8,7,9], 'profiles':[0,1,2,4], 'colours':[0,1], 'dither':[0,1,2,4],
  'adjust':[0,1,2,3], 'compare':[0,3,4,1,6], 'pro':[0,1,3], 'patterns':[0,1,3,4],
  'local':[1,2], 'lab':[0,1,2,4], 'projects':[0,1,3,5,6,6,4], 'saved':[0,0,1,5,6,7,8],
  'library-groups':[0,1,2], 'looks':[0,0,1,2], 'collage':[0,1,2,4,3], 'collage-boards':[0,1,2], 'reading':[0,1,2], 'table_styles':[0,1,2,4],
  'calibration':[0,1], 'wizard':[0,1,2], 'lut':[0,1,2], 'settings':[0,0,1,1,4,5],
  'frameprefs':[0,1,2,3], 'updates':[0,3,4,2], 'troubleshoot':[1,2,3],
};

// Reuse localized sentences: do not truncate a word, invent translations
// or duplicate the full article in the slide. Include CJK, Arabic and Hindi
// sentence terminators alongside Latin punctuation.
// These two illustrated actions occur later in their full articles.
// Show the relevant existing translation, not the introductory sentence.
int _captionSentence(String art)=>switch(art){
  'auto-feedback'=>1,
  'settings-animation'=>2,
  'library-recovery'=>2,
  'library-compare'=>2,
  'nfc-vibration'=>1,
  _=>0,
};
String _helpCaption(String body,{int sentence=0}){
  final boundaries=RegExp(r'[.!?](?=\s|$)|[。！？؟।]').allMatches(body).toList();
  if(boundaries.isEmpty)return body;
  final i=sentence<boundaries.length?sentence:0;
  return body.substring(i==0?0:boundaries[i-1].end,boundaries[i].end).trim();
}

/// The original Getting Started layout: centered framed art, one heading,
/// one caption, progress dots and a primary Next button.
class _HelpVisual extends StatefulWidget {
  final _HelpGuide guide;
  final VoidCallback read,finish;
  final VoidCallback? previousGuide;
  final bool hasNextGuide;
  final int chapterDirection;
  const _HelpVisual({super.key,required this.guide,required this.read,required this.finish,
    required this.hasNextGuide,required this.chapterDirection,this.previousGuide});
  @override State<_HelpVisual> createState()=>_HelpVisualState();
}
class _HelpVisualState extends State<_HelpVisual> with SingleTickerProviderStateMixin{
  final pages=PageController(keepPage:false);
  late final arrival=AnimationController(vsync:this,value:widget.chapterDirection==0?1:0,
    duration:const Duration(milliseconds:_Motion.normal));
  bool arrivalStarted=false;
  int page=0;
  // Guide changes replace the old chapter outright. Only the new artwork
  // and caption arrive; the toolbar, dots and navigation remain stationary.
  void settleArrival(){
    if(arrival.value!=1){arrival.stop();arrival.value=1;}
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    final animate=_decorativeMotionEnabled(context);
    if(!arrivalStarted){
      arrivalStarted=true;
      if(animate&&widget.chapterDirection!=0)arrival.forward();
      else settleArrival();
    }else if(!animate)settleArrival();
  }
  @override void dispose(){arrival.dispose();pages.dispose();super.dispose();}

  void move(int target){
    settleArrival();
    if(!pages.hasClients)return;
    if(!_decorativeMotionEnabled(context)){
      pages.jumpToPage(target);
    }else{
      pages.animateToPage(target,duration:_motion(context,_Motion.emphasis),curve:_Motion.settle);
    }
  }

  @override Widget build(BuildContext context){
    final guide=widget.guide;
    final count=guide.panels.length+1;
    final last=page==count-1;
    final sign=widget.chapterDirection*(Directionality.of(context)==TextDirection.rtl?-1:1);
    return Column(key:const ValueKey('help-visual'),children:[
      Expanded(child:ClipRect(child:Listener(
        onPointerDown:(_)=>settleArrival(),onPointerSignal:(_)=>settleArrival(),
        child:AnimatedBuilder(animation:arrival,child:PageView.builder(
        key:ValueKey('help-scenes-${guide.id}'),
        controller:pages,itemCount:count,
        onPageChanged:(i)=>setState(()=>page=i),
        itemBuilder:(context,i){
          final panel=i==0?null:guide.panels[i-1];
          final stepIndices=guide.id=='settings'&&!_desktop?const [0,5,1,1,6]:
            guide.id=='saved'&&!_desktop?const [0,0,1,5,7,8,9]:_exampleSteps[guide.id]!;
          final detail=i==0?null:guide.steps[stepIndices[i-1]];
          final uiExample=panel!=null&&_HelpUiExample.supports(guide.id,i-1);
          return Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:620),
            child:SingleChildScrollView(
              key:PageStorageKey('help-slide-scroll-${guide.id}-$i'),
              padding:uiExample?const EdgeInsets.symmetric(horizontal:16,vertical:20):const EdgeInsets.all(28),
              child:Column(children:[
                if(uiExample)_HelpUiExample(guide.id,i-1,panel!)
                else ExcludeSemantics(child:Container(
                  width:156,height:190,padding:const EdgeInsets.all(8),
                  decoration:BoxDecoration(color:surface,borderRadius:BorderRadius.circular(20),
                    border:Border.all(color:_accentInk,width:4)),
                  child:panel==null?_GuideScene(guide.id):
                    panel.art=='icon'?_StudioIcon(panel.icon,size:80,color:_accentInk):
                    CustomPaint(key:ValueKey('help-art-${panel.art}'),
                      painter:_HelpArt(panel.art,Theme.of(context).colorScheme)),
                )),
                SizedBox(height:uiExample?22:32),
                Semantics(header:true,child:Text(
                  panel==null?guide.title.current:panel.label.current,
                  key:i==0?ValueKey('help-title-${guide.id}'):null,
                  textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall)),
                const SizedBox(height:14),
                Text(detail==null?guide.summary.current:_helpCaption(detail.body.current,sentence:_captionSentence(panel!.art)),
                  textAlign:TextAlign.center,style:const TextStyle(fontSize:17,height:1.45)),
                if(i==0)...[
                  const SizedBox(height:12),
                  Text(tr('Illustrations are examples, not actual panel output.'),
                    textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall),
                  if(guide.warning)...[
                    const SizedBox(height:16),
                    _HelpNote(guide),
                  ],
                ],
              ]),
            ),
          ));
        },
      ),builder:(_,child)=>Transform.translate(
        key:const ValueKey('help-chapter-arrival'),
        offset:Offset(sign*12*(1-_Motion.settle.transform(arrival.value)),0),child:child))))),
      _TourPageDots(controller:pages,page:page,count:count,keyPrefix:'help-dot'),
      Padding(padding:const EdgeInsets.fromLTRB(20,12,20,4),child:Row(children:[
        // Keep the primary action anchored from the first slide onwards.
        // A disabled back button communicates the start without moving Next.
        IconButton(
          key:page==0?ValueKey(widget.previousGuide!=null?'help-previous-guide':'help-previous-disabled'):
            const ValueKey('help-previous-slide'),
          tooltip:page==0?tr('Previous guide'):MaterialLocalizations.of(context).previousPageTooltip,
          onPressed:page==0?widget.previousGuide:()=>move(page-1),
          icon:const _StudioIcon(Icons.arrow_back)),
        const SizedBox(width:8),
        Expanded(child:FilledButton(
          key:last?ValueKey(widget.hasNextGuide?'help-next-guide':'help-contents'):const ValueKey('help-next-slide'),
          onPressed:last?widget.finish:()=>move(page+1),
          child:_HelpPrimaryLabel(last:last,hasNextGuide:widget.hasNextGuide))),
      ])),
      TextButton(key:const ValueKey('help-read-steps'),onPressed:(){settleArrival();widget.read();},
        child:Text(tr('Step by step'),textAlign:TextAlign.center)),
      const SizedBox(height:8),
    ]);
  }
}

// Localized final actions can wrap onto more lines than Next. Reserve
// all three labels across the chapter sequence without mounting hidden text.
class _HelpPrimaryLabel extends StatelessWidget{
  final bool last,hasNextGuide;
  const _HelpPrimaryLabel({required this.last,required this.hasNextGuide});
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(ctx,box){
    final style=DefaultTextStyle.of(ctx).style;
    final next=tr('Next'),end=tr(hasNextGuide?'Next guide':'All help guides');
    final height=[next,tr('Next guide'),tr('All help guides')]
      .map((label)=>_linesHeight(ctx,label,style,box.maxWidth))
      .reduce(math.max).ceilToDouble();
    return ConstrainedBox(constraints:BoxConstraints(minHeight:height),
      child:Align(alignment:Alignment.center,widthFactor:1,heightFactor:1,
        child:Text(last?end:next,textAlign:TextAlign.center)));
  });
}

/// Fixed design coordinates keep the examples legible across device widths.
class _GuideScene extends StatelessWidget {
  final String id;
  const _GuideScene(this.id);

  @override Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget at(double x, double y, double w, double h, Widget child) =>
      Positioned(left: x, top: y, width: w, height: h, child: child);
    Widget picture(String kind, double x, double y, double w, double h) =>
      at(x,y,w,h,CustomPaint(painter: _HelpArt(kind,scheme)));
    Widget mark(IconData icon, double x, double y, [double size=36]) =>
      at(x,y,size,size,DecoratedBox(decoration: BoxDecoration(
        shape: BoxShape.circle, color: scheme.primaryContainer,
        border: Border.all(color: surface,width:2)),
        child: _StudioIcon(icon,size:size*.58,color:scheme.onPrimaryContainer)));
    Widget pair(String a,String b) => Row(children:[
      for(final kind in [a,b]) Expanded(child:CustomPaint(
        painter:_HelpArt(kind,scheme),size:const Size(66,88)))]);
    Widget action(IconData a, IconData b) => at(4,53,124,58,Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween, children:[
        _StudioIcon(a,size:42,color:_accentInk),_StudioIcon(Icons.arrow_forward,size:23,color:_accentInk),
        _StudioIcon(b,size:42,color:_accentInk)]));
    final layers = switch(id) {
      'windows-save' => [picture('art',16,3,100,133),mark(Icons.laptop_windows,3,108,43),mark(Icons.save_alt_rounded,81,116,44)],
      'windows-updates' => [picture('art',16,3,100,133),mark(Icons.system_update_outlined,3,108,43),mark(Icons.check_circle_outline,81,116,44)],
      'windows-backup' => [picture('gallery',0,12,132,94),mark(Icons.archive_outlined,3,110,45),mark(Icons.restore,81,110,45)],
      'windows-storage' => [picture('art',16,3,100,133),mark(Icons.storage_outlined,3,108,43),mark(Icons.folder_copy_outlined,81,116,44)],
      'phone-tap' => [picture('tap',0,8,132,104),mark(Icons.laptop_windows,4,112,40),mark(Icons.wifi,46,112,40),mark(Icons.bluetooth,88,112,40)],
      'first' => [picture('art',14,8,104,139),mark(Icons.add_a_photo_outlined,80,114,48)],
      'home' => [picture('gallery',3,45,126,86),mark(Icons.home_outlined,44,5,44),mark(Icons.add,48,126)],
      'frame' => [at(0,30,132,88,pair('fit','fill')),mark(Icons.crop,48,122)],
      'transfer' => [picture('tap',2,0,128,103),mark(Icons.bluetooth,16,113),mark(Icons.check,80,113)],
      'auto' => [picture('soft',0,42,50,82),picture('bright',82,42,50,82),picture('art',26,24,80,110),mark(Icons.star,46,4,40)],
      'profiles' => [picture('soft',0,8,72,98),picture('bright',58,47,74,104),mark(Icons.style_outlined,9,114)],
      'colours' => [picture('palette',4,0,124,64),mark(Icons.arrow_downward,48,64),picture('inks',4,103,124,60)],
      'dither' => [picture('art',7,2,95,132),picture('diffused',55,88,76,76),mark(Icons.zoom_in,12,127)],
      'adjust' => [for(int i=0;i<3;i++)picture(['dark','art','bright'][i],i*44.0,15,44,69),picture('compare',28,78,76,87),mark(Icons.tune,90,116)],
      'compare' => [picture('compare',5,0,122,141),mark(Icons.history,46,121,40)],
      'pro' => [picture('art',15,2,102,117),for(int i=0;i<3;i++)mark([Icons.crop,Icons.tune,Icons.science_outlined][i],4+i*44.0,124)],
      'patterns' => [for(int i=0;i<3;i++)picture(['ordered','diffused','solid'][i],5,3+i*54.0,122,51)],
      'local' => [picture('art',6,3,120,156),at(33,56,58,58,DecoratedBox(decoration:BoxDecoration(shape:BoxShape.circle,color:Colors.white30,border:Border.all(color:Colors.white,width:2)))),mark(Icons.brush_outlined,71,91,44)],
      'lab' => [picture('collage',2,4,128,127),mark(Icons.science_outlined,42,112,48)],
      'projects' => [mark(Icons.folder_open,3,4),picture('gallery',0,43,132,99),mark(Icons.search,83,116,46)],
      'saved' => [picture('art',2,6,88,114),picture('soft',44,45,88,114),mark(Icons.favorite,5,111,42)],
      'looks' => [picture('bright',4,6,79,106),picture('palette',47,82,81,77),mark(Icons.bookmark,85,18)],
      'collage' => [at(1,0,130,54,pair('bright','soft')),picture('collage',4,66,124,98),mark(Icons.arrow_downward,48,39)],
      'reading' => [picture('page',6,2,120,157),mark(Icons.bookmark_border,86,3),mark(Icons.send_outlined,76,116,44)],
      'table_styles' => [for(int i=0;i<3;i++)picture(['bright','soft','dark'][i],i*44.0,12,44,73),picture('palette',1,86,130,72)],
      'calibration' => [picture('chart',4,5,124,102),picture('inks',5,113,122,48),mark(Icons.tune,48,89)],
      'wizard' => [picture('camera',2,3,128,130),mark(Icons.camera_alt_outlined,44,117,44)],
      'lut' => [picture('chart',24,4,84,85),action(Icons.download,Icons.upload),picture('inks',10,113,112,51)],
      'settings' => [for(int i=0;i<3;i++)at(8,12+i*50.0,116,40,DecoratedBox(decoration:BoxDecoration(color:[const Color(0xfff8f6ff),const Color(0xff393548),Colors.black][i],borderRadius:BorderRadius.circular(10),border:Border.all(color:_hairline)),child:_StudioIcon([Icons.light_mode_outlined,Icons.dark_mode_outlined,Icons.contrast][i],color:i==0?Colors.black:Colors.white)))],
      'frameprefs' => [picture('art',12,0,108,133),mark(Icons.settings_outlined,16,117,42),mark(Icons.bluetooth,74,117,42)],
      'updates' => [mark(Icons.system_update,36,4,60),action(Icons.download,Icons.verified_user_outlined),mark(Icons.check_circle_outline,44,116,44)],
      'troubleshoot' => [picture('transfer',2,3,128,108),mark(Icons.bluetooth,4,118),mark(Icons.refresh,48,118),mark(Icons.visibility_outlined,92,118)],
      _ => [mark(Icons.help_outline,32,48,68)],
    };
    return FittedBox(fit:BoxFit.contain,child:SizedBox(width:132,height:166,
      child: Stack(children: layers)));
  }
}

/// Small, resolution-independent drawings. These are explanatory illustrations,
/// never colour-calibration targets or simulated panel measurements.
class _HelpArt extends CustomPainter{
  final String kind;
  final ColorScheme colors;
  const _HelpArt(this.kind,this.colors);
  Paint fill(Color c)=>Paint()..color=c;
  Paint line(Color c,[double w=1.5])=>Paint()..color=c..strokeWidth=w
    ..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
  RRect rounded(Rect rect,[double r=5])=>RRect.fromRectAndRadius(rect,Radius.circular(r));
  void plate(Canvas c,Rect r){
    c.drawRRect(rounded(r),fill(colors.surfaceContainerHighest));
    c.drawRRect(rounded(r),line(colors.outlineVariant));
  }
  void art(Canvas c,Rect r,{int variant=0}){
    // A synthetic mountain landscape, with deliberately simple colour regions.
    final palettes=[
      [const Color(0xff7298bc),const Color(0xfff9cf9a),const Color(0xff465d7d),const Color(0xff32736d)],
      [const Color(0xffac99c1),const Color(0xffffd8bd),const Color(0xff696288),const Color(0xff789b98)],
      [const Color(0xff8491f1),const Color(0xffffd18b),const Color(0xff4a4777),const Color(0xff2b8c74)],
      [const Color(0xff4d6280),const Color(0xffc69f73),const Color(0xff35465c),const Color(0xff285052)],
    ];
    final p=palettes[variant.clamp(0,3).toInt()];
    c.save();c.clipRRect(rounded(r,2));
    c.translate(r.left,r.top);c.scale(r.width/100,r.height/100);
    c.drawRect(const Rect.fromLTWH(0,0,100,100),Paint()..shader=
      LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[p[0],p[1]]).createShader(const Rect.fromLTWH(0,0,100,100)));
    c.drawCircle(const Offset(72,23),12,fill(p[1]));
    c.drawPath(Path()..moveTo(0,62)..lineTo(25,24)..lineTo(51,58)..lineTo(74,33)..lineTo(100,59)
      ..lineTo(100,100)..lineTo(0,100)..close(),fill(p[2]));
    c.drawPath(Path()..moveTo(0,80)..lineTo(31,51)..lineTo(62,75)..lineTo(90,52)..lineTo(100,68)
      ..lineTo(100,100)..lineTo(0,100)..close(),fill(p[3]));
    c.drawPath(Path()..moveTo(36,100)..lineTo(49,79)..lineTo(64,100)..close(),fill(p[1]));
    c.restore();
  }
  Rect portrait(Size size,{double fraction=.94}){
    final h=size.height*fraction,w=math.min(size.width*fraction,h*.75);
    return Rect.fromCenter(center:Offset(size.width/2,size.height/2),width:w,height:h);
  }
  void frame(Canvas c,Rect r,{String mode='normal',int variant=0}){
    c.drawRRect(rounded(r.inflate(2)),fill(colors.onSurface));
    c.save();c.clipRRect(rounded(r,3));c.drawRect(r,fill(Colors.black87));
    if(mode=='fit'){
      art(c,Rect.fromCenter(center:r.center,width:r.width,height:r.width/1.45),variant:variant);
    }else if(mode=='fill'){
      art(c,Rect.fromCenter(center:r.center,width:r.height*1.45,height:r.height),variant:variant);
    }else{art(c,r,variant:variant);}
    c.restore();
  }
  static const pigments=[Color(0xff151515),Color(0xfff6f4e9),Color(0xffd83b35),
    Color(0xffe5c63d),Color(0xff378752),Color(0xff3765ad)];
  void chart(Canvas c,Rect r,{int rows=5,bool measured=false}){
    c.drawRRect(rounded(r,3),fill(const Color(0xfff6f4e9)));
    final pad=r.shortestSide*.16,area=r.deflate(pad);
    for(int y=0;y<rows;y++)for(int x=0;x<6;x++){
      final w=area.width/6,h=area.height/rows;
      final a=pigments[(x+y)%6],b=pigments[(x+2*y+1)%6];
      final patch=Rect.fromLTWH(area.left+x*w,area.top+y*h,w-1,h-1);
      c.drawRect(patch,fill(Color.lerp(a,b,y==0?0:.35)!));
      if(measured){
        final dot=math.max(.8,math.min(w,h)*.15);
        c.drawCircle(patch.center,dot+0.5,fill(Colors.black));
        c.drawCircle(patch.center,dot,fill(Colors.white));
      }
    }
    final radius=math.max(2.0,pad*.29);
    for(final offset in [r.topLeft,r.topRight,r.bottomLeft,r.bottomRight]){
      final center=Offset(offset.dx<r.center.dx?offset.dx+pad*.5:offset.dx-pad*.5,
        offset.dy<r.center.dy?offset.dy+pad*.5:offset.dy-pad*.5);
      c.drawCircle(center,radius,fill(Colors.black));
      c.drawCircle(center,radius*.46,fill(Colors.white));
    }
    c.drawRRect(rounded(r,3),line(colors.outlineVariant,1));
  }
  void gallery(Canvas c,Rect r,{bool collage=false,int selected=-1}){
    plate(c,r);
    final area=r.deflate(5);
    final columns=collage?2:3,rows=collage?2:2;
    final gap=3.0,w=(area.width-gap*(columns-1))/columns,h=(area.height-gap*(rows-1))/rows;
    for(int y=0;y<rows;y++)for(int x=0;x<columns;x++){
      final tile=Rect.fromLTWH(area.left+x*(w+gap),area.top+y*(h+gap),w,h);
      final i=x+y*columns;
      art(c,tile,variant:i%4);
      if(i==selected){
        c.drawRRect(rounded(tile,2),line(Colors.black54,2.4));
        c.drawRRect(rounded(tile,2),line(accent,1.4));
      }
    }
  }
  void dots(Canvas c,Rect r){
    plate(c,r);final area=r.deflate(4),n=16,w=area.width/n,h=area.height/n;
    const bayer=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5];
    for(int y=0;y<n;y++)for(int x=0;x<n;x++){
      final t=x/(n-1);
      final threshold=kind=='ordered'?(bayer[(y%4)*4+x%4]+.5)/16:
        ((x*37+y*67+x*y*11)%97+.5)/97;
      final white=kind=='solid'?t>=.5:t>=threshold;
      c.drawRect(Rect.fromLTWH(area.left+x*w,area.top+y*h,w+.15,h+.15),
        fill(white?pigments[1]:pigments[0]));
    }
  }
  @override void paint(Canvas c,Size size){
    final bounds=Rect.fromLTWH(2,2,size.width-4,size.height-4);
    switch(kind){
      case 'smart-framing':
        // Source with an offset portrait crop, followed by the suggested Fill.
        plate(c,bounds);
        final r=bounds.deflate(9);
        final source=Rect.fromLTWH(r.left,r.top+5,r.width,r.height*.45);
        art(c,source);
        final crop=Rect.fromLTWH(source.left+source.width*.43,source.top,source.height*.75,source.height);
        for(final outside in [Rect.fromLTRB(source.left,source.top,crop.left,source.bottom),
          Rect.fromLTRB(crop.right,source.top,source.right,source.bottom)]){
          c.drawRect(outside,fill(Colors.black38));
        }
        c.drawRRect(rounded(crop,2),line(Colors.white,2));
        for(final p in [crop.topLeft,crop.topRight,crop.bottomLeft,crop.bottomRight]){
          c.drawCircle(p,2.8,fill(colors.primary));c.drawCircle(p,2.8,line(Colors.white,1));
        }
        final y=source.bottom+8,x=r.center.dx;
        c.drawLine(Offset(x,y),Offset(x,y+13),line(colors.primary,2));
        c.drawPath(Path()..moveTo(x-4,y+9)..lineTo(x,y+13)..lineTo(x+4,y+9),line(colors.primary,2));
        final h=r.bottom-y-19;
        final result=Rect.fromCenter(center:Offset(x,y+19+h/2),width:h*.75,height:h);
        frame(c,result,mode:'fill');
        break;
      case 'immersive-inspect':
        // Close/reset controls sit against a dark, uninterrupted preview.
        plate(c,bounds);
        final r=bounds.deflate(10),phone=Rect.fromCenter(center:r.center,width:r.width*.79,height:r.height*.94);
        c.drawRRect(rounded(phone,9),fill(Colors.black87));
        final proof=Rect.fromCenter(center:phone.center,width:phone.width-8,height:(phone.width-8)/.75);
        art(c,proof);
        for(final x in [phone.left+12,phone.right-12]){
          c.drawCircle(Offset(x,phone.top+12),7,fill(const Color(0xff333333)));
        }
        final a=Offset(phone.left+12,phone.top+12),b=Offset(phone.right-12,phone.top+12);
        c.drawLine(a-const Offset(3,3),a+const Offset(3,3),line(Colors.white,1.4));
        c.drawLine(a+const Offset(-3,3),a+const Offset(3,-3),line(Colors.white,1.4));
        c.drawRect(Rect.fromCenter(center:b,width:7,height:7),line(Colors.white,1.3));
        final tap=Offset(proof.right-12,proof.bottom-15);
        c.drawCircle(tap,9,line(Colors.white,2));c.drawCircle(tap,4,fill(colors.primary));
        c.drawPath(Path()..moveTo(tap.dx+7,tap.dy+7)..lineTo(tap.dx+17,tap.dy+16)
          ..lineTo(tap.dx+8,tap.dy+19)..close(),fill(Colors.white));
        break;
      case 'history-bookmark':
        // Several saved edit versions; the earlier and current recipes
        // can both be bookmarked without duplicating the source photograph.
        plate(c,bounds);
        final r=bounds.deflate(8),h=(r.height-8)/3;
        for(int i=0;i<3;i++){
          final row=Rect.fromLTWH(r.left,r.top+i*(h+4),r.width,h);
          c.drawRRect(rounded(row),fill(i==2?colors.primaryContainer:colors.surface));
          c.drawRRect(rounded(row),line(i==2?colors.primary:colors.outlineVariant));
          art(c,Rect.fromLTWH(row.left+5,row.top+5,(h-10)*.75,h-10),variant:i);
          final x=row.left+(h-10)*.75+11;
          c.drawLine(Offset(x,row.top+11),Offset(row.right-20,row.top+11),line(colors.outline,2));
          c.drawLine(Offset(x,row.top+21),Offset(row.right-29,row.top+21),line(colors.outlineVariant,2));
          if(i!=1){
            final flag=Rect.fromLTWH(row.right-14,row.top+4,9,15);
            c.drawPath(Path()..moveTo(flag.left,flag.top)..lineTo(flag.right,flag.top)
              ..lineTo(flag.right,flag.bottom)..lineTo(flag.center.dx,flag.bottom-4)
              ..lineTo(flag.left,flag.bottom)..close(),fill(colors.primary));
          }
        }
        break;
      case 'lab-accuracy':
        // Difference map over the source crop with a four-colour legend
        // and opacity control, deliberately illustrative rather than measured.
        plate(c,bounds);
        final r=bounds.deflate(7);
        final photo=Rect.fromCenter(center:Offset(r.center.dx,r.top+r.height*.32),width:r.width*.73,height:r.height*.61);
        art(c,photo);
        const bands=[Color(0xff23855e),Color(0xffe9c43a),Color(0xffed832e),Color(0xffc42e46)];
        for(int y=0;y<6;y++)for(int x=0;x<5;x++){
          final w=photo.width/5,h=photo.height/6;
          final band=(x==3&&y<2)?3:(y==2&&x>1)?2:(x+y)%3==0?1:0;
          c.drawRect(Rect.fromLTWH(photo.left+x*w,photo.top+y*h,w+.1,h+.1),fill(bands[band].withAlpha(158)));
        }
        c.drawRRect(rounded(photo,2),line(colors.outline,1));
        final sy=photo.bottom+12;
        c.drawLine(Offset(r.left+8,sy),Offset(r.right-8,sy),line(colors.outlineVariant,3));
        c.drawLine(Offset(r.left+8,sy),Offset(r.left+r.width*.67,sy),line(colors.primary,3));
        c.drawCircle(Offset(r.left+r.width*.67,sy),4,fill(colors.primary));
        for(int i=0;i<4;i++){
          final x=r.left+(i+.5)*r.width/4,rect=Rect.fromCenter(center:Offset(x,r.bottom-13),width:15,height:13);
          c.drawRRect(rounded(rect,2),fill(bands[i]));
          c.drawLine(Offset(x-5,r.bottom-3),Offset(x+5,r.bottom-3),line(colors.outline,1.3));
        }
        break;
      case 'fit':case 'fill':
        frame(c,portrait(size),mode:kind);break;
      case 'art':case 'soft':case 'bright':case 'dark':
        frame(c,portrait(size),variant:kind=='soft'?1:kind=='bright'?2:kind=='dark'?3:0);break;
      case 'compare-original':
        // Show an original and its processed counterpart as separate
        // pictures, not an A/B divider. The eye cues the original control.
        plate(c,bounds);
        final r=bounds.deflate(8),w=r.width*.60,h=r.height*.49;
        final original=Rect.fromLTWH(r.left,r.top,w,h);
        final edited=Rect.fromLTWH(r.right-w,r.bottom-h,w,h);
        frame(c,original,variant:0);frame(c,edited,variant:2);
        final eye=Offset(r.center.dx,r.center.dy);
        c.drawCircle(eye,15,fill(colors.surface));
        c.drawCircle(eye,15,line(colors.primary));
        c.drawPath(Path()..moveTo(eye.dx-10,eye.dy)
          ..quadraticBezierTo(eye.dx,eye.dy-13,eye.dx+10,eye.dy)
          ..quadraticBezierTo(eye.dx,eye.dy+13,eye.dx-10,eye.dy)
          ..close(),line(colors.primary,1.6));
        c.drawCircle(eye,3.5,fill(colors.primary));
        break;
      case 'compare-left-right':case 'compare-top-bottom':
        // A and B depict the same framing, split along the selected axis.
        final r=portrait(size,fraction:.89),vertical=kind=='compare-top-bottom';
        frame(c,r);
        c.save();c.clipRect(vertical?Rect.fromLTRB(r.left,r.center.dy,r.right,r.bottom):
          Rect.fromLTRB(r.center.dx,r.top,r.right,r.bottom));
        art(c,r,variant:2);c.restore();
        final mid=r.center;
        c.drawLine(vertical?Offset(r.left,mid.dy):Offset(mid.dx,r.top),
          vertical?Offset(r.right,mid.dy):Offset(mid.dx,r.bottom),line(Colors.white,2));
        c.drawCircle(mid,8,fill(colors.primaryContainer));
        final axis=vertical?const Offset(0,1):const Offset(1,0);
        final cross=vertical?const Offset(1,0):const Offset(0,1);
        c.drawLine(mid-axis*4,mid+axis*4,line(colors.onPrimaryContainer,1.5));
        for(final sign in [-1,1]){
          final tip=mid+axis*(sign*4.0);
          c.drawLine(tip,tip-axis*(sign*2.0)+cross*2,line(colors.onPrimaryContainer,1.5));
          c.drawLine(tip,tip-axis*(sign*2.0)-cross*2,line(colors.onPrimaryContainer,1.5));
        }
        for(final (label,point) in [('A',r.topLeft+const Offset(12,12)),
            ('B',vertical?r.bottomLeft+const Offset(12,-12):r.topRight+const Offset(-12,12))]){
          c.drawCircle(point,8,fill(Colors.black87));
          // These two simple marks are graphical labels, independent of
          // fonts and writing direction, like the comparison's A/B badges.
          c.save();c.translate(point.dx,point.dy);
          final mark=line(Colors.white,1.4);
          if(label=='A'){
            c.drawPath(Path()..moveTo(-3.5,4)..lineTo(0,-4)..lineTo(3.5,4),mark);
            c.drawLine(const Offset(-2,1),const Offset(2,1),mark);
          }else{
            c.drawPath(Path()..moveTo(-3,4)..lineTo(-3,-4)..lineTo(0,-4)
              ..quadraticBezierTo(4,-4,3,-1)..quadraticBezierTo(2,0,0,0)
              ..lineTo(-3,0)..moveTo(0,0)..quadraticBezierTo(5,0,3,3)
              ..quadraticBezierTo(2,4,0,4)..lineTo(-3,4),mark);
          }
          c.restore();
        }
        break;
      case 'compare':
        final r=portrait(size);
        frame(c,r);
        c.save();c.clipRect(Rect.fromLTRB(r.center.dx,r.top,r.right,r.bottom));
        art(c,r,variant:2);c.restore();
        c.drawLine(Offset(r.center.dx,r.top),Offset(r.center.dx,r.bottom),line(Colors.white,2));
        c.drawCircle(r.center,6,fill(Colors.white));
        c.drawLine(r.center-const Offset(3,0),r.center+const Offset(3,0),line(Colors.black,1.4));break;
      case 'collage-select':
        // Separate photographs, each visibly selected for one layout.
        plate(c,bounds);
        final r=bounds.deflate(9),w=r.width*.68,h=r.height*.37;
        for(int i=0;i<3;i++){
          final card=Rect.fromLTWH(i.isEven?r.left:r.right-w,r.top+i*(r.height-h)/2,w,h);
          frame(c,card,variant:i);
          final tick=card.topRight+const Offset(-7,7);
          c.drawCircle(tick,9,fill(colors.primaryContainer));
          c.drawPath(Path()..moveTo(tick.dx-4,tick.dy)..lineTo(tick.dx-1,tick.dy+3)
            ..lineTo(tick.dx+4,tick.dy-3),line(colors.onPrimaryContainer,2));
        }
        break;
      case 'collage-layout':case 'collage-editor':
        // Three chosen photos become a single page. In Layout, the
        // selected slot has crop handles; in Edit, the whole page is framed.
        plate(c,bounds);
        final r=Rect.fromLTWH(bounds.left+19,bounds.top+8,bounds.width-38,bounds.height-46);
        final paper=const Color(0xfffaf9ed);
        c.drawRRect(rounded(r,3),fill(paper));
        final area=r.deflate(5),gap=4.0;
        final upper=Rect.fromLTWH(area.left,area.top,area.width,area.height*.54-gap/2);
        final lowerY=upper.bottom+gap,half=(area.width-gap)/2;
        final left=Rect.fromLTWH(area.left,lowerY,half,area.bottom-lowerY);
        final right=Rect.fromLTWH(left.right+gap,lowerY,half,left.height);
        art(c,upper,variant:0);art(c,left,variant:1);art(c,right,variant:2);
        final controls=Rect.fromLTRB(bounds.left+8,r.bottom+8,bounds.right-8,bounds.bottom-5);
        if(kind=='collage-layout'){
          c.drawRRect(rounded(upper,2),line(colors.primary,2));
          for(final p in [upper.topLeft,upper.topRight,upper.bottomLeft,upper.bottomRight]){
            c.drawCircle(p,3,fill(colors.primaryContainer));
            c.drawCircle(p,3,line(colors.primary,1));
          }
          // Drag across a selected photo without moving the paper.
          final mid=upper.center,pen=line(Colors.white,2);
          c.drawLine(mid-const Offset(15,0),mid+const Offset(15,0),pen);
          for(final side in [-1,1]){
            final tip=mid+Offset(side*15.0,0);
            c.drawPath(Path()..moveTo(tip.dx-side*5,tip.dy-5)..lineTo(tip.dx,tip.dy)
              ..lineTo(tip.dx-side*5,tip.dy+5),pen);
          }
          for(int i=0;i<4;i++){
            final tile=Rect.fromLTWH(controls.left+i*controls.width/4+2,
              controls.top,controls.width/4-4,controls.height);
            c.drawRRect(rounded(tile,4),fill(i==1?colors.primaryContainer:colors.surface));
            final icon=tile.deflate(5),ink=i==1?colors.onPrimaryContainer:colors.outline;
            final pen=line(ink,1.4);
            if(i==0){
              c.drawRRect(rounded(icon,1),pen);
              c.drawLine(Offset(icon.center.dx,icon.top),Offset(icon.center.dx,icon.bottom),pen);
              c.drawLine(Offset(icon.left,icon.center.dy),Offset(icon.right,icon.center.dy),pen);
            }else if(i==1){
              c.drawPath(Path()..moveTo(icon.left,icon.top+3)..lineTo(icon.left,icon.bottom)
                ..lineTo(icon.right-3,icon.bottom)..moveTo(icon.right,icon.bottom-3)
                ..lineTo(icon.right,icon.top)..lineTo(icon.left+3,icon.top),pen);
            }else if(i==2){
              c.drawLine(icon.topLeft,icon.bottomLeft,pen);c.drawLine(icon.topRight,icon.bottomRight,pen);
              c.drawLine(Offset(icon.left,icon.center.dy),Offset(icon.right,icon.center.dy),pen);
            }else{
              c.drawCircle(icon.center,icon.shortestSide/2,pen);
              c.drawCircle(icon.center,icon.shortestSide/4,fill(ink));
            }
          }
        }else{
          c.drawRRect(rounded(r.inflate(2),4),line(colors.onSurface,3));
          // The three editing sliders act on the finished combined image.
          for(int i=0;i<3;i++){
            final y=controls.top+(i+.5)*controls.height/3;
            c.drawLine(Offset(controls.left+5,y),Offset(controls.right-5,y),line(colors.outline,1.6));
            c.drawCircle(Offset(controls.left+controls.width*[.30,.70,.48][i],y),3.5,fill(colors.primary));
          }
        }
        break;
      case 'local-mixer':
        // One sampled hue range, with the actual colour-chip/slider
        // vocabulary of Mixer rather than an unrelated A/B comparison.
        plate(c,bounds);
        final r=Rect.fromLTWH(bounds.left+9,bounds.top+7,bounds.width-18,bounds.height*.60);
        frame(c,r,variant:0);
        final sample=Offset(r.left+r.width*.72,r.top+r.height*.23);
        c.drawCircle(sample,10,line(Colors.white,2));
        c.drawCircle(sample,6,line(Colors.black87,1.2));
        final swatches=[const Color(0xffff5559),const Color(0xffff963c),const Color(0xffffdd55),
          const Color(0xff62cc74),const Color(0xff54ddd9),const Color(0xff507bff),
          const Color(0xffa374ff),const Color(0xfff454ad),const Color(0xffe8aa83)];
        final area=Rect.fromLTRB(bounds.left+7,r.bottom+6,bounds.right-7,bounds.bottom-4);
        for(int i=0;i<swatches.length;i++){
          final center=Offset(area.left+(i+.5)*area.width/swatches.length,area.top+7);
          c.drawCircle(center,5,fill(swatches[i]));
          if(i==2){
            c.drawCircle(center,7,line(colors.primary,1.4));
            c.drawPath(Path()..moveTo(center.dx-2,center.dy)..lineTo(center.dx,center.dy+2)
              ..lineTo(center.dx+3,center.dy-2),line(Colors.black,1.3));
          }
        }
        for(int i=0;i<3;i++){
          final y=area.top+21+i*(area.height-24)/2;
          c.drawLine(Offset(area.left+4,y),Offset(area.right-4,y),line(colors.outline,1.6));
          c.drawCircle(Offset(area.left+area.width*[.57,.75,.49][i],y),3.6,fill(colors.primary));
        }
        break;
      case 'local-masks':
        // Compare the brush's painted path and the direction/extent of
        // linear and radial masks on the same artwork. These are one
        // tool at a time, not three simultaneous masks on one picture.
        plate(c,bounds);
        final area=bounds.deflate(7),h=(area.height-8)/3;
        for(int i=0;i<3;i++){
          final r=Rect.fromLTWH(area.left,area.top+i*(h+4),area.width,h);
          art(c,r,variant:0);
          c.save();c.clipRRect(rounded(r,2));
          final a=Offset(r.left+r.width*.28,r.center.dy);
          final b=Offset(r.left+r.width*.72,r.center.dy);
          final mask=colors.primary.withOpacity(.67);
          if(i==0){
            final path=Path()..moveTo(a.dx-8,a.dy+8)
              ..quadraticBezierTo(a.dx+9,a.dy-16,a.dx+23,a.dy-5)
              ..quadraticBezierTo(a.dx+36,a.dy+10,b.dx,b.dy-8);
            c.drawPath(path,line(mask,15));
            c.drawPath(path,line(Colors.white.withOpacity(.9),1.6));
            c.drawCircle(Offset(b.dx,b.dy-8),4,line(Colors.white,1.6));
          }else if(i==1){
            c.drawRect(r,Paint()..shader=LinearGradient(
              colors:[mask,mask,mask.withOpacity(0)],stops:const [0,.25,.76])
              .createShader(r));
            c.drawLine(a,b,line(Colors.white,1.6));
            for(final p in [a,b])c.drawCircle(p,3,line(Colors.white,1.6));
          }else{
            final center=r.center,radius=r.height*.39;
            c.drawCircle(center,radius,Paint()..shader=RadialGradient(
              colors:[mask,mask.withOpacity(0)]).createShader(
                Rect.fromCircle(center:center,radius:radius)));
            c.drawCircle(center,radius,line(Colors.white,1.5));
            c.drawLine(center,center+Offset(radius,0),line(Colors.white,1.6));
            c.drawCircle(center,2.5,fill(Colors.white));
          }
          c.restore();c.drawRRect(rounded(r,2),line(colors.outlineVariant,1));
        }
        break;
      case 'lab-crop-a':case 'lab-crop-b':case 'lab-crop-c':case 'lab-crop-d':
        // The native Lab sheet copies the same central half-width and
        // half-height region from each portrait proof. No interactive
        // badge, gutter or border belongs in the rendered pixels.
        final variant=const {'lab-crop-a':0,'lab-crop-b':2,'lab-crop-c':1,'lab-crop-d':3}[kind]!;
        final cell=Offset.zero&size;
        c.save();c.clipRect(cell);
        art(c,Rect.fromCenter(center:cell.center,width:cell.width*2,height:cell.height*2),variant:variant);
        c.restore();
        break;
      case 'lab-four':case 'lab-sheet':
        // Lab compares four recipes of the same image, not a photo gallery.
        // A physical test sheet contains the four matching cropped areas
        // without the interactive badges or selection border.
        plate(c,bounds);
        final sheet=kind=='lab-sheet';
        final r=Rect.fromLTWH(bounds.left+12,bounds.top+8,bounds.width-24,bounds.height-37);
        final gap=sheet?0.0:3.0,w=(r.width-gap)/2,h=(r.height-gap)/2;
        if(sheet)c.drawRRect(rounded(r.inflate(3),4),fill(colors.onSurface));
        for(int i=0;i<4;i++){
          final cell=Rect.fromLTWH(r.left+(i%2)*(w+gap),r.top+(i~/2)*(h+gap),w,h);
          if(sheet){
            c.save();c.clipRect(cell);art(c,Rect.fromCenter(center:cell.center,
              width:cell.width*2,height:cell.height*2),variant:i);c.restore();
          }else{
            art(c,cell,variant:i);
            c.drawRRect(rounded(cell,2),line(i==1?colors.primary:colors.outlineVariant,i==1?2:1));
            final badge=cell.topLeft+const Offset(9,9);
            c.drawCircle(badge,7,fill(i==1?colors.primaryContainer:Colors.black87));
            c.save();c.translate(badge.dx,badge.dy);
            final pen=line(i==1?colors.onPrimaryContainer:Colors.white,1.3);
            switch(i){
              case 0:
                c.drawPath(Path()..moveTo(-3,3.5)..lineTo(0,-3.5)..lineTo(3,3.5),pen);
                c.drawLine(const Offset(-2,1),const Offset(2,1),pen);break;
              case 1:
                c.drawPath(Path()..moveTo(-3,3.5)..lineTo(-3,-3.5)..lineTo(0,-3.5)
                  ..quadraticBezierTo(4,-3.5,3,-1)..quadraticBezierTo(2,0,0,0)
                  ..lineTo(-3,0)..moveTo(0,0)..quadraticBezierTo(5,0,3,2.5)
                  ..quadraticBezierTo(2,3.5,0,3.5)..lineTo(-3,3.5),pen);break;
              case 2:
                c.drawPath(Path()..moveTo(3,-2.5)..quadraticBezierTo(-3,-5,-3,0)
                  ..quadraticBezierTo(-3,5,3,2.5),pen);break;
              case 3:
                c.drawPath(Path()..moveTo(-3,-3.5)..lineTo(-3,3.5)..lineTo(-1,3.5)
                  ..quadraticBezierTo(5,3.5,5,0)..quadraticBezierTo(5,-3.5,-1,-3.5)
                  ..close(),pen);break;
            }
            c.restore();
          }
        }
        final y=r.bottom+14;
        if(sheet){
          // A small frame stand distinguishes the physical test from
          // the interactive comparison screen.
          c.drawLine(Offset(r.center.dx-18,y),Offset(r.center.dx+18,y),line(colors.outline,3));
          c.drawLine(Offset(r.center.dx,y-7),Offset(r.center.dx,y),line(colors.outline,3));
        }else{
          for(int i=0;i<3;i++){
            final chip=Rect.fromLTWH(r.left+i*r.width/3+2,y-6,r.width/3-4,14);
            c.drawRRect(rounded(chip,3),fill(colors.surface));
            c.drawLine(Offset(chip.left+5,chip.center.dy),Offset(chip.right-7,chip.center.dy),
              line(colors.outline,1.4));
            c.drawCircle(Offset(chip.right-7,chip.center.dy),2,fill(colors.primary));
          }
        }
        break;
      case 'lab-shadow':
        // Use the actual diagnostic legend colours with a synthetic
        // artwork. Illustrate local regions, not a predicted physical output.
        plate(c,bounds);
        final r=Rect.fromLTWH(bounds.left+15,bounds.top+8,bounds.width-30,bounds.height-46);
        frame(c,r,variant:3);
        const blue=Color(0xff3286ff),yellow=Color(0xffffce36),green=Color(0xff35c979),red=Color(0xffef4444);
        c.save();c.clipRRect(rounded(r,2));
        c.drawRect(r,fill(green.withOpacity(.58)));
        final upper=Path()..moveTo(r.left,r.top+r.height*.66)
          ..lineTo(r.left+r.width*.35,r.top+r.height*.47)..lineTo(r.left+r.width*.63,r.top+r.height*.73)
          ..lineTo(r.right,r.top+r.height*.55)..lineTo(r.right,r.bottom)
          ..lineTo(r.left,r.bottom)..close();
        c.drawPath(upper,fill(blue.withOpacity(.80)));
        c.drawPath(Path()..moveTo(r.left,r.top+r.height*.66)
          ..lineTo(r.left+r.width*.35,r.top+r.height*.47)..lineTo(r.left+r.width*.63,r.top+r.height*.73)
          ..lineTo(r.right,r.top+r.height*.55),line(yellow.withOpacity(.9),5));
        c.restore();
        final barY=r.bottom+11;
        c.drawLine(Offset(r.left,barY),Offset(r.right,barY),line(colors.outline,2));
        c.drawCircle(Offset(r.left+r.width*.38,barY),4,fill(colors.primary));
        for(final (i,ink) in [blue,yellow,green,red].indexed){
          final pos=Offset(r.left+(i+.5)*r.width/4,bounds.bottom-9);
          c.drawCircle(pos,5,fill(ink));
          if(i==3)c.drawCircle(pos,7,line(colors.outline,1));
        }
        break;
      case 'library-unified':
      case 'library-actions':
      case 'library-recovery':
      case 'transfer-keep':
        // Illustrate the actual library heading/tab controls, multi-item
        // action sheet, recovery, and the accepted-transfer keep actions.
        plate(c,bounds);
        final r=bounds.deflate(8);
        void stripe(double y,double left,double right,{Color? ink}){
          c.drawLine(Offset(left,y),Offset(right,y),line(ink??colors.outline,2));
        }
        void tile(Rect t,int i,{bool selected=false}){
          art(c,t,variant:i%4);
          c.drawRRect(rounded(t),line(selected?colors.primary:colors.outlineVariant,selected?2:1));
          if(selected){
            c.drawCircle(t.center,9,fill(colors.primary));
            c.drawPath(Path()..moveTo(t.center.dx-4,t.center.dy)..lineTo(t.center.dx-1,t.center.dy+3)
              ..lineTo(t.center.dx+4,t.center.dy-4),line(colors.onPrimary,1.8));
          }
        }
        void heart(Offset o){
          c.drawPath(Path()..moveTo(o.dx,o.dy+7)..cubicTo(o.dx-15,o.dy-5,o.dx-6,o.dy-12,o.dx,o.dy-5)
            ..cubicTo(o.dx+6,o.dy-12,o.dx+15,o.dy-5,o.dx,o.dy+7)..close(),fill(colors.primary));
        }
        void bookmark(Offset o){
          c.drawPath(Path()..moveTo(o.dx-7,o.dy-9)..lineTo(o.dx+7,o.dy-9)
            ..lineTo(o.dx+7,o.dy+9)..lineTo(o.dx,o.dy+4)..lineTo(o.dx-7,o.dy+9)..close(),line(colors.primary,2));
        }
        void trash(Offset o){
          c.drawRRect(rounded(Rect.fromCenter(center:o+const Offset(0,3),width:12,height:13),2),line(colors.onSurface,1.5));
          stripe(o.dy-5,o.dx-8,o.dx+8,ink:colors.onSurface);
          stripe(o.dy-8,o.dx-3,o.dx+3,ink:colors.onSurface);
        }
        if(kind=='library-unified'){
          stripe(r.top+6,r.left+6,r.left+54,ink:colors.primary);
          c.drawPath(Path()..moveTo(r.left+61,r.top+2)..lineTo(r.left+66,r.top+6)
            ..lineTo(r.left+61,r.top+10),line(colors.primary,1.6));
          trash(Offset(r.right-11,r.top+6));
          final tabs=Rect.fromLTWH(r.left,r.top+17,r.width,19);
          c.drawRRect(rounded(tabs,8),fill(colors.surface));
          c.drawRRect(rounded(Rect.fromLTWH(tabs.left+2,tabs.top+2,tabs.width/3-2,15),6),fill(colors.primaryContainer));
          for(int i=0;i<3;i++)stripe(tabs.center.dy,tabs.left+i*tabs.width/3+7,tabs.left+(i+1)*tabs.width/3-7);
          final search=Rect.fromLTWH(r.left,r.top+41,r.width-25,19);
          c.drawRRect(rounded(search,6),fill(colors.surface));
          final o=Offset(search.left+10,search.center.dy-1);
          c.drawCircle(o,4,line(colors.primary,1.5));
          c.drawLine(o+const Offset(3,3),o+const Offset(6,6),line(colors.primary,1.5));
          stripe(search.center.dy,search.left+23,search.right-8);
          for(int i=0;i<3;i++){
            final y=search.top+4+i*5;
            stripe(y,r.right-18,r.right-3);
            c.drawCircle(Offset(r.right-14+i*4,y),2.5,fill(colors.primary));
          }
          final w=(r.width-6)/3,h=(r.height-70)/2;
          for(int i=0;i<6;i++)tile(Rect.fromLTWH(r.left+(i%3)*(w+3),r.top+65+(i~/3)*(h+4),w,h),i);
        }else if(kind=='library-actions'){
          final w=(r.width-6)/3,h=(r.height-38)/2;
          stripe(r.top+7,r.left+10,r.right-30,ink:colors.primary);
          for(int i=0;i<6;i++)tile(Rect.fromLTWH(r.left+(i%3)*(w+3),r.top+18+(i~/3)*(h+4),w,h),i,selected:i==0||i==2);
          final button=Rect.fromLTWH(r.left,r.bottom-17,r.width,17);
          c.drawRRect(rounded(button,8),fill(colors.primary));
          stripe(button.center.dy,button.left+25,button.right-25,ink:colors.onPrimary);
          // Two selected artworks, then the opening action sheet.
          final sheet=Rect.fromLTWH(r.left+24,r.top+63,r.width-24,64);
          c.drawRRect(rounded(sheet,8),fill(colors.surface));c.drawRRect(rounded(sheet,8),line(colors.outlineVariant));
          for(int i=0;i<3;i++){final y=sheet.top+16+i*18;c.drawCircle(Offset(sheet.left+12,y),3,fill(colors.primary));stripe(y,sheet.left+22,sheet.right-8);}
        }else if(kind=='library-recovery'){
          trash(Offset(r.left+12,r.top+11));stripe(r.top+10,r.left+28,r.right-8,ink:colors.primary);
          // Recovery tiles show type/name instead of an artwork thumbnail.
          final box=Rect.fromLTWH(r.left,r.top+26,r.width,r.height-52);
          final w=(box.width-6)/2,h=(box.height-6)/2;
          for(int i=0;i<4;i++){
            final t=Rect.fromLTWH(box.left+(i%2)*(w+6),box.top+(i~/2)*(h+6),w,h);
            c.drawRRect(rounded(t),fill(colors.surface));
            c.drawRRect(rounded(t),line(i==0?colors.primary:colors.outlineVariant,i==0?2:1));
            stripe(t.center.dy-5,t.left+7,t.right-7);
            stripe(t.center.dy+5,t.left+12,t.right-12);
          }
          final o=Offset(r.center.dx,r.bottom-10);
          c.drawArc(Rect.fromCenter(center:o,width:20,height:20),-.8,4.6,false,line(colors.primary,2.2));
          c.drawPath(Path()..moveTo(o.dx-9,o.dy-7)..lineTo(o.dx-10,o.dy+1)..lineTo(o.dx-2,o.dy-1),line(colors.primary,2));
        }else{
          final image=Rect.fromCenter(center:Offset(r.center.dx,r.top+40),width:52,height:70);
          frame(c,image);
          final check=Offset(r.center.dx,r.top+91);
          c.drawCircle(check,8,fill(colors.primary));
          c.drawPath(Path()..moveTo(check.dx-4,check.dy)..lineTo(check.dx-1,check.dy+3)
            ..lineTo(check.dx+4,check.dy-4),line(colors.onPrimary,1.6));
          final w=(r.width-6)/2;
          for(int i=0;i<2;i++){
            final card=Rect.fromLTWH(r.left+i*(w+6),r.bottom-39,w,39);
            c.drawRRect(rounded(card,8),fill(colors.surface));c.drawRRect(rounded(card,8),line(colors.primary));
            final o=Offset(card.center.dx,card.top+15);
            if(i==0)heart(o);else bookmark(o);
            stripe(card.bottom-8,card.left+10,card.right-10);
          }
        }
        break;
      case 'projects-recent':
      case 'projects-manage':
      case 'projects-favourite':
        // Show the distinction between the Home shelf and Manage's
        // searchable grid, using the same corner badges as project cards.
        plate(c,bounds);
        final r=bounds.deflate(7);
        void heart(Offset center,{bool solid=true,Color? ink}){
          final p=Path()..moveTo(center.dx,center.dy+4)
            ..cubicTo(center.dx-12,center.dy-4,center.dx-5,center.dy-9,center.dx,center.dy-4)
            ..cubicTo(center.dx+5,center.dy-9,center.dx+12,center.dy-4,center.dx,center.dy+4)..close();
          c.drawPath(p,solid?fill(ink??colors.primary):line(ink??colors.onSurface,1.4));
        }
        void card(Rect tile,int variant,{bool favourite=false,bool selected=false,bool menu=false,bool selecting=false}){
          c.drawRRect(rounded(tile,4),fill(colors.surface));
          art(c,tile.deflate(2),variant:variant);
          c.drawRRect(rounded(tile,4),line(selected?colors.primary:colors.outlineVariant,selected?2:1));
          if(favourite){
            final center=Offset(tile.right-9,tile.top+10);
            c.drawCircle(center,8,fill(Colors.black87));
            c.save();c.translate(center.dx,center.dy);c.scale(.7);
            heart(Offset.zero,ink:Colors.white);c.restore();
          }
          if(menu||selecting){
            final center=Offset(tile.right-9,tile.bottom-9);
            c.drawCircle(center,8,fill(Colors.black87));
            if(selected){
              c.drawPath(Path()..moveTo(center.dx-4,center.dy)..lineTo(center.dx-1,center.dy+3)
                ..lineTo(center.dx+4,center.dy-3),line(Colors.white,1.7));
            }else if(selecting){
              c.drawCircle(center,4.5,line(Colors.white,1.4));
            }else{
              for(int i=-1;i<=1;i++)c.drawCircle(center+Offset(0,i*3.0),1.1,fill(Colors.white));
            }
          }
        }
        if(kind=='projects-recent'){
          // Home's segmented tabs and horizontal, caption-free shelf,
          // with the card's options menu opened over the artwork.
          final tabs=Rect.fromLTWH(r.left,r.top,r.width,19);
          c.drawRRect(rounded(tabs,8),fill(colors.surface));
          c.drawRRect(rounded(Rect.fromLTWH(tabs.left+2,tabs.top+2,tabs.width/3-2,15),6),
            fill(colors.primaryContainer));
          for(int i=0;i<3;i++){
            final x=tabs.left+(i+.5)*tabs.width/3;
            c.drawLine(Offset(x-11,tabs.center.dy),Offset(x+11,tabs.center.dy),
              line(i==0?colors.primary:colors.outline,2));
          }
          final w=(r.width-6)/3;
          for(int i=0;i<3;i++)card(Rect.fromLTWH(r.left+i*(w+3),r.top+35,w,54),i,menu:true);
          final popup=Rect.fromLTWH(r.left+17,r.top+77,r.width-21,r.height-80);
          c.drawRRect(rounded(popup),fill(colors.surface));
          c.drawRRect(rounded(popup),line(colors.outlineVariant));
          for(int i=0;i<3;i++){
            final y=popup.top+9+i*(popup.height-7)/3;
            c.drawCircle(Offset(popup.left+9,y),3,fill(colors.primary));
            c.drawLine(Offset(popup.left+18,y),Offset(popup.right-8-i*4,y),line(colors.outline,2));
          }
        }else if(kind=='projects-manage'){
          // A search field, favourite and sorting/album filters, then
          // four columns at ordinary text sizes. No captions on images.
          final search=Rect.fromLTWH(r.left,r.top,r.width,20);
          c.drawRRect(rounded(search,7),fill(colors.surface));
          c.drawRRect(rounded(search,7),line(colors.outlineVariant));
          final glass=Offset(search.left+11,search.center.dy-1);
          c.drawCircle(glass,4.5,line(colors.primary,1.6));
          c.drawLine(glass+const Offset(3,3),glass+const Offset(7,7),line(colors.primary,1.6));
          c.drawLine(Offset(search.left+25,search.center.dy),Offset(search.right-13,search.center.dy),
            line(colors.outline,2));
          heart(Offset(r.left+9,r.top+34),solid:false);
          for(int i=0;i<2;i++){
            final chip=Rect.fromLTWH(r.left+23+i*(r.width-23)/2,r.top+26,(r.width-23)/2-3,16);
            c.drawRRect(rounded(chip,6),fill(i==1?colors.primaryContainer:colors.surface));
            c.drawLine(Offset(chip.left+5,chip.center.dy),Offset(chip.right-5,chip.center.dy),line(colors.outline,1.5));
          }
          final w=(r.width-9)/4,h=(r.height-53-6)/3;
          for(int y=0;y<3;y++)for(int x=0;x<4;x++){
            card(Rect.fromLTWH(r.left+x*(w+3),r.top+53+y*(h+3),w,h),x+y,
              favourite:x==0&&y==0,menu:false);
          }
        }else{
          // A heart identifies the favourite itself; the selection
          // checkmark is a different state on a different project.
          final bar=Rect.fromLTWH(r.left,r.top,r.width,19);
          c.drawRRect(rounded(bar,7),fill(colors.surface));
          c.drawLine(Offset(bar.left+7,bar.center.dy-4),Offset(bar.left+15,bar.center.dy+4),line(colors.onSurface,1.4));
          c.drawLine(Offset(bar.left+15,bar.center.dy-4),Offset(bar.left+7,bar.center.dy+4),line(colors.onSurface,1.4));
          c.drawLine(Offset(bar.left+23,bar.center.dy),Offset(bar.right-28,bar.center.dy),line(colors.outline,2));
          final w=(r.width-8)/2,h=(r.height-32)/2;
          for(int i=0;i<4;i++)card(Rect.fromLTWH(r.left+(i%2)*(w+8),r.top+26+(i~/2)*(h+5),w,h),i,
            favourite:i==0,selected:i==3,selecting:true);
          final x=bar.right-12,y=bar.center.dy;
          c.drawRRect(rounded(Rect.fromCenter(center:Offset(x,y+2),width:9,height:10),1),line(colors.onSurface,1.4));
          c.drawLine(Offset(x-6,y-4),Offset(x+6,y-4),line(colors.onSurface,1.4));
          c.drawLine(Offset(x-2,y-6),Offset(x+2,y-6),line(colors.onSurface,1.4));
        }
        break;
      case 'collage-output':
        // A flattened Grid layout uses the real print geometry and paper,
        // with no crop guides, selection highlight or editing chrome.
        c.save();c.scale(size.width/_page.width,size.height/_page.height);
        c.drawRect(Offset.zero&_page,fill(Color(_colors[0])));
        final prints=collagePlan(4,0,42,20,0);
        for(final (i,print) in prints.indexed){
          c.save();c.clipRRect(rounded(print.photo,12));
          art(c,print.photo,variant:i);c.restore();
        }
        c.restore();
        break;
      case 'gallery':case 'collage':
        gallery(c,bounds,collage:kind=='collage');break;
      case 'collage-photo':
        gallery(c,bounds,collage:true,selected:1);break;
      case 'solid':case 'ordered':case 'diffused':dots(c,bounds);break;
      case 'precision-number':
        // A slider's number opens a whole-number keypad. Draw the number
        // and keys as simple graphical digits, independent of locale fonts.
        plate(c,bounds);
        final r=bounds.deflate(8),top=r.top;
        final value=Rect.fromCenter(center:Offset(r.right-22,top+13),width:43,height:22);
        c.drawRRect(rounded(value,10),fill(colors.primaryContainer));
        c.drawRRect(rounded(value,10),line(colors.primary));
        final sliderY=top+35;
        c.drawLine(Offset(r.left+5,sliderY),Offset(r.right-5,sliderY),line(colors.outlineVariant,3));
        final knob=Offset(r.left+r.width*.36,sliderY);
        c.drawCircle(knob,5,fill(colors.primary));
        // Small seven-segment numerals keep the diagram legible even when
        // a test or device lacks a particular font.
        const segments=[0x3f,0x06,0x5b,0x4f,0x66,0x6d,0x7d,0x07,0x7f,0x6f];
        void digit(int n,Offset at,double scale,Color ink){
          const lines=[
            [Offset(0,0),Offset(4,0)],[Offset(4,0),Offset(4,5)],
            [Offset(4,5),Offset(4,10)],[Offset(0,10),Offset(4,10)],
            [Offset(0,5),Offset(0,10)],[Offset(0,0),Offset(0,5)],
            [Offset(0,5),Offset(4,5)],
          ];
          for(int s=0;s<7;s++)if((segments[n]&(1<<s))!=0){
            c.drawLine(at+lines[s][0]*scale,at+lines[s][1]*scale,line(ink,math.max(1.0,scale)));
          }
        }
        final number=value.center;
        c.drawLine(number+const Offset(-13,0),number+const Offset(-7,0),line(colors.onPrimaryContainer,1.6));
        digit(1,number+const Offset(-4,-6),1.2,colors.onPrimaryContainer);
        digit(2,number+const Offset(4,-6),1.2,colors.onPrimaryContainer);
        final arrow=Offset(r.center.dx,sliderY+12);
        c.drawLine(arrow,arrow+const Offset(0,9),line(colors.primary,1.5));
        c.drawPath(Path()..moveTo(arrow.dx-4,arrow.dy+5)..lineTo(arrow.dx,arrow.dy+9)
          ..lineTo(arrow.dx+4,arrow.dy+5),line(colors.primary,1.5));
        final pad=Rect.fromLTRB(r.left+8,sliderY+25,r.right-8,r.bottom);
        final kw=(pad.width-6)/3,kh=(pad.height-9)/4;
        for(int i=0;i<12;i++){
          final key=Rect.fromLTWH(pad.left+(i%3)*(kw+3),pad.top+(i~/3)*(kh+3),kw,kh);
          final confirm=i==11;
          c.drawRRect(rounded(key,4),fill(confirm?colors.primary:colors.surface));
          c.drawRRect(rounded(key,4),line(colors.outlineVariant));
          final p=key.center;
          if(i<9||i==10){digit(i==10?0:i+1,p-const Offset(2,5),1,colors.onSurface);}
          else if(i==9){c.drawLine(p-const Offset(4,0),p+const Offset(4,0),line(colors.onSurface,1.5));}
          else{c.drawPath(Path()..moveTo(p.dx-4,p.dy)..lineTo(p.dx-1,p.dy+3)
            ..lineTo(p.dx+4,p.dy-3),line(colors.onPrimary,1.7));}
        }
        break;
      case 'auto-analysis':
        // One picture stays visible while the editor is locked for analysis.
        final r=portrait(size,fraction:.85);
        frame(c,r);
        final outline=rounded(r.inflate(5),8);
        c.drawRRect(outline,line(colors.outlineVariant,2));
        final trace=Path()..moveTo(outline.left+8,outline.top)
          ..lineTo(outline.right-8,outline.top)..quadraticBezierTo(outline.right,outline.top,outline.right,outline.top+8)
          ..lineTo(outline.right,outline.center.dy);
        c.drawPath(trace,line(colors.primary,3));
        final badge=Rect.fromCenter(center:Offset(r.center.dx,r.bottom-14),width:r.width*.7,height:18);
        c.drawRRect(rounded(badge,8),fill(colors.surface));
        c.drawRRect(rounded(badge.deflate(5),4),fill(colors.outlineVariant));
        c.drawRRect(rounded(Rect.fromLTWH(badge.left+5,badge.top+5,(badge.width-10)*.65,badge.height-10),4),fill(colors.primary));
        break;
      case 'auto-ranking':
        // Three ranked renditions of the same scene, with a checked winner.
        plate(c,bounds);
        final r=bounds.deflate(7),h=(r.height-8)/3;
        for(int i=0;i<3;i++){
          final row=Rect.fromLTWH(r.left,r.top+i*(h+4),r.width,h);
          c.drawRRect(rounded(row,5),fill(i==0?colors.primaryContainer:colors.surface));
          c.drawRRect(rounded(row,5),line(i==0?colors.primary:colors.outlineVariant));
          art(c,Rect.fromLTWH(row.left+4,row.top+4,h*.75-6,h-8),variant:i);
          final x=row.left+h*.75+4;
          c.drawRRect(rounded(Rect.fromLTWH(x,row.top+9,(row.right-x-7)*(1-i*.20),5),2),fill(colors.primary));
          c.drawRRect(rounded(Rect.fromLTWH(x,row.top+20,(row.right-x-7)*.63,4),2),fill(colors.outlineVariant));
          if(i==0){
            final q=Offset(row.right-13,row.bottom-10);
            c.drawCircle(q,6,fill(colors.primary));
            c.drawPath(Path()..moveTo(q.dx-3,q.dy)..lineTo(q.dx-1,q.dy+2)..lineTo(q.dx+3,q.dy-3),line(colors.onPrimary,1.5));
          }
        }
        break;
      case 'auto-inspect':
      case 'auto-refine':
      case 'auto-feedback':
        plate(c,bounds);
        final r=bounds.deflate(8);
        void dash(double y,double l,double right,{Color? ink,double weight=2}){
          c.drawLine(Offset(l,y),Offset(right,y),line(ink??colors.outline,weight));
        }
        if(kind=='auto-inspect'){
          // One large preview, outlined inspection regions, reference
          // selector/hold control, and alternative thumbnails.
          final photo=Rect.fromLTWH(r.left+14,r.top+2,r.width-28,r.height*.58);
          frame(c,photo);
          for(final p in [Offset(photo.left+photo.width*.33,photo.top+photo.height*.40),
              Offset(photo.left+photo.width*.68,photo.top+photo.height*.72)]){
            c.drawCircle(p,9,line(Colors.white,2.5));
            c.drawCircle(p,4,line(colors.primary,1.7));
          }
          final eye=Offset(r.left+15,photo.bottom+13);
          c.drawPath(Path()..moveTo(eye.dx-8,eye.dy)..quadraticBezierTo(eye.dx,eye.dy-10,eye.dx+8,eye.dy)
            ..quadraticBezierTo(eye.dx,eye.dy+10,eye.dx-8,eye.dy)..close(),line(colors.primary,1.6));
          c.drawCircle(eye,2.7,fill(colors.primary));
          final reference=Rect.fromLTWH(r.left+28,photo.bottom+5,r.width-28,17);
          c.drawRRect(rounded(reference,7),fill(colors.surface));
          dash(reference.center.dy,reference.left+7,reference.right-15);
          c.drawPath(Path()..moveTo(reference.right-10,reference.center.dy-2)..lineTo(reference.right-6,reference.center.dy+2)
            ..lineTo(reference.right-2,reference.center.dy-2),line(colors.primary,1.4));
          final w=(r.width-6)/3,h=r.bottom-photo.bottom-30;
          for(int i=0;i<3;i++){
            final t=Rect.fromLTWH(r.left+i*(w+3),photo.bottom+30,w,h);
            art(c,t.deflate(2),variant:i);
            c.drawRRect(rounded(t),line(i==1?colors.primary:colors.outlineVariant,i==1?2:1));
          }
        }else if(kind=='auto-refine'){
          // A selected variant, three recipe dropdowns and refined
          // previews. Illustrative controls, not a promise of colours.
          final p=Rect.fromLTWH(r.left+24,r.top,r.width-48,48);
          frame(c,p);
          for(int i=0;i<3;i++){
            final y=r.top+57+i*20;
            final field=Rect.fromLTWH(r.left+4,y,r.width-8,17);
            c.drawRRect(rounded(field,5),fill(i==1?colors.primaryContainer:colors.surface));
            c.drawRRect(rounded(field,5),line(colors.outlineVariant));
            c.drawCircle(Offset(field.left+9,field.center.dy),3.5,fill(colors.primary));
            dash(field.center.dy,field.left+18,field.right-20);
            c.drawPath(Path()..moveTo(field.right-13,field.center.dy-2)..lineTo(field.right-8,field.center.dy+3)
              ..lineTo(field.right-3,field.center.dy-2),line(colors.primary,1.5));
          }
          final w=(r.width-6)/3;
          for(int i=0;i<3;i++){
            final t=Rect.fromLTWH(r.left+i*(w+3),r.bottom-31,w,31);
            art(c,t.deflate(2),variant:i);
            c.drawRRect(rounded(t),line(i==1?colors.primary:colors.outlineVariant,i==1?2:1));
          }
        }else{
          // A real frame is judged first, then the Sent record is rated.
          final frameRect=Rect.fromLTWH(r.left+9,r.top+3,r.width*.56,r.height*.51);
          frame(c,frameRect,variant:2);
          final phone=Rect.fromLTWH(r.right-42,r.top+22,39,66);
          c.drawRRect(rounded(phone,6),fill(colors.onSurface));
          c.drawRRect(rounded(phone.deflate(3),4),fill(colors.surface));
          art(c,phone.deflate(8),variant:2);
          final sheet=Rect.fromLTWH(r.left,r.top+r.height*.64,r.width,r.height*.36);
          c.drawRRect(rounded(sheet,7),fill(colors.surface));c.drawRRect(rounded(sheet,7),line(colors.outlineVariant));
          for(int i=0;i<3;i++){
            final y=sheet.top+10+i*15;
            final mark=Offset(sheet.left+12,y);
            c.drawCircle(mark,4,line(colors.primary,1.4));
            if(i==0)c.drawCircle(mark,2,fill(colors.primary));
            dash(y,sheet.left+24,sheet.right-9-i*5);
          }
        }
        break;
      case 'auto-learning':
        // A deliberate selection feeds a small change to local score weights.
        plate(c,bounds);
        final r=bounds.deflate(8);
        final selected=Rect.fromCenter(center:Offset(r.center.dx,r.top+r.height*.19),width:r.width*.55,height:r.height*.34);
        frame(c,selected,variant:1);
        c.drawRRect(rounded(selected.inflate(3),5),line(colors.primary,2));
        final mid=Offset(r.center.dx,r.center.dy-3);
        c.drawLine(mid-const Offset(0,8),mid+const Offset(0,8),line(colors.primary,2));
        c.drawPath(Path()..moveTo(mid.dx-4,mid.dy+3)..lineTo(mid.dx,mid.dy+8)..lineTo(mid.dx+4,mid.dy+3),line(colors.primary,2));
        for(int i=0;i<3;i++){
          final y=r.top+r.height*(.65+i*.12);
          c.drawLine(Offset(r.left+9,y),Offset(r.right-9,y),line(colors.outlineVariant,3));
          final old=Offset(r.left+r.width*(.38+i*.13),y);
          final next=old+Offset(i.isEven?8:-6,0);
          c.drawCircle(old,4,line(colors.outline,1.5));
          c.drawCircle(next,4,fill(colors.primary));
        }
        break;
      case 'incoming-share':
        // A source thumbnail, Android sharing symbol, then the same photo
        // in the editor; not a second photo picker or an outgoing transfer.
        plate(c,bounds);
        final r=bounds.deflate(8),thumb=Rect.fromCenter(center:Offset(r.center.dx,r.top+r.height*.15),
          width:r.width*.54,height:r.height*.27);
        art(c,thumb);c.drawRRect(rounded(thumb,3),line(colors.outlineVariant));
        final centre=Offset(r.center.dx,r.center.dy);
        final a=centre+const Offset(-17,0),b=centre+const Offset(13,-11),d=centre+const Offset(13,11);
        c.drawLine(a,b,line(colors.primary,2));c.drawLine(a,d,line(colors.primary,2));
        for(final point in [a,b,d])c.drawCircle(point,4,fill(colors.primary));
        final phone=Rect.fromCenter(center:Offset(r.center.dx,r.bottom-r.height*.18),
          width:r.width*.68,height:r.height*.32);
        plate(c,phone);art(c,phone.deflate(5));
        break;
      case 'batch-export':
        // Individual photos keep their own framing; an archive contains
        // multiple PNGs rather than a combined collage.
        plate(c,bounds);
        final r=bounds.deflate(8),w=(r.width-8)/3,h=r.height*.34;
        for(int i=0;i<3;i++){
          final image=Rect.fromLTWH(r.left+i*(w+4),r.top,w,h);
          art(c,image,variant:i);c.drawRRect(rounded(image,2),line(colors.outlineVariant));
        }
        final middle=Offset(r.center.dx,r.center.dy-2);
        c.drawLine(middle-const Offset(0,9),middle+const Offset(0,7),line(colors.primary,2));
        c.drawLine(middle+const Offset(-4,3),middle+const Offset(0,7),line(colors.primary,2));
        c.drawLine(middle+const Offset(4,3),middle+const Offset(0,7),line(colors.primary,2));
        final archive=Rect.fromCenter(center:Offset(r.center.dx,r.bottom-r.height*.18),
          width:r.width*.65,height:r.height*.34);
        c.drawRRect(rounded(archive,6),fill(colors.primaryContainer));
        c.drawRRect(rounded(archive,6),line(colors.primary));
        for(int i=0;i<5;i++)c.drawRect(Rect.fromLTWH(archive.center.dx+(i.isEven?-5:0),
          archive.top+5+i*4,5,3),fill(colors.onPrimaryContainer));
        c.drawRRect(rounded(Rect.fromCenter(center:Offset(archive.center.dx,archive.bottom-8),width:9,height:11),3),
          line(colors.onPrimaryContainer,2));
        break;
      case 'ideal-softening':
        // Show the same illustrative source edge, first crisp, then gently
        // blended before pigment selection. No simulated ink output is implied.
        plate(c,bounds);
        final area=bounds.deflate(8),h=area.height*.39;
        final before=Rect.fromLTWH(area.left,area.top,area.width,h);
        final after=Rect.fromLTWH(area.left,area.bottom-h,area.width,h);
        const ink=Color(0xff465d7d),cream=Color(0xffffd8bd);
        for(final (r,softened) in [(before,false),(after,true)]){
          c.save();c.clipRRect(rounded(r,5));
          c.drawRect(r,Paint()..shader=LinearGradient(colors:[ink,ink,cream,cream],
            stops:softened?const [0,.39,.61,1]:const [0,.5,.5,1]).createShader(r));
          c.restore();
          c.drawRRect(rounded(r,5),line(colors.outlineVariant,1));
        }
        final mid=Offset(area.center.dx,(before.bottom+after.top)/2);
        c.drawLine(mid-const Offset(0,8),mid+const Offset(0,8),line(colors.primary,2));
        c.drawLine(mid+const Offset(-4,3),mid+const Offset(0,8),line(colors.primary,2));
        c.drawLine(mid+const Offset(4,3),mid+const Offset(0,8),line(colors.primary,2));
        break;
      case 'inks':
        plate(c,bounds);final area=bounds.deflate(5);
        final cols=2,w=area.width/cols,h=area.height/3;
        for(int i=0;i<pigments.length;i++){
          final rect=Rect.fromLTWH(area.left+(i%cols)*w+2,area.top+(i~/cols)*h+2,w-4,h-4);
          c.drawRRect(rounded(rect,3),fill(pigments[i]));c.drawRRect(rounded(rect,3),line(colors.outlineVariant,1));
        }
        break;
      case 'palette':
        final r=bounds.deflate(2),left=Rect.fromLTWH(r.left,r.top,r.width*.43,r.height);
        art(c,left,variant:2);
        final right=Rect.fromLTRB(r.left+r.width*.55,r.top,r.right,r.bottom);
        for(int y=0;y<12;y++)for(int x=0;x<6;x++){
          final w=right.width/6,h=right.height/12;
          c.drawRect(Rect.fromLTWH(right.left+x*w,right.top+y*h,w+.2,h+.2),
            fill(pigments[y<4?(x+y)%2==0?5:1:y<8?(x+y)%3==0?3:4:(x+y)%2==0?0:4]));
        }
        c.drawLine(Offset(left.right+2,r.center.dy),Offset(right.left-2,r.center.dy),line(colors.primary,2));break;
      case 'chart-measured':
        chart(c,portrait(size,fraction:.94),rows:10,measured:true);break;
      case 'chart':case 'camera':
        final r=portrait(size,fraction:kind=='camera' ? .72 : .94);chart(c,r);
        if(kind=='camera'){
          final outer=r.inflate(6),p=line(colors.primary,2.5);
          for(final corner in [outer.topLeft,outer.topRight,outer.bottomLeft,outer.bottomRight]){
            final dx=corner.dx<outer.center.dx?10.0:-10.0,dy=corner.dy<outer.center.dy?10.0:-10.0;
            c.drawLine(corner,corner+Offset(dx,0),p);c.drawLine(corner,corner+Offset(0,dy),p);
          }
        }
        break;
      case 'tap':case 'transfer':
        final h=math.min(bounds.height*.86,bounds.width*1.02),w=h*.75;
        final r=Rect.fromLTWH(bounds.right-w,bounds.center.dy-h/2,w,h);
        frame(c,r);
        final ph=math.min(h*.64,bounds.width*.55),pw=ph*.56;
        final phone=Rect.fromLTWH(bounds.left,kind=='tap'?r.top+5:r.center.dy-ph/2,pw,ph);
        c.drawRRect(rounded(phone,5),fill(colors.onSurface));
        c.drawRRect(rounded(phone.deflate(3),3),fill(colors.surfaceContainerHighest));
        c.drawCircle(Offset(phone.center.dx,phone.bottom-5),1.5,fill(colors.outline));
        if(kind=='tap'){
          final point=Offset(r.left+4,r.top+4);
          for(int i=1;i<=3;i++)c.drawCircle(point,3.0+i*3,line(colors.primary.withOpacity(.7),1.2));
        }else{
          c.drawRRect(rounded(r.inflate(3),4),line(colors.primary,3));
          final y=r.center.dy;
          c.drawLine(Offset(phone.right+1,y),Offset(r.left-2,y),line(colors.primary,2));
          if(r.left-phone.right>7){
            c.drawLine(Offset(r.left-7,y-4),Offset(r.left-2,y),line(colors.primary,2));
            c.drawLine(Offset(r.left-7,y+4),Offset(r.left-2,y),line(colors.primary,2));
          }
        }
        break;
      case 'page':
        final r=portrait(size);c.drawRRect(rounded(r,3),fill(const Color(0xfff6f4e9)));
        final a=r.deflate(7);
        for(int i=0;i<13;i++){
          final y=a.top+4+i*a.height/14;
          c.drawLine(Offset(a.left,y),Offset(i%5==4?a.right-8:a.right,y),line(const Color(0xff484746),i==0?2.3:1.4));
        }
        c.drawRRect(rounded(r,3),line(colors.outlineVariant));break;
    }
  }
  @override bool shouldRepaint(covariant _HelpArt old)=>old.kind!=kind||old.colors!=colors;
}
