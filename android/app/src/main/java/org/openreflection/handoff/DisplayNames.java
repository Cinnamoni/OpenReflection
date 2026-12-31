// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

// English display labels matching lib/catalog_names.dart. Never use these
// labels as renderer identifiers, usage keys, or Flutter catalogue entries.
final class DisplayNames {
    static String label(int tab,String name){
        if(tab==1)switch(name){
            case "1-bit Colour":return "Retro 1-bit";
            case "Default":return "Classic";
            case "Anime":return "Anime Classic";
            case AnimePreset.NAME:return "Anime";
            case "Skipper Anime":return "Skipper Illustration";
            case "Skipper Balanced":return "Skipper Legacy";
            case "Skipper Ideal":return "Skipper Quality";
            case "Skipper Refined":return "Skipper Balanced";
            case "Skipper Smooth":return "Skipper Warm";
            case "Neon Balance":return "Neon";
            case "Pastel Balance":return "Pastel Balanced";
            case "Skipper Stronger Fills":return "Skipper Textured";
            case "Skipper Night Portrait":return "Skipper Night Portrait";
            case "Cel Shade":return "Cel Animation";
            case "People":return "Portrait";
            case "Nature":return "Landscape";
            case "Seascape":return "Ocean";
            case "Manga":return "Manga Mono";
            case "Golden Hour":return "Golden Hour";
            case "Woodland":return "Forest";
            case "Blossom":return "Floral";
            case "Backlight":return "Shadow Recovery";
            case "City Lights":return "Neon Night";
            case "Graphic Art":return "Graphic Poster";
        }
        if(tab==5)switch(name){
            case "Off":return "Uncalibrated";
            case "Skipper":return "Skipper Legacy";
            case "Ideal":return "Skipper Quality";
            case "Skipper Refined":return "Skipper Balanced";
            case "Skipper Smooth":return "Skipper Warm";
            case "My Frame":return "My Calibration";
            case "Imported":return "Imported LUT";
            case "Portrait Soft":return "Warm Portrait";
            case "Landscape":return "Natural Vivid";
            case "Cel Colour":return "Illustration Vivid";
            case "Pastel Wash":return "Soft Pastel";
            case "Night Glow":return "Night Lift";
            case "Adaptive":return "Adaptive Blend";
            case "Reduced":return "Three-Ink Mix";
            case "Amber Light":return "Amber Boost";
            case "Leaf Green":return "Foliage Boost";
            case "Petal Pink":return "Pink & Violet";
            case "Shadow Detail":return "Shadow Lift";
            case "Neon Contrast":return "Neon Contrast";
            case "Poster Colour":return "Poster Contrast";
            case "Skin Natural":return "Skin Correction";
            case "OFF":return "Uncalibrated";
        }
        if(tab==4)switch(name){
            case "Profile default":return "Official-like";
            case "Adaptive":return "Regional Diffusion";
            case "Adaptive ordered":return "Adaptive Screen";
            case "Adaptive Gradients":return "Gradient Diffusion";
            case "Silk":return "Silk Diffusion";
            case "Gradient":return "Contour Diffusion";
            case "Skipper Balanced":return "Hybrid Diffusion";
            case "Neon Balance":return "Neon";
            case "Pastel Balance":return "Pastel Balanced";
            case "Skipper Stronger Fills":return "Hybrid Diffusion Plus";
            case "Skipper Night Portrait":return "Hybrid Night Portrait";
            case "ErrorDiffusion Approx":return "Three-Tap Diffusion";
            case "Official":return "Calibrated Floyd–Steinberg";
            case "Pure 6":return "Solid Ink Regions";
            case "No Dithering":return "Nearest Ink";
            case "Floyd–Steinberg":return "Floyd–Steinberg";
            case "Serpentine Floyd–Steinberg":return "Floyd–Steinberg · Serpentine";
            case "Atkinson":return "Atkinson";
            case "Stucki":return "Stucki";
            case "Serpentine Jarvis":return "Jarvis–Judice–Ninke";
            case "Serpentine Sierra":return "Sierra · Serpentine";
            case "Spectra Ostromoukhov":return "Ostromoukhov · Spectra";
            case "Kuwahara + Jarvis":return "Kuwahara + Jarvis";
            case "Sierra-3 RGB":return "Sierra · RGB";
            case "Sierra-3 Lab":return "Sierra · CIELAB";
            case "Sierra-3 Chroma":return "Sierra · Chroma Weighted";
            case "OKLab":return "OKLab Diffusion";
            case "Bayer 4 × 4":return "Bayer 4 × 4";
            case "Bayer 8 × 8":return "Bayer 8 × 8";
            case "Bayer 16 × 16":return "Bayer 16 × 16";
            case "Bayer Rotated":return "Bayer 45°";
            case "Tetrahedral":return "Tetrahedral Screen";
            case "Checkerboard 50%":return "Checkerboard 50/50";
            case "Fractal Adaptive":return "Adaptive Mosaic";
            case "Fractal Miniature":return "Miniature Mosaic";
            case "Halftone":return "Newspaper Halftone";
            case "Dot Tone":return "Clustered Dots";
            case "Stippling":return "Stipple Screen";
            case "Rosette":return "Rosette Screen";
            case "Diagonal":return "Diagonal Engraving";
            case "Triple + WHITE 70/20/10":return "White Tri-Mix";
            case "Triple + BLACK 70/20/10":return "Black Tri-Mix";
            case "Clustered 3 colors (WHITE)":return "Three-Ink Clusters";
            case "CoarseFine (dens 30)":return "Dual-Scale Screen";
            case "Honeycomb":return "Honeycomb";
            case "Star Tone":return "Star Screen";
            case "Sakura":return "Sakura Screen";
            case "Fingerprint":return "Fingerprint Ridges";
            case "Truchet":return "Truchet Tiles";
            case "Pocket 1-bit":return "Retro 1-Bit";
            case "Default":return "Classic Finish";
            case "Profile":return "Automatic";
            case "Serpentine":return "Floyd–Steinberg · Serpentine";
        }
        return name;
    }
}
