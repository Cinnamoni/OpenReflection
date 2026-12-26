// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

// Each guide is offline, localized and uses illustrative vector examples.
const _helpGroups=<_HelpGroup>[
  _HelpGroup(_HelpText("Start here"),[
    _HelpGuide("first",_HelpText("Send your first photo"),
      _HelpText("Connect your frame and create your first picture."),Icons.photo_camera,[
        _HelpPanel(_HelpText("Choose photo"),Icons.photo_library_outlined,"icon"),
        _HelpPanel(_HelpText("Share from another app"),Icons.share_outlined,"incoming-share"),
        _HelpPanel(_HelpText("Edit and preview"),Icons.tune,"art"),
        _HelpPanel(_HelpText("Send to frame"),Icons.nfc_outlined,"icon"),
      ],[
        _HelpStep(_HelpText("Prepare the phone"),_HelpText("For a direct Skipper or Ringlet transfer, turn on Bluetooth and NFC. Grant Nearby devices permission when Android asks. OpenReflection works with the 13.3-inch Skipper; Ringlet is experimental. Other hands the prepared PNG to another app and does not use direct NFC or Bluetooth transfer.")),
        _HelpStep(_HelpText("Choose the hardware"),_HelpText("On first launch choose your frame model. You can change it in Settings › Frame & transfer › Frame hardware. Tap the globe-shaped Language icon on Home and choose your language. The current choice is marked.")),
        _HelpStep(_HelpText("Open a picture"),_HelpText("Tap Choose photo and select an image using Android’s picker. Use Fit for the whole picture or Fill to cover the frame. Your original photo stays unchanged. If the picker is cancelled, you can choose another photo later. If a photo fails to open, tap Retry or Cancel.")),
        _HelpStep(_HelpText("Share from another app"),_HelpText("In another Android app, share a photo and choose OpenReflection. If Choose your frame appears, pick a frame and tap Continue. The shared photo opens in the current editor without a second picker. Retry reuses the shared photo when offered. Share 2–12 photos at once to open the collage editor.")),
        _HelpStep(_HelpText("Send it"),_HelpText("Tap Auto if you want a suggestion, or keep the starting look. Tap Done or the checkmark, then Send; follow the NFC prompt and wait until the frame has refreshed. With Other selected, tap Share image and choose the app that handles your device.")),
      ],_HelpText("Direct frame sending needs no separate colour table, internet connection or camera calibration. If you choose Other, the receiving app may have its own requirements."),warning:false),
    _HelpGuide("home",_HelpText("Find your way around Home"),
      _HelpText("Create, continue editing and browse your library."),Icons.home_outlined,[
        _HelpPanel(_HelpText("Create"),Icons.add_photo_alternate_outlined,"icon"),
        _HelpPanel(_HelpText("Recent projects"),Icons.history_outlined,"gallery"),
        _HelpPanel(_HelpText("Favourites and sent"),Icons.favorite_border,"gallery"),
      ],[
        _HelpStep(_HelpText("Start something new"),_HelpText("Choose photo opens a single image. Create collage combines several photos. Frame hardware and preferences are in the gear-shaped Settings button.")),
        _HelpStep(_HelpText("Return to a project"),_HelpText("Recent shows editable working copies. Tap the artwork or Continue editing to resume. The small options menu provides project actions; Manage opens the searchable project library.")),
        _HelpStep(_HelpText("Switch library tabs"),_HelpText("Favourites shows saved frame-ready photos; Sent shows completed transfers if local copies are enabled. View all opens the full collection. Swipe the horizontal galleries or use the arrows if shown.")),
        _HelpStep(_HelpText("Navigate back safely"),_HelpText("The Home icon in the editor saves the working copy before leaving. A back arrow returns from Settings or a detailed view.")),
      ],_HelpText("Recent is for editable projects; saved photos are ready-made outputs. They are different collections."),warning:false),
    _HelpGuide("frame",_HelpText("Fit, Fill and framing"),
      _HelpText("Crop, rotate, flip and adjust the picture without changing the original."),Icons.crop,[
        _HelpPanel(_HelpText("Fit: whole image"),Icons.fit_screen_outlined,"fit"),
        _HelpPanel(_HelpText("Fill: frame covered"),Icons.crop_free,"fill"),
      ],[
        _HelpStep(_HelpText("Fit or Fill"),_HelpText("In Frame, Fit keeps the complete image and may leave margins. Fill covers the display but can crop the edges.")),
        _HelpStep(_HelpText("Move and zoom"),_HelpText("In Frame, pinch to zoom and drag to position the picture. Use the rotate and flip controls to correct orientation. The editor keeps the crop in the project.")),
        _HelpStep(_HelpText("Borders and resizing"),_HelpText("Frame options include a border and the Lanczos3 resize setting. Start with the default; add a border for breathing room or remove it for full-bleed artwork.")),
        _HelpStep(_HelpText("See more artwork"),_HelpText("Drag the drawer handle down to collapse controls or up to show more. In other editing sections, zooming inspects detail rather than changing the crop.")),
      ],_HelpText("Illustration: Fit preserves every edge; Fill sacrifices edges to use the whole frame."),warning:false),
    _HelpGuide("transfer",_HelpText("Send and refresh the frame"),
      _HelpText("Understand NFC, Bluetooth, progress and when to send again."),Icons.nfc_outlined,[
        _HelpPanel(_HelpText("Tap NFC corner"),Icons.nfc_outlined,"tap"),
        _HelpPanel(_HelpText("Bluetooth sends image"),Icons.bluetooth,"transfer"),
        _HelpPanel(_HelpText("Wait for refresh"),Icons.check_circle_outline,"art"),
        _HelpPanel(_HelpText("Share PNG instead"),Icons.share_outlined,"icon"),
        _HelpPanel(_HelpText("Add to Favorites"),Icons.favorite_border,"transfer-keep"),
      ],[
        _HelpStep(_HelpText("Start sending"),_HelpText("Use Done/checkmark to go to the send screen. Settings opens editing preferences; Send starts the workflow. The Share button opens Android’s share sheet with the prepared PNG. Tools › Send is a shortcut from the editor. If Confirm before sending is on, confirm Send to frame.")),
        _HelpStep(_HelpText("NFC finds the frame"),_HelpText("Wait for the tap prompt. Hold the back of the phone against the NFC corner of the frame. Move away from the corner when the app tells you to, but remain nearby.")),
        _HelpStep(_HelpText("Bluetooth transfers data"),_HelpText("Do not repeatedly tap while the frame is connecting or receiving. The animated light follows estimated transfer time; the percentage is based on confirmed data. Stop cancels the current transfer; Retry starts another attempt.")),
        _HelpStep(_HelpText("Wait for the physical display"),_HelpText("When the app reports that the frame is refreshing, the data has been accepted, but the physical ink still needs time. Wait for the refresh before sending again. Every new direct frame send needs a new NFC tap.")),
        _HelpStep(_HelpText("Share to another device app"),_HelpText("With Skipper or Ringlet selected, tap Share in the review toolbar instead of Send. With Other selected, Share image is the primary button. Android lets you choose another app and hands it the prepared 1200 × 1600 PNG. That app controls its own transfer; sharing is not added to Sent, and OpenReflection cannot confirm that device received it.")),
        _HelpStep(_HelpText("Save as Profile"),_HelpText("After a successful send from the editor, Add to Favorites saves the frame-ready image and protects its linked editable project. Save as Profile stores the look, not the photo, crop or local masks. Select the named look later or set it as Default profile.")),
      ],_HelpText("The phone preview and progress graphics are not a guarantee that the physical panel has finished refreshing."),warning:false),
  ]),
  _HelpGroup(_HelpText("Edit your picture"),[
    _HelpGuide("auto",_HelpText("Auto: choose a good result"),
      _HelpText("Let the app compare several settings; decide which result you like."),Icons.auto_awesome_outlined,[
        _HelpPanel(_HelpText("Let Auto analyse"),Icons.auto_awesome_outlined,"auto-analysis"),
        _HelpPanel(_HelpText("Compare alternatives"),Icons.compare_outlined,"auto-ranking"),
        _HelpPanel(_HelpText("Learn from my choices"),Icons.tune,"auto-learning"),
      ],[
        _HelpStep(_HelpText("Let Auto analyse"),_HelpText("Open a photo and tap Auto. Editing is locked while Auto analyses and verifies candidates. Tap Cancel Auto during analysis to stop.")),
        _HelpStep(_HelpText("Compare alternatives"),_HelpText("When the best preview is ready, Auto suggestions opens automatically in score order. Tap Apply to choose a candidate, or Compare any two to inspect two previews. Scores are estimates, not physical measurements.")),
        _HelpStep(_HelpText("Tell Auto what matters"),_HelpText("Tools › Auto preferences lets you choose an optimisation preference and Fast, Balanced or Thorough search depth. Thorough checks more options; Fast takes less time.")),
        _HelpStep(_HelpText("Keep settings you like"),_HelpText("Use the locks in Auto preferences for framing, colour table, dithering/profile, brightness or saturation. Framing is normally locked. Unlock only the settings you want Auto to change.")),
        _HelpStep(_HelpText("Learn from my choices"),_HelpText("In Tools › Auto preferences, optionally enable Learn from my choices. Auto selections adjust future scores by up to 3 points on this device only. Turn it off to stop learning, or use Reset learned preferences to clear what Auto learned. Tap Save preferences and wait for saving to finish.")),
      ],_HelpText("If the best score looks worse to your eyes, choose a different candidate. Art style and viewing distance change what looks best."),warning:false),
    _HelpGuide("profiles",_HelpText("Profiles and colour styles"),
      _HelpText("A profile is a starting recipe, not a permanent edit."),Icons.collections_bookmark_outlined,[
        _HelpPanel(_HelpText("Balanced"),Icons.balance,"art"),
        _HelpPanel(_HelpText("Illustration"),Icons.palette_outlined,"bright"),
        _HelpPanel(_HelpText("Portrait / landscape"),Icons.landscape_outlined,"soft"),
      ],[
        _HelpStep(_HelpText("Choose a profile"),_HelpText("Open Profile in Quick Edit or Looks in Pro Edit. A profile combines existing settings for a type of image. Skipper Balanced is a good general starting point; try Skipper Illustration for drawn art, Portrait for people or Landscape for scenery.")),
        _HelpStep(_HelpText("Explore the picker"),_HelpText("Tap the profile choice or its options button. The options panel contains Profile, Color table and Dithering tabs, with common adjustments. Browse the full catalogue using search or categories; hold thumbnails for descriptions.")),
        _HelpStep(_HelpText("Try difficult scenes"),_HelpText("Skipper Balanced automatically adapts to cool night scenes, dark cyan and magenta, soft spotlights, warm lamplight and muted sage-green portraits. Skipper Textured helps with broad flat colours; Neon and Pastel Balanced help with difficult hues. No profile adds physical inks.")),
        _HelpStep(_HelpText("Set the default"),_HelpText("New photos start with Skipper Balanced unless you choose another Default profile in Settings › Editor & rendering. Tools › Reset restores the complete Skipper Balanced recipe and initial framing. Saved projects keep their own settings; Undo or History can recover an earlier edit.")),
      ],_HelpText("Start with Balanced and change one ingredient at a time before comparing. The visual examples illustrate style, not panel measurements."),warning:false),
    _HelpGuide("colours",_HelpText("Colour tables explained"),
      _HelpText("Understand the six inks and how colour mapping affects pictures."),Icons.palette_outlined,[
        _HelpPanel(_HelpText("Six physical inks"),Icons.palette_outlined,"inks"),
        _HelpPanel(_HelpText("Map source colours"),Icons.compare_arrows,"palette"),
      ],[
        _HelpStep(_HelpText("What a colour table does"),_HelpText("The frame uses black, white, red, yellow, green and blue pigments. A colour table maps the photo to colours the panel can approximate. It is different from the profile recipe and the dot pattern.")),
        _HelpStep(_HelpText("Choose a base"),_HelpText("In Colours or Color table, Skipper Calibrated is the independent built-in calibration. My Calibration uses your measured frame; Imported LUT uses a compatible file. Uncalibrated bypasses colour calibration.")),
        _HelpStep(_HelpText("Skin, blush and pinks"),_HelpText("The built-in Skipper calibration softens excessive red in skin, helps pink petals stay rose-coloured and adjusts warm cream and crimson shades without a separate texture pass. Profiles using Skipper share this correction automatically. Imported LUT and My Calibration remain separate. The six-ink panel still cannot reproduce every vivid pink or red.")),
        _HelpStep(_HelpText("Choose a creative style"),_HelpText("Try Warm Portrait for faces, Natural Vivid for nature, Illustration Vivid for bold art, Soft Pastel for gentle tones, Adaptive Blend for mixed scenes or Night Lift for dark scenes. By default, creative tables use My Calibration if available, otherwise Skipper. Choose their base in Settings › Colour tables.")),
        _HelpStep(_HelpText("Adjust and compare"),_HelpText("Table brightness adjusts the selected table’s midtones; start at 0%. Saturation is separate. In Color options, Compare colours tests two tables with the same image and dithering; apply only the one you prefer.")),
      ],_HelpText("No table creates a seventh ink or a backlight. Cyan, purple and other intermediate colours are approximated with nearby dots."),warning:false),
    _HelpGuide("dither",_HelpText("Dithering and smooth gradients"),
      _HelpText("Why dots produce more apparent colours, and which pattern to try."),Icons.grain_outlined,[
        _HelpPanel(_HelpText("Nearest ink"),Icons.square_outlined,"solid"),
        _HelpPanel(_HelpText("Ordered screen"),Icons.grid_on,"ordered"),
        _HelpPanel(_HelpText("Diffused dots"),Icons.grain_outlined,"diffused"),
        _HelpPanel(_HelpText("Ideal softening"),Icons.blur_on,"ideal-softening"),
      ],[
        _HelpStep(_HelpText("What dithering means"),_HelpText("Dithering places small dots of the available inks next to one another, so your eye sees additional colours at a distance. The diagrams are illustrative, not actual output from the named algorithms.")),
        _HelpStep(_HelpText("Try a finish"),_HelpText("In Dithering, select Automatic for the profile’s method. Try Regional Diffusion for outlines, Adaptive Screen for smooth fills, Gradient Diffusion or Jarvis–Judice–Ninke for broad gradients, or Hybrid Diffusion with Skipper Balanced.")),
        _HelpStep(_HelpText("Control the dot strength"),_HelpText("The Strength slider changes how much dithering is applied. Lower it if visible grain is distracting, but check for bands or lost detail. Nearest Ink uses solid pigments. Calibrated Floyd–Steinberg uses a fixed full-strength recipe without edge damping or sharpening.")),
        _HelpStep(_HelpText("Only use special controls when needed"),_HelpText("The Dithering options show controls supported by the chosen method: Shadow cutoff, Softness, Smoothing, Pattern size, Edge damping and Sharpening. Other patterns and Experimental methods are opt-in. Try one, compare, and return to Automatic if unsure.")),
        _HelpStep(_HelpText("Ideal softening"),_HelpText("Choose the Skipper Ideal profile, then open Image finish (Dither in Pro Edit) and its options. Ideal softening appears with the Ideal colour table, Hybrid Diffusion and PC-98 off. Start at 20% and check fine outlines; 0% leaves the original render unchanged. Softening blends source colours before dithering, not after.")),
      ],_HelpText("Inspect the image at its normal viewing distance as well as zoomed in. Small dots can blend beautifully on the actual frame."),warning:false),
    _HelpGuide("adjust",_HelpText("Brightness, contrast and detail"),
      _HelpText("Make small adjustments without over-processing artwork."),Icons.tune,[
        _HelpPanel(_HelpText("Darker"),Icons.brightness_low,"dark"),
        _HelpPanel(_HelpText("Normal"),Icons.brightness_medium,"art"),
        _HelpPanel(_HelpText("Brighter"),Icons.brightness_high,"bright"),
        _HelpPanel(_HelpText("Enter value"),Icons.pin_outlined,"precision-number"),
      ],[
        _HelpStep(_HelpText("Start with basic adjustments"),_HelpText("In Adjust, choose Brightness to move overall tones, Contrast to separate lights and shadows, and Saturation to change colour intensity. Make small changes and wait for the final preview.")),
        _HelpStep(_HelpText("Recover detail carefully"),_HelpText("Raise brightness slightly for crushed shadows; lower contrast if dark details disappear. If an image looks washed out, try a little more contrast or a different table before increasing saturation.")),
        _HelpStep(_HelpText("Sharpen only as needed"),_HelpText("Sharpness accentuates fine edges, Adaptive sharpening focuses on local edges, and Clarity changes local contrast. Use modest amounts on line art; too much creates halos or noise. The method’s Sharpening switch can bypass sharpening.")),
        _HelpStep(_HelpText("Enter a precise value"),_HelpText("Tap the slider number (Enter value). Type a whole number within the displayed range, using your keyboard’s usual digits, including Arabic, Hindi or full-width digits. Tap Apply. Fractions and values outside the range are not accepted.")),
        _HelpStep(_HelpText("Reset and undo"),_HelpText("Double-tap the slider number to restore the default where supported. Use Undo/Redo or Reset section to compare with the starting point.")),
      ],_HelpText("The phone’s screen is luminous; the frame is reflective. Judge correction with the E Ink preview and an occasional real transfer."),warning:false),
    _HelpGuide("compare",_HelpText("Preview, compare and history"),
      _HelpText("Inspect your image, compare alternatives and recover previous edits."),Icons.compare_outlined,[
        _HelpPanel(_HelpText("Original / edit"),Icons.visibility_outlined,"compare-original"),
        _HelpPanel(_HelpText("Pin A then compare B"),Icons.compare_outlined,"compare-left-right"),
        _HelpPanel(_HelpText("Compare above and below"),Icons.horizontal_split,"compare-top-bottom"),
      ],[
        _HelpStep(_HelpText("Use the preview"),_HelpText("E Ink preview shows an estimate of the reflective panel, not a different transfer recipe. The eye/original control and full-screen icon let you check the image without editor chrome.")),
        _HelpStep(_HelpText("Zoom and inspect detail"),_HelpText("Outside Frame, pinch to inspect pixels or double-tap to change inspection zoom. Use the loupe magnification menu for 2×, 4× or 8× and hold the preview. Release to return.")),
        _HelpStep(_HelpText("Compare two versions"),_HelpText("Tap Pin A before changing a setting, then compare the pinned and current preview by dragging the split divider or opening A/B. Clear A removes the reference. Compare colours is a dedicated two-table comparison.")),
        _HelpStep(_HelpText("Choose the divider direction"),_HelpText("In the full A/B screen, Compare colours or Auto’s Compare any two, tap A ↕ B for top-and-bottom comparison or A | B to return to left and right. Drag the divider or pinch to inspect; Reset zoom returns to fit. Auto and colour comparisons keep your inspected area and divider if a preview needs retrying.")),
        _HelpStep(_HelpText("Undo or recover an earlier edit"),_HelpText("Use Undo and Redo for individual changes. Tools › History lets you inspect earlier versions, restore one, or continue a new project from it. None of this changes the original gallery photo.")),
      ],_HelpText("The A/B split is a preview aid; only the active edit is sent to the frame."),warning:false),
    _HelpGuide("pro",_HelpText("Quick Edit and advanced tools"),
      _HelpText("Use the simple workflow first; unlock more controls when you need them."),Icons.build_outlined,[
        _HelpPanel(_HelpText("Quick Edit"),Icons.tune,"icon"),
        _HelpPanel(_HelpText("Pro Edit"),Icons.settings_suggest_outlined,"icon"),
        _HelpPanel(_HelpText("Compare / Lab"),Icons.grid_view_outlined,"gallery"),
      ],[
        _HelpStep(_HelpText("Switch modes"),_HelpText("Tools › Edit mode switches Quick Edit and Pro Edit without changing your picture. Quick Edit exposes common controls. Pro Edit adds filters, textures, Mixer, Selective, extra tone and colour controls.")),
        _HelpStep(_HelpText("Experiment with colour locally"),_HelpText("Mixer lets you tune hue ranges. Selective applies local adjustments to a region rather than the whole picture. Filter and Texture add stylised treatment; Texture mix controls strength. Reset if a test is too strong.")),
        _HelpStep(_HelpText("Compare and simulate"),_HelpText("Tools › Lab offers four versions of the picture for side-by-side comparison. Simulation helps judge appearance. Live audition in the options panel lets you try settings before applying them.")),
        _HelpStep(_HelpText("Use specialist tools when needed"),_HelpText("Settings › Editor & rendering › Advanced adjustments makes legacy tools and some diagnostics available. Six-way test sheet compares settings on the actual frame. Shadow inspection appears for eligible Regional Diffusion settings; its overlays explain the method, not changes to the picture.")),
      ],_HelpText("You can ignore all advanced and legacy tools for everyday photos. Start with Auto or a profile."),warning:false),
    _HelpGuide("patterns",_HelpText("Pattern controls and experimental finishes"),
      _HelpText("Choose a pattern that matches the texture of your image."),Icons.grid_on,[
        _HelpPanel(_HelpText("Dispersed diffusion"),Icons.grain_outlined,"diffused"),
        _HelpPanel(_HelpText("Ordered screen"),Icons.grid_on,"ordered"),
        _HelpPanel(_HelpText("Solid regions"),Icons.square_outlined,"solid"),
      ],[
        _HelpStep(_HelpText("Start with the familiar families"),_HelpText("Error diffusion spreads colour error into neighbouring pixels. Ordered screens use repeating rules such as Bayer. Artistic finishes deliberately add visible motifs: dots, halftone, fingerprint ridges, mosaic or other patterns. Browse the Dithering catalogue by category.")),
        _HelpStep(_HelpText("Strength and pattern scale"),_HelpText("Strength controls dot mixing. Pattern size changes spacing for compatible artistic methods. In Pro Edit, some methods expose Smart strength or PC-98 with Pixel size for a retro block appearance. Disabled controls do not apply to the current method.")),
        _HelpStep(_HelpText("Protect edges and shadows"),_HelpText("Edge damping and Sharpening can be toggled for compatible methods. Regional Diffusion uses Shadow cutoff to bypass them below the selected brightness. Softness is available for Silk or Gradient Diffusion; Kuwahara + Jarvis has a separate Smoothing control. Compare halos, fine lines and dark specks.")),
        _HelpStep(_HelpText("Try experimental methods deliberately"),_HelpText("The Experimental collection includes methods such as Riemersma, Heckbert, Burkes, Sierra-2, Arithmetic ADD/XOR, Interleaved Gradient Noise, Dot Diffusion, Direct Search and TPDF. These are optional experiments, not guaranteed improvements or automatic defaults.")),
      ],_HelpText("Change a single setting, pin the result, and compare at a realistic distance. A pleasing pattern depends on the image."),warning:false),
    _HelpGuide("local",_HelpText("Colour mixer and local adjustments"),
      _HelpText("Refine one colour or part of an image in Pro Edit."),Icons.brush_outlined,[
        _HelpPanel(_HelpText("Mixer"),Icons.color_lens_outlined,"local-mixer"),
        _HelpPanel(_HelpText("Selective"),Icons.brush_outlined,"local-masks"),
      ],[
        _HelpStep(_HelpText("Find the extra tools"),_HelpText("Switch to Pro Edit in Tools. Open Color table options to find Mixer; open Adjust options to find Selective. Exposure, S-curve, Lab range and Text protection are additional adjustments for experienced users. OLED lift is another option for dark artwork.")),
        _HelpStep(_HelpText("Use the colour mixer"),_HelpText("The mixer isolates hue ranges, so you can tune a particular colour without changing every other hue. Pick a range from the preview or selector, make a small change and inspect nearby colours. Apply commits the changes; leaving without applying discards the temporary experiment.")),
        _HelpStep(_HelpText("Paint or draw a local mask"),_HelpText("Selective offers Brush, Linear and Radial tools. Brush paints a soft region; with Linear or Radial, drag from full effect toward zero. Switching tools clears the current mask. Choose brightness, contrast or saturation; radius and feather control brush size and transition softness where available.")),
        _HelpStep(_HelpText("Review and apply"),_HelpText("Clear mask if placement is wrong. Inspect the full preview rather than only the selected region. Tap Apply to return to the editor with the adjustment; Undo returns to the earlier edit.")),
      ],_HelpText("Local changes can make a face or shadow easier to see without lifting the whole picture. Keep the effect subtle."),warning:false),
    _HelpGuide("lab",_HelpText("Lab, test sheets and diagnostics"),
      _HelpText("Compare render settings and learn from a real frame test."),Icons.grid_view_outlined,[
        _HelpPanel(_HelpText("Four-way Lab"),Icons.grid_view_outlined,"lab-four"),
        _HelpPanel(_HelpText("Test sheet"),Icons.grid_on,"lab-sheet"),
        _HelpPanel(_HelpText("Shadow inspection"),Icons.zoom_in_outlined,"lab-shadow"),
      ],[
        _HelpStep(_HelpText("Compare four options"),_HelpText("In Pro Edit, Tools › Lab opens panels A, B, C and D. Tap a panel to select it, then change its profile, colour or dithering. Pinch or double-tap to inspect all panels together. Use A/B/C/D applies the selected configuration.")),
        _HelpStep(_HelpText("Send a physical comparison"),_HelpText("Lab › Test sheet prepares a four-way comparison to send. Settings › Editor & rendering › Six-way test sheet is another comparison for an open photo. Look at the physical frame under normal lighting, then choose what works best.")),
        _HelpStep(_HelpText("Inspect difficult regions"),_HelpText("With Advanced adjustments enabled and an eligible Regional Diffusion colour image, open Tools › Shadow inspection. Blue marks shadow fallback, yellow marks areas just above the cutoff and green marks normal processing. Mark black/white endpoints adds red for those endpoints. The overlay is temporary and is not sent to the frame.")),
        _HelpStep(_HelpText("Use reports as clues"),_HelpText("Pro Edit with Advanced adjustments can show rendering diagnostics, including estimated colour error, pigment use and timing. These are technical indicators, not physical measurements or a verdict on artwork.")),
      ],_HelpText("Test sheets intentionally show comparisons side by side. Wait for the frame to refresh before judging."),warning:false),
  ]),
  _HelpGroup(_HelpText("Library and more"),[
    _HelpGuide("projects",_HelpText("Projects, albums and favourites"),
      _HelpText("Keep working copies organised and find older edits."),Icons.folder_open_outlined,[
        _HelpPanel(_HelpText("Recent"),Icons.history_outlined,"projects-recent"),
        _HelpPanel(_HelpText("Manage / search"),Icons.search,"projects-manage"),
        _HelpPanel(_HelpText("Favourite project"),Icons.favorite,"projects-favourite"),
        _HelpPanel(_HelpText("Library"),Icons.photo_library_outlined,"library-unified"),
        _HelpPanel(_HelpText("Actions"),Icons.check_circle_outline,"library-actions"),
        _HelpPanel(_HelpText("Recently deleted"),Icons.restore,"library-recovery"),
      ],[
        _HelpStep(_HelpText("Working copies save locally"),_HelpText("Edits are saved with their source and history so you can continue later. Home › Recent shows your newest projects; the options menu lets you rename, set an album, favourite, duplicate or delete a working copy.")),
        _HelpStep(_HelpText("Find older copies"),_HelpText("Tap Manage. Search for a title or album, filter by favourites, or choose a sort order. The initial Recent scope can show 24 projects; View all opens the remaining projects. Search and filters include older entries.")),
        _HelpStep(_HelpText("Browse large libraries"),_HelpText("In Manage, search with words from the title and album in any order. Common Latin accents are optional (cafe matches Café). Hold a shortened album name to see the full name. In Manage or View all for Favourites or Sent, scroll down to reveal Back to top in the toolbar.")),
        _HelpStep(_HelpText("Mark favourites and select items"),_HelpText("A heart marks a favourite project. Use the Favourites filter in Manage to find it. Hold a project in Manage to select for deletion, then tap other projects; the delete action asks for confirmation.")),
        _HelpStep(_HelpText("Optional automatic cleanup"),_HelpText("Settings › Photo library › Auto-delete old projects is off by default. When enabled, saving or duplicating a project can move older non-favourites to Recently deleted. Tap the trash icon in Library, select an item and Restore within seven days. Empty trash removes it permanently.")),
        _HelpStep(_HelpText("Library"),_HelpText("Tap the Library heading on Home to open the combined Recent, Favourites and Sent library. Use Sort and filter or search by photo or album. Recent › Manage and View all still open the separate collections.")),
        _HelpStep(_HelpText("Actions"),_HelpText("Tap an item for actions. Hold an item to select several, then tap Actions. Compare two to four photos, export a ZIP or set an album. Edit is available when an editable project exists.")),
      ],_HelpText("Deleting a project removes its saved edits and working copy, not your original gallery photo or previously sent image. Uninstalling or clearing app storage can erase local projects."),warning:true),
    _HelpGuide("saved",_HelpText("Saved photos: Favourites and Sent"),
      _HelpText("Find ready-to-send versions without reopening the editor."),Icons.favorite_border,[
        _HelpPanel(_HelpText("Editable project"),Icons.edit_outlined,"art"),
        _HelpPanel(_HelpText("Saved favourite"),Icons.favorite,"art"),
        _HelpPanel(_HelpText("Sent copy"),Icons.history_outlined,"art"),
        _HelpPanel(_HelpText("Export several photos"),Icons.archive_outlined,"batch-export"),
      ],[
        _HelpStep(_HelpText("Save a finished photo"),_HelpText("Use Save to Favourites when reviewing an image. A rendered favourite linked to an editable project also protects that project from automatic cleanup. Older standalone favourites remain separate.")),
        _HelpStep(_HelpText("Find sent photos"),_HelpText("Settings › Photo library › Keep sent photos keeps local copies of successful sends. Sent history limit defaults to 24; older entries move to Recently deleted when a new saved transfer exceeds the limit. Sharing via another app does not create a Sent entry.")),
        _HelpStep(_HelpText("Recognise the E Ink preview"),_HelpText("Favourites and Sent now show estimated paper colours. The thumbnail blends the pigment dots at small size to resemble normal viewing. Open it for a larger paper-colour preview and zoom to inspect details. Measured colours are used when available, but real light and your panel affect the result.")),
        _HelpStep(_HelpText("Send again or inspect"),_HelpText("Tap a saved photo to review or send it again. Direct sending still needs an NFC tap; Other instead shares through Android. The stored frame-ready image is unchanged by the preview. Deletion from the local collection does not change what is already on the frame.")),
        _HelpStep(_HelpText("Export if needed"),_HelpText("Export PNG saves the prepared image via Android’s file picker. Share hands that PNG to another app. The export and share use the actual prepared colours, not the paper simulation. To keep editable settings for reuse, save a look instead.")),
        _HelpStep(_HelpText("Export several photos"),_HelpText("Tap Done or the checkmark, then open the three-dot menu on Send photo. Choose Batch export, select up to 12 photos, then save the ZIP of PNGs. Fit or Fill is applied separately to each photo. Manual zoom, pan, rotation, flip and local masks are not copied.")),
      ],_HelpText("A linked favourite protects its working project; an unlinked saved photo is a frame-ready copy, not an editable recipe."),warning:false),
    _HelpGuide("looks",_HelpText("Save and reuse looks"),
      _HelpText("Save a combination of settings and apply it to another image."),Icons.bookmark_outline,[
        _HelpPanel(_HelpText("Current edit"),Icons.tune,"art"),
        _HelpPanel(_HelpText("Save look"),Icons.bookmark_add_outlined,"icon"),
        _HelpPanel(_HelpText("Apply to another"),Icons.photo_library_outlined,"gallery"),
      ],[
        _HelpStep(_HelpText("Save a good recipe"),_HelpText("In Profile/Looks options, open Saved looks and save the current look under a name. Settings › Saved looks also offers Save current look when a photo is open.")),
        _HelpStep(_HelpText("Apply a look"),_HelpText("Open a different photo, then select a saved look from the editor or Settings. Check the preview and adjust the new image if needed. The look controls rendering settings; it does not carry over the original photograph or its crop.")),
        _HelpStep(_HelpText("Share or keep a backup"),_HelpText("Settings › Saved looks allows Import .orlook and Export .orlook for portable settings. Give a shared style a descriptive name. Import only looks from sources you trust.")),
      ],_HelpText("A look is a reusable recipe, not a copy of a picture or camera calibration. Export looks before reinstalling the app."),warning:false),
    _HelpGuide("collage",_HelpText("Build a photo collage"),
      _HelpText("Arrange several photos and edit the combined result."),Icons.dashboard_customize_outlined,[
        _HelpPanel(_HelpText("Choose photos"),Icons.photo_library_outlined,"collage-select"),
        _HelpPanel(_HelpText("Arrange layout"),Icons.dashboard_outlined,"collage-layout"),
        _HelpPanel(_HelpText("Open in editor"),Icons.edit_outlined,"collage-editor"),
      ],[
        _HelpStep(_HelpText("Choose several pictures"),_HelpText("Tap Create collage on Home, or share 2–12 photos from another Android app to OpenReflection. The collage editor opens directly. You can add or replace pictures using the collage menu while staying within the limit.")),
        _HelpStep(_HelpText("Choose a layout and style"),_HelpText("Use Layout to choose a template. In Photo, select a picture on the preview, drag to reposition it and pinch to zoom. Spacing controls margins, gaps and corners; Paper changes the background. Swipe sideways through the controls if they do not all fit.")),
        _HelpStep(_HelpText("Open the combined image"),_HelpText("Tap Open in editor. The collage becomes one combined image at the frame’s working resolution. Choose profile, colour and dithering just as you would for a single photo.")),
        _HelpStep(_HelpText("Review and send"),_HelpText("Inspect small details and faces before sending. The combined working copy appears in Recent after editing. The originals remain separate in your phone’s gallery.")),
      ],_HelpText("Use fewer photos if faces or text need to remain readable from a distance."),warning:false),
    _HelpGuide("reading",_HelpText("Read and send book pages"),
      _HelpText("Open an EPUB, CBZ or PDF and send one page at a time."),Icons.menu_book_outlined,[
        _HelpPanel(_HelpText("Open book"),Icons.menu_book_outlined,"icon"),
        _HelpPanel(_HelpText("Choose page"),Icons.auto_stories_outlined,"page"),
        _HelpPanel(_HelpText("Send page"),Icons.nfc_outlined,"icon"),
      ],[
        _HelpStep(_HelpText("Open a file"),_HelpText("Open Settings › Reading › Open book. Select an EPUB, CBZ or PDF from Android’s file picker. Continue reading resumes a recent book when available.")),
        _HelpStep(_HelpText("Set up a comfortable page"),_HelpText("Use the reading preview and page navigation. If available for the document type, adjust text size, margins and monochrome or manga mode before reviewing.")),
        _HelpStep(_HelpText("Send an individual page"),_HelpText("Review the page and send it as an image. Each page needs a separate NFC tap and refresh; the frame is not an automatically updating e-reader.")),
      ],_HelpText("For manga or text, a monochrome look can preserve contrast and readability. Test a page before sending several."),warning:false),
  ]),
  _HelpGroup(_HelpText("Colour and calibration"),[
    _HelpGuide("table_styles",_HelpText("Creative colour table reference"),
      _HelpText("Pick a colour emphasis for your image while keeping calibration as the base."),Icons.style_outlined,[
        _HelpPanel(_HelpText("Warm or skin"),Icons.wb_sunny_outlined,"bright"),
        _HelpPanel(_HelpText("Nature or pastel"),Icons.landscape_outlined,"soft"),
        _HelpPanel(_HelpText("Night and graphic"),Icons.wb_twilight,"dark"),
      ],[
        _HelpStep(_HelpText("Faces and warm light"),_HelpText("Warm Portrait gives gentler skin contrast. Skin Correction softens red/yellow casts while preserving skin detail. Amber Boost emphasises warm gold and orange. Try these only when the picture benefits; natural skin varies.")),
        _HelpStep(_HelpText("Nature, graphic art and pastel"),_HelpText("Natural Vivid strengthens greens and blues; Foliage Boost separates green leaves. Illustration Vivid enhances bold illustrated colours; Pink & Violet lifts pinks and violets; Poster Contrast strengthens saturated fills. Soft Pastel favours gentle light midtones.")),
        _HelpStep(_HelpText("Dark art and mixed scenes"),_HelpText("Night Lift aims for shadow detail and neon colours. Shadow Lift raises dark midtones; Neon Contrast strengthens bright colours above a deep black point. Adaptive Blend mixes creative styles locally. Three-Ink Mix uses nearby mixes of up to three inks.")),
        _HelpStep(_HelpText("Make comparable tests"),_HelpText("Creative tables are separate from the chosen dithering method and inherit the selected base LUT. Browse Colour table descriptions and compare with the selected base at the same brightness.")),
      ],_HelpText("The drawings illustrate style goals rather than measured differences between colour tables."),warning:false),
    _HelpGuide("calibration",_HelpText("Camera calibration: when and why"),
      _HelpText("Measure your own frame if you need more accurate colour."),Icons.color_lens_outlined,[
        _HelpPanel(_HelpText("Built-in Skipper"),Icons.palette_outlined,"inks"),
        _HelpPanel(_HelpText("Your measured frame"),Icons.photo_camera_outlined,"chart"),
      ],[
        _HelpStep(_HelpText("You can skip calibration"),_HelpText("Skipper Calibrated is a built-in independent table, ready to use. If you like the results, leave it as is. Calibrate when your own frame consistently differs in colour from the estimate.")),
        _HelpStep(_HelpText("What the app measures"),_HelpText("A chart places known combinations of the six pigments on the frame. Your phone photographs the refreshed chart. Standard and Professional use measured colours and relative luminance from grey patches to fit My Calibration. Use even light; this is not an absolute brightness measurement.")),
        _HelpStep(_HelpText("Choose a mode"),_HelpText("Start the wizard in Settings › Camera calibration. Standard uses one sheet with 60 patches and 51 measured colours. Professional uses two sheets, 120 patches and 96 measured colours. Choose Standard first unless you want the more detailed session.")),
        _HelpStep(_HelpText("Apply and compare"),_HelpText("Select My Calibration from the Colour table picker after a successful measurement, or use the corresponding Settings action when a photo is open. Compare with Skipper before deciding.")),
      ],_HelpText("Camera measurements depend on light, camera processing and panel variation. They are estimates, not certified colourimeter measurements."),warning:false),
    _HelpGuide("wizard",_HelpText("Measure a calibration chart"),
      _HelpText("A practical guide to sending, photographing and reviewing the chart."),Icons.photo_camera_outlined,[
        _HelpPanel(_HelpText("Send actual chart"),Icons.grid_on,"chart"),
        _HelpPanel(_HelpText("Photograph four rings"),Icons.photo_camera_outlined,"camera"),
        _HelpPanel(_HelpText("Review measured swatches"),Icons.check_circle_outline,"inks"),
      ],[
        _HelpStep(_HelpText("Start the wizard"),_HelpText("Go to Settings › Camera calibration › Start calibration wizard. Select Standard or Professional. Follow the prompt to review and send the generated chart. The diagram here is an illustration, not a usable calibration chart.")),
        _HelpStep(_HelpText("Let the frame settle"),_HelpText("Wait until the panel has fully refreshed. Use even, indirect light without reflections, direct sun or deep shadows. Include all four coded rings and keep the photo steady. Automatic capture waits for a steady chart, or you can choose an existing chart photo.")),
        _HelpStep(_HelpText("Review before accepting"),_HelpText("Inspect the measured swatches, sampling locations and quality indicators. Retake if lighting, patch detection or clipping is poor. Accept only a good reading. For Professional, send the second sheet and repeat in exactly the same lighting; the active calibration changes only after both sheets are accepted and checked.")),
        _HelpStep(_HelpText("Save and resume"),_HelpText("Save your calibration profile with a useful name. The wizard can resume an unfinished session on the same hardware. Manual calibration uses the same chart and photo controls; unfinished two-sheet manual sessions do not survive leaving Settings.")),
      ],_HelpText("Do not photograph this help illustration. Use the actual chart produced by the calibration screen."),warning:true),
    _HelpGuide("lut",_HelpText("Calibration profiles and LUT files"),
      _HelpText("Save, restore, import and export colour tables."),Icons.file_open_outlined,[
        _HelpPanel(_HelpText("My Calibration"),Icons.color_lens_outlined,"chart"),
        _HelpPanel(_HelpText("Export .bin"),Icons.file_download_outlined,"icon"),
        _HelpPanel(_HelpText("Import .bin"),Icons.file_open_outlined,"icon"),
      ],[
        _HelpStep(_HelpText("Keep measured profiles"),_HelpText("Under Camera calibration › Calibration profiles, save a named profile after measuring your frame. Tap a saved profile to apply it. Its menu can export a LUT or delete the saved profile.")),
        _HelpStep(_HelpText("Export a LUT"),_HelpText("Choose Export active LUT (.bin), or Export LUT (.bin) from a named profile. Android asks where to save the fitted table. A LUT means lookup table: a file mapping input colours to available output colours.")),
        _HelpStep(_HelpText("Import and apply"),_HelpText("In Settings › Colour tables, Import .bin LUT accepts compatible EI41 v1 64³ tables. After import, select Imported LUT in the editor. A new import replaces the previous private Imported LUT; it does not replace your camera measurements.")),
        _HelpStep(_HelpText("Independent calibration only"),_HelpText("Current releases retain Skipper, camera calibration and generic LUT import/export. Manufacturer-app extraction and bundled third-party tables have been retired; existing projects using retired tables fall back to Skipper while keeping their framing and explicit dithering. You do not need the manufacturer app. Remove imported LUT or Reset camera calibration only if you mean to remove that private calibration.")),
      ],_HelpText("Export important LUTs and named looks before removing app data. LUT files preserve the fitted mapping, not raw photos or all edit settings."),warning:true),
  ]),
  _HelpGroup(_HelpText("Settings and support"),[
    _HelpGuide("settings",_HelpText("Appearance and performance"),
      _HelpText("Make the app comfortable to use on your phone."),Icons.settings_outlined,[
        _HelpPanel(_HelpText("Light / Dark / OLED"),Icons.palette_outlined,"icon"),
        _HelpPanel(_HelpText("High contrast"),Icons.contrast,"icon"),
        _HelpPanel(_HelpText("Performance"),Icons.speed_outlined,"icon"),
      ],[
        _HelpStep(_HelpText("Appearance"),_HelpText("Settings › Appearance › Theme offers Light, Dark and OLED. OLED uses black where supported; High contrast increases text and control separation. Android’s text size and motion settings affect layout and animations.")),
        _HelpStep(_HelpText("Preview performance"),_HelpText("Settings › Editor & rendering › Performance offers Power saving, Balanced and Performance. Power saving uses lighter previews and less background work. Balanced adapts to latency; Performance favours larger previews when possible.")),
        _HelpStep(_HelpText("Keep the controls simple"),_HelpText("Default profile controls the initial recipe for new photos. Advanced adjustments and Pro Edit give more options but are not needed for most pictures. Search Settings for an unfamiliar label instead of opening every category.")),
        _HelpStep(_HelpText("Device conditions"),_HelpText("Battery saver, available memory and device temperature can limit preview speed. A smaller interactive draft does not mean the final transfer is reduced to that size. The final image is rendered for the target frame.")),
      ],_HelpText("If editing feels slow, try Balanced or Power saving before reducing image quality controls."),warning:false),
    _HelpGuide("frameprefs",_HelpText("Frame and transfer settings"),
      _HelpText("Choose hardware, confirmation and transfer preferences."),Icons.devices_outlined,[
        _HelpPanel(_HelpText("Frame hardware"),Icons.devices_outlined,"icon"),
        _HelpPanel(_HelpText("Confirm before sending"),Icons.check_circle_outline,"icon"),
        _HelpPanel(_HelpText("Fast Bluetooth"),Icons.bluetooth,"icon"),
      ],[
        _HelpStep(_HelpText("Correct frame model"),_HelpText("Settings › Frame & transfer › Frame hardware selects your model. Choose Skipper for the 13.3-inch Reflection Frame. Ringlet is experimental, not verified on a physical Ringlet. Choose Other to share a prepared 1200 × 1600 PNG through Android instead. The receiving app handles its own device; OpenReflection does not confirm delivery there.")),
        _HelpStep(_HelpText("Confirm before sending"),_HelpText("Enable Confirm before sending if you want an extra review and confirmation. Otherwise direct transfers can proceed straight to the tap prompt. Other always waits for an explicit Share image tap, even if confirmation is disabled.")),
        _HelpStep(_HelpText("Bluetooth transfer mode"),_HelpText("For Skipper and Ringlet, Fast Bluetooth transfer uses a faster mode when available. If your transfer is unreliable, try the standard mode, keep the phone close and retry after the current attempt has stopped.")),
      ],_HelpText("Changing transfer mode affects sending, not the quality recipe used to render the picture."),warning:false),
    _HelpGuide("updates",_HelpText("Updates and protecting your work"),
      _HelpText("Install stable updates without clearing your app data."),Icons.system_update_outlined,[
        _HelpPanel(_HelpText("Check for updates"),Icons.system_update_outlined,"icon"),
        _HelpPanel(_HelpText("Download / verify"),Icons.verified_outlined,"icon"),
        _HelpPanel(_HelpText("Install over app"),Icons.install_mobile_outlined,"icon"),
        _HelpPanel(_HelpText("Private release access"),Icons.lock_outline,"icon"),
      ],[
        _HelpStep(_HelpText("Check for new versions"),_HelpText("Settings › Software updates › Check for updates checks the stable release on GitHub. Automatic update checks check daily when the app is opened. You can switch them off.")),
        _HelpStep(_HelpText("Private GitHub releases"),_HelpText("If GitHub releases are inaccessible, the repository may be private. This does not mean you are up to date. While signed in to GitHub, open Settings › Developer settings › Personal access tokens › Fine-grained tokens and create a fine-grained GitHub token. Select only Cinnamoni/OpenReflection and grant Contents: Read-only. Choose an expiry date. No write access is needed.")),
        _HelpStep(_HelpText("Add or remove read-only access"),_HelpText("In Software updates, tap Set up private release access under Read-only GitHub access. Paste the token into the masked field and tap Save. It is encrypted on your phone and is not used for image transfers. Never share the token in chat or screenshots. If it expires, replace it; Remove GitHub access clears it from the app. You can revoke the token in GitHub settings.")),
        _HelpStep(_HelpText("Download and install"),_HelpText("Read the release notes. Tap Download update and then Install update, and confirm with Android. A normal in-place update keeps your local projects and calibrations.")),
        _HelpStep(_HelpText("If Android refuses installation"),_HelpText("If you cannot access the release in the app, you can download the matching signed APK from GitHub Releases while signed in and install it over your existing app. A differently signed build or wrong package can prevent updates. Do not uninstall just to bypass this. Use the official compatible ARM64 release; export important looks and calibration LUTs before any reinstall.")),
      ],_HelpText("Uninstalling or clearing app storage can permanently erase your local library. Normal compatible updates are safer."),warning:true),
    _HelpGuide("troubleshoot",_HelpText("Troubleshooting checklist"),
      _HelpText("Solve the most common problems with detection, transfers and colour."),Icons.help_outline,[
        _HelpPanel(_HelpText("NFC / Bluetooth"),Icons.bluetooth_searching,"icon"),
        _HelpPanel(_HelpText("Wait or retry"),Icons.refresh,"icon"),
        _HelpPanel(_HelpText("Check the preview"),Icons.visibility_outlined,"art"),
      ],[
        _HelpStep(_HelpText("Could not open photo"),_HelpText("If choosing a photo fails, tap Retry to reopen Android’s picker. If a photo was selected but could not be read, Retry tries loading the selected image again without asking you to choose it again. Cancel keeps your existing library unchanged.")),
        _HelpStep(_HelpText("Phone cannot find the frame"),_HelpText("Wait until the app requests an NFC tap. Check that NFC is on and slowly move the back of the phone over the NFC corner. Remove anything that blocks NFC, and retry.")),
        _HelpStep(_HelpText("Connection or sending stops"),_HelpText("Check Bluetooth and Nearby devices permissions. Keep the phone nearby but away from the NFC corner after detection. Stop if necessary and retry once the app is ready; do not repeatedly start overlapping sends.")),
        _HelpStep(_HelpText("Old image or colours look wrong"),_HelpText("Wait for the physical frame to finish refreshing. Try Skipper Balanced and Skipper Calibrated as a baseline, then compare other profiles and colours. Check that your frame model is correct. Real lighting and panel variation affect appearance.")),
        _HelpStep(_HelpText("App feels slow or something is missing"),_HelpText("Use Balanced previews; allow large Auto searches to finish or choose a faster search depth. Extra controls may depend on the method, Pro Edit and Advanced adjustments. Check your project or photo library tab before assuming files disappeared.")),
        _HelpStep(_HelpText("Progress animation looks uneven"),_HelpText("The illuminated edge follows an estimated time and can pause near the end while the app waits for completion. The percentage is based on completed work. If motion is choppy during the run, long-press Auto after it finishes or the OpenReflection title on Home to open Preview timing. After a direct send, open the three-dot menu › Transfer diagnostics. If available, share the timing report and describe when the stutter occurs.")),
        _HelpStep(_HelpText("Report a problem"),_HelpText("If the problem continues, note your phone model, Android and app versions, frame model, last status message and what you tried. Share only necessary diagnostic details and avoid personal photos or identifying device information.")),
      ],_HelpText("Do not clear the app’s storage as a first troubleshooting step; it can remove local work."),warning:true),
  ]),
];

