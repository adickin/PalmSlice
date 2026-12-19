# PalmSlice

An iOS on-device 3D printing slicer. Loads an STL, 3MF, OBJ or AMF model (also DRC, PLY and USD/USDZ), slices it using libslic3r (OrcaSlicer's C++ core compiled as a static library), and exports G-code to the iOS Files app, the share sheet, or an OctoPrint / Moonraker server on your local network.

No cloud. No account. Slicing runs entirely on-device; the only network traffic is the optional OctoPrint / Moonraker upload you trigger yourself.

## NOTE

This entire project will be written by AI.

## Architecture

```
SwiftUI app
    └── ContentView.swift
         └── slicer_bridge.h / .cpp   ← thin C wrapper (Swift can't call C++ directly)
              └── libslic3r.a          ← OrcaSlicer core, cross-compiled for arm64
                   └── ~/ios-sysroot-sim/lib/
                        Boost, TBB, CGAL, GMP, MPFR, Qhull, Clipper2, mcut,
                        draco, NLopt, libnoise, libjpeg, zlib, libpng, expat, …
```

Shared deps live in `~/ios-sysroot-sim/lib/`; OrcaSlicer's libslic3r and the deps only it needs in `~/ios-sysroot-sim/orca/lib/` (`~/ios-sysroot-dev/` for device builds). The XCFramework packages `libslic3r.a` so Xcode can consume it. The C bridge (`slicer_bridge.cpp`) is compiled as part of the app target and links everything together.

Building this from source? See **[BUILDING.md](BUILDING.md)**.

## App

Single-screen SwiftUI app with a live 3D viewer:

- Load STL, 3MF, OBJ, AMF (also DRC, PLY, USD/USDZ) files via the document picker or drag-and-drop; several models at once, with collision and out-of-bed highlighting. A 3MF's per-part settings (overrides, height ranges, variable layer height) come with it, and its print settings can be turned into profiles
- View them in an interactive SceneKit viewer — orbit/pan/zoom, wireframe, overhang/face-normal color modes, layer preview after slicing
- Drag models across the bed with a finger or Apple Pencil; rotate / scale with on-screen gizmos or typed mm sizes; Lay Flat, Auto-Orient, fit-to-bed / center; Duplicate and Fill Plate
- Multi-tool and multi-colour printing: a filament per tool, per object / part / modifier / height range, wipe tower, colour painting with brush and fills, support and seam painting, ColorMix blends and gradients (Snapmaker U1 and other tool changers)
- Box / cylinder / sphere modifiers and per-part settings (any print setting, for the whole part or height ranges)
- Choose a printer profile, slice profile, and material profile. Pick your printer from OrcaSlicer's full library (~1,000 printers, by vendor; used printers listed first). Every slice starts from that printer's OrcaSlicer preset, with your profiles on top; an All Settings screen exposes every setting, and profiles import/export `.ini` files (OrcaSlicer, or PrusaSlicer renamed on import)
- Slice on-device with a progress indicator and cancel support; long slices keep running in the background (iOS 26), with a notification when they finish
- After slicing: layer preview by feature or filament, print time, and Filament Use & Cost (per filament, supports, prime tower, flushing, tool changes)
- Export G-code into PalmSlice's own Projects folder (visible in the Files app), anywhere else in Files, the Share Sheet (AirDrop, send anywhere), or upload it to an OctoPrint or Moonraker (Klipper) server and start the print
- Organise saved slices in folders, and make **projects**: a folder that remembers its printer, quality and per-tool materials, so opening it restores the whole setup
- iPad layout with Models / Slice sidebars, drag-and-drop, keyboard shortcuts and Apple Pencil support

See [CHANGELOG.md](CHANGELOG.md) for the history of features as they landed, and [PROGRESS.md](PROGRESS.md) for current status and what's next.

## Tested Printers

Real-world print testing is ongoing. G-code produced by PalmSlice has been sliced and printed on:

| Printer | Notes |
|---------|-------|
| Creality Ender 3 S1 | Primary test printer |
| Snapmaker U1 | First prints (LW-PLA, 2026-12); multi-colour and Moonraker upload still to be tried (see PROGRESS.md) |

This list will grow as more printers are tried. If you print successfully (or unsuccessfully) on
a printer not listed here, please open an issue with the printer model and outcome.

## Why Not Cura / Unity

**Cura (CuraEngine):** architected as a CLI process communicating over a socket — not embeddable. iOS prohibits spawning child processes and loading dynamic libraries at runtime.

**Unity:** adds 100 MB+ runtime overhead and conflicts with iOS's prohibition on dynamic code loading. SwiftUI + SceneKit achieves the same 3D viewing with zero overhead.

**libslic3r:** actual embeddable C++ library, not a CLI. Statically linkable. On A-series chips, slicing a simple model takes under a second.

## Roadmap

- [x] Build chain (all deps + libslic3r cross-compiled for iOS Simulator and device)
- [x] C bridge (load STL / slice / export G-code)
- [x] SwiftUI prototype with SceneKit 3D viewer
- [x] G-code export via Share Sheet + Files app
- [x] Printer / slicing / material profiles
- [x] Model transform controls (move/rotate/scale, snap-to-face, fit-to-bed)
- [x] Confirmed working: valid G-code produced and printed on real hardware
- [x] Multiple models on the bed, with collision detection
- [x] iPad layout + Apple Pencil
- [x] 3MF / OBJ / AMF import, including 3MF per-part settings
- [x] OrcaSlicer vendor presets as the base of every slice; `.ini` import/export
- [x] OctoPrint and Moonraker upload
- [x] Auto-orient
- [x] Paint-on supports / seams
- [x] Slicing engine moved from PrusaSlicer to OrcaSlicer (2026-11-06)
- [x] Multi-tool printing, colour painting, ColorMix, modifiers
- [x] Projects and folders; full OrcaSlicer printer library
- [ ] App Store release (1.0 in review; TestFlight builds up to 1.0 (15))
- [ ] Cut tool

## License

libslic3r is AGPL-3.0. This app, as a derivative work, is also AGPL-3.0.
