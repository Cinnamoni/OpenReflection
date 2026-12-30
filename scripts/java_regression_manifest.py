# SPDX-License-Identifier: GPL-3.0-only
"""Original 94 task identities in successful main workflow 51426697918."""
BASELINE_TASKS = [
  "AllTablesCheck",
  "AnimeRegionalCheck",
  "AutoArtifactsCheck",
  "AutoScoreMemoCheck",
  "CalibrationCheck",
  "CalibrationV2Check",
  "CameraLuminanceCheck",
  "CameraLutCheck",
  "Check",
  "CoolLowKeyCheck",
  "CoolSpectralCheck",
  "CyanSkyCityCheck",
  "DawnCheck",
  "DeferredTableCheck",
  "DerivativeTableCheck",
  "DiffusedLightCheck",
  "DualNeonCheck",
  "EditorPreviewCheck",
  "ExperimentalDitherCheck",
  "ExtraCheck",
  "FinderCheck",
  "ForestMistCheck",
  "GeometryCheck",
  "HybridParallelCheck",
  "InfoCheck",
  "InitCheck",
  "InkCoverageCheck",
  "InkThreeCheck",
  "InstalledTableCheck",
  "LaunchAnimationGateCheck",
  "LocalCheck",
  "LowKeyVioletCheck",
  "LuminousGoldCheck",
  "MagentaNightCheck",
  "MaterialLightCheck",
  "MutedDaylightCheck",
  "MutedMaterialCheck",
  "MutedNeutralCheck",
  "NeonGamutCheck",
  "NeutralShadowCheck",
  "NightLanternCheck",
  "OnceCheck",
  "OpenCheck",
  "OrderedCheck",
  "PanelCheck",
  "PastelGamutCheck",
  "PastelRoseCheck",
  "PerceptualCheck",
  "PerformanceCheck",
  "PhotoCheck",
  "PixelCheck",
  "PortraitPaletteCheck",
  "PreviewMemoCheck",
  "PreviewSchedulerCheck",
  "PrintCheck",
  "PrismCheck",
  "ProbeCheck",
  "ProgressCheck",
  "ProjectIndexCheck",
  "RegionalCheck",
  "RegionalMixtureCheck",
  "RegionalRampCheck",
  "RenderingBench",
  "ReplyCheck",
  "ReviewShareFileCheck",
  "SageSceneCheck.amberCharcoalChecks",
  "SageSceneCheck.firelightFamilyChecks",
  "SageSceneCheck.lavenderFamilyChecks",
  "SageSceneCheck.oliveCharcoalChecks",
  "SageSceneCheck.sageFamilyChecks",
  "SageSceneCheck.sceneChecks",
  "SageSceneCheck.starFamilyChecks",
  "SageSceneCheck.warmPortraitChecks",
  "SaturationCheck",
  "SavedPanelPreviewCheck",
  "SavedThumbnailQueueCheck",
  "SceneFixtureCheck",
  "ScreenCheck",
  "SerpentineCheck",
  "SkipperAnimeCheck",
  "SkipperCheck",
  "SkipperHybridCheck",
  "SkipperTextureCheck",
  "SmartImageCheck",
  "SmoothCheck",
  "SpectraLooksCheck",
  "SpectralGoldCheck",
  "SpeedCheck",
  "TapCheck",
  "UpdatePolicyCheck",
  # Superseded by tests/frame/WindowsRadioChecks.java (shared independent sender).
  "VisionCheck",
  "WarmGoldCheck",
  "WireCheck"
]

# The original tasks above remain required. Independent groups below collectively
# execute every original case; the runner checks that all groups are scheduled.
SPLIT_TASKS = {
    "SageSceneCheck.lavenderFamilyChecks": [
        "SageSceneCheck.lavenderFamilyChecksSmall",
        "SageSceneCheck.lavenderFamilyChecksLarge"
    ],
    "SageSceneCheck.firelightFamilyChecks": [
        "SageSceneCheck.firelightFamilyChecksSmall",
        "SageSceneCheck.firelightFamilyChecksLarge"
    ],
    "SageSceneCheck.oliveCharcoalChecks": [
        "SageSceneCheck.oliveCharcoalChecksSmall",
        "SageSceneCheck.oliveCharcoalChecksLarge"
    ],
    "SageSceneCheck.amberCharcoalChecks": [
        "SageSceneCheck.amberCharcoalChecksSmall",
        "SageSceneCheck.amberCharcoalChecksLarge"
    ],
    "SageSceneCheck.sceneChecks": [
        "SageSceneCheck.sceneClassificationSmall",
        "SageSceneCheck.sceneClassificationLarge",
        "SageSceneCheck.sceneRenderChecks"
    ],
    "SpectraLooksCheck": [
        "SpectraLooksCheck.metadataChecks",
        "SpectraLooksCheck.render0",
        "SpectraLooksCheck.render1",
        "SpectraLooksCheck.render2",
        "SpectraLooksCheck.render3"
    ],
    "RegionalRampCheck": [
        "RegionalRampCheck.shade40186a",
        "RegionalRampCheck.shade15435d",
        "RegionalRampCheck.shade753045",
        "RegionalRampCheck.shade996adc"
    ]
}

