# PalmSlice — Feature Progress

## To Do

Outstanding work only. Feature ideas and longer-term plans are in
`FUTURE_FEATURES.md`; finished items move to Completed below.

### App Store Release
- [ ] **Resolve App Review** — version 1.0 (submitted 2026-11-16) was rejected and shows Unresolved Issues; answer the reviewer in App Store Connect (a demo video may be needed: none is attached to the review details yet), then resubmit with the latest build (1.0 (15) uploaded 2026-12-19)
- [ ] **Broaden real-device test coverage** — validated on iPhone 14 Pro → Ender 3 S1 and Snapmaker U1 with real prints; try more geometries/sizes to rule out crashes/memory pressure on larger meshes

### Multi-tool / Snapmaker U1 / ColorMix (`Plans/u1_colormix.md`)
- [ ] **Spikes 0.2–0.4 on a real U1** — first single-colour prints are done (LW-PLA, 2026-12-18, which led to the U1 LW-PLA profile changes); still to confirm: Moonraker upload, what the touchscreen reads from the file, a multi-colour print; then mark the U1 verified (`BuiltInProfiles.swift`)
- [ ] **Desktop G-code diff for spike 0.1** — slice `app/PalmSliceTests/Fixtures/colormix.3mf` with desktop PrusaSlicer 2.9.6 (whose Full Spectrum code ColorMix ports) and compare with `slicer_reference_slice_3mf`
- [ ] **Painting performance on hardware** — strokes on a 200k-triangle model on an iPhone 14 Pro (plan §4.1 target); painting itself now works on the iPhone 14 Pro, but only small models have been tried
- [ ] **Colour by mix in the preview** (plan §3.5) — the G-code only has physical tools
- [ ] **Remap / warn on paint for tools a smaller printer lacks** (plan §4.3) — such tools print with T1 today (Parts & Tools warns)

## Completed

### Viewer gestures, profile import, U1 extra profiles (2026-12-17 – 12-19)
- [x] **Pinch / two-finger gestures never move the model** — two fingers down never start a drag; a second finger mid-drag undoes it and zooms / slides the view; finger and Pencil can't drag at once
- [x] **Import .ini refuses the wrong profile type** (a material from the Quality picker, and the reverse)
- [x] **Snapmaker U1 versions of the LW-PLA extra profiles**, retuned after a first U1 print strung (`extra-profiles/Snapmaker U1/`)
- [x] Build 1.0 (15) uploaded; App Store availability limited to the US, Canada, Australia, the EU, the UK, Norway, Switzerland and Iceland (34 territories)

### Painting fills, thumbnails (2026-11-22 – 11-25)
- [x] **Fill edge angle** slider and **Any Edge / Raised Text / Engraved Text** stop modes for Fill and Smart Fill; Fill no longer floods the whole object
- [x] G-code thumbnails show colour painting

### Projects, folders and the printer library (2026-11-20)

- [x] Printer picker lists every OrcaSlicer printer by vendor; untested-printer warning on first pick; Recently Used section; nothing seeded on a new install
- [x] Setup-specific built-ins (eSUN PLA-LW, LW-PLA and RC Plane qualities) moved to `extra-profiles/` as importable `.ini` files
- [x] `extra-profiles/` split into per-printer folders; Snapmaker U1 versions of the LW-PLA profiles (untested on a printer)
- [x] Files app folder holds only `Projects/` and `Models/`; profile stores moved to Application Support
- [x] In-app Projects browser: folders, projects (`.palmslice` setup: printer, quality, per-tool materials as copies), rename/delete/share, load models onto the plate
- [x] Export → Save to PalmSlice (open project by default), optional plate .3mf (off by default), Replace / Keep Both

### OrcaSlicer engine and what followed (2026-11-06 – 11-15)
- [x] **Slicing engine moved from PrusaSlicer 2.9.6 to OrcaSlicer 2.4.2** — OrcaSlicer vendor profiles (~1,000 printers) as the base of every slice; profiles migrated to OrcaSlicer setting names; PrusaSlicer `.ini` / 3MF still read via a key translation. The PrusaSlicer-era sections below describe the old backend
- [x] **Per-printer defaults from OrcaSlicer** — the quality / material lists are the printer's own presets; your profiles store only what you change
- [x] **Duplicate / Fill Plate**, **Filament Use & Cost** (price per kg, cost per hour)
- [x] **ColorMix back** on OrcaSlicer (Full Spectrum port) and **sub-layer mixing** for blends; full-plate slicing crash fixed (instances, increased memory limit)
- [x] **Modifiers** (box / cylinder / sphere) added in the app; models with modifiers no longer print off their spot
- [x] **Drag a model with a finger**; models always sit on the bed (no Z move)
- [x] **Support filament pickers** for multi-tool printers; shaded layer preview; slice panel capped at 75% of the screen; whole bed in view on a phone
- [x] Bug audit (2026-11-14): Bambu G-code preview tags, arcs, CRLF files, profile-file backups, double-slice and cancel races, performance passes
- [x] **App Store screenshots and listing** for the OrcaSlicer build (`images/appstore/`, `APP_STORE_LISTING.md`); builds 1.0 (4)–(14) to TestFlight; 1.0 submitted for review 2026-11-16

### Support and seam painting, part settings, auto-orient (2026-11-01)
- [x] **Support and seam painting** — Colour / Supports / Seam in paint mode: enforce, block, erase, with brush and fills; saved in the native 3MF (`supported_facets`, `seam_facets`) and read back on import; Paint is offered on single-tool printers too (`PaintingTests`)
- [x] **Part Settings** — any print setting a part can have, for the whole part and for height ranges, over the slice profile and the file's settings (`PartSettingsTests`)
- [x] **Reset to Default** for built-in printers, slice profiles and materials (`ResetToDefaultTests`)
- [x] **Auto-Orient** (model manipulation Phase 6) in the rotate bar and the transform panel (`AutoOrientTests`)
- [x] **Haptic feedback** when a slice finishes or fails; **long slices keep running in the background** (iOS 26 continued-processing task with system progress, a short grace period before that), with a **notification when a background slice finishes or fails**
- [x] Fixes found on the way: rotated non-box models floated above the bed in the slicer; drop-to-bed, overlap checks and Lay Flat used the wrong rotation order

### Painting and multi-tool fixes from first device use (2026-11-01)
- [x] **Paint controls** open where the transform fields go on iPhone (clear of the slide-up panel, which collapses); Paint toggles paint mode
- [x] **Paint gestures**: one finger on the model paints, off it turns the view; two fingers pan, pinch zooms; a second finger takes back the stroke the first began; the Pencil doesn't drag models while painting
- [x] **Distinct tool colours** when tools share a material colour, so paint is readable
- [x] **Paint lands where touched on STL models** — paint sessions use instance × volume as the display frame (`PaintingTests`)
- [x] **First material pick goes to the tapped tool**
- [x] **No crash when a model runs into the wipe tower** — a Paths Collide alert names the model and height (`SnapmakerU1Tests`)
- [x] **Last printer, slice profile and material remembered** across launches

### Multi-tool, Snapmaker U1, ColorMix, painting (2026-10-29)
- [x] **Native 3MF import** (parts, modifiers, part tools, painting, mixes) and printer-independent tool numbers — `NativeImportTests`, Cub parity on the native path
- [x] **Tools per object / part / modifier / height**, Parts & Tools sheet, tool tints and see-through tool modifiers in the 3D view
- [x] **One material per tool** (tool strip, per-extruder settings, material colour) — with per-part tools and the wipe tower this is multi-extruder printing (formerly a `FUTURE_FEATURES.md` entry), e.g. for dual-extruder printers like the Ultimaker S5/S7
- [x] **Wipe tower** footprint (draggable) and Multi-Material settings; **preview by tool**, filament per tool, tool changes
- [x] **Snapmaker U1** built-in printer from `profiles/PalmSlice.ini` (ported from OrcaSlicer; untested on hardware); **G-code thumbnails**; **Moonraker** uploads and print status
- [x] **ColorMix**: bridge, Mixes sheet (blends, gradients, suggestions), mixes in every tool picker, layer-height hint
- [x] **Painting** with tools and mixes (brush, smart fill, fill, erase, undo); desktop paint shown on import
- [x] **PrusaSlicer project export** (.3mf) — round trip checked against PrusaSlicer's own slicing path

### Profiles on PrusaSlicer presets (2026-10-22, replaced by OrcaSlicer presets 2026-11-06)
- [x] **PrusaSlicer vendor presets as the base of every slice** — 32 vendor bundles shipped (`PrusaSlicerProfiles/vendor`, build step 21), loaded with libslic3r's `PresetBundle`; printer preset + print preset + filament preset, then PalmSlice profiles. `PresetDriftTests` fails if a setting PalmSlice doesn't control differs from the vendor preset
- [x] **Lossless profile ↔ PrusaSlicer settings conversion** (`ProfileSettings.swift`): typed fields + `extraSettings`; imported print / filament / printer presets slice to byte-identical G-code
- [x] **One settings path** (`SliceSetup` → `slicer_apply_settings`, validated by libslic3r)
- [x] **Built-in printers generated from vendor presets**; "From Printer Library…" adds any of ~1,000 printers; new slice/material profiles seeded from the printer's presets or any compatible preset
- [x] **All Settings screen** (every PrusaSlicer setting, categories, help text, validated edits), base preset shown/changeable
- [x] **3MF per-part settings** (object overrides, height ranges, variable layer heights) with badge + Settings from File sheet; **Create Profiles from This File**. Parity with slicing the 3MF project directly verified on Piper J-3 Cub parts
- [x] **PrusaSlicer .ini import** (flat configs and config bundles with inheritance) **and export**
- [x] **Additional speed settings, seam position, per-feature extrusion widths** — all reachable through All Settings (from `FUTURE_FEATURES.md`)
- [x] **`printer_model` / `printer_settings_id` in start G-code** — set from the printer's PrusaSlicer preset, so vendor start G-code that checks them works without hardcoding

### 3MF / OBJ / AMF import (2026-10-17)
- [x] **3MF, OBJ and AMF import** via picker and drag-and-drop — `slicer_import_model_file` loads the file with libslic3r's format loaders and writes one STL per object instance (rotation/scale/mirroring baked in); each becomes its own model, named from the file, keeping the file's relative layout. (Embedded 3MF/AMF settings were ignored until 2026-10-22, see above.) STEP is not supported (needs OpenCASCADE)
- [x] **Import failures now alert** — unsupported extensions and unreadable meshes show an error instead of silently adding an empty model
- [x] **`ModelImporterTests`** — 3MF names/rotation/layout, AMF, OBJ, corrupt file, and converting + slicing two 3MFs

### iPad UI + Apple Pencil (2026-10-16)
- [x] **iPad layout** — regular width shows a Models sidebar (model list + inline transform form) and a Slice inspector (output name, profiles, status, Slice / Export) around the viewer; columns dock side by side at ≥ 1000 pt wide and float over the viewer one at a time when narrower (iPad portrait); compact width (Slide Over, narrow Split View) falls back to the phone layout. Same state and actions as the phone UI
- [x] **Drag-and-drop STL import** onto the iPad viewer; keyboard shortcuts ⌘O (add STL), ⌘R (slice), ⌘E (export)
- [x] **Apple Pencil** — Pencil drags models across the bed and drags gizmo handles while fingers orbit; double-tap / squeeze cycles Move → Rotate → Scale (respects the system "Ignore" preference); hover highlights the gizmo handle under the tip. Further Pencil ideas in `FUTURE_FEATURES.md`
- [x] **Transform action buttons** stay single-line (no wrapping in the narrow sidebar)

### Slice / Export, Icon, Profiles (2026-10-04)
- [x] **Split Slice and Export** — Slice writes G-code to the temp directory and opens the layer preview automatically; **Export G-code** (collapsed bar + expanded panel) copies it to Documents and presents the share sheet. Slice button becomes "Re-slice" once a slice exists
- [x] **New app icon** (pickup truck) — cut out of its white backing, corners filled, full-bleed 1024×1024, no alpha; also applied to `LaunchImage@1x/2x/3x` and `images/PalmSliceAppIcon.PNG`
- [x] **8 more built-in printer profiles** (all Untested) — Creality Ender-3, Ender-3 S1 (PrusaSlicer vendor), Ender-5, Prusa MK4, Elegoo Neptune-3 Pro, Sovol SV06, Voron 2.4 350; Prusa profiles hardcoded their `M862.3` model name at the time (no longer needed since 2026-10-22: `printer_model` is set from the vendor preset)
- [x] **`PrinterProfileSliceTests`** — slices a sample STL with every built-in printer profile (skipped if the sample STL isn't on disk)
- [x] **Fix UUID in generated filenames** — output name now derives from the model's original name, not the temp-copy URL
- [x] **Layer slider text field** — type a layer number instead of dragging; slider restyled as a material card
- [x] **Thick-wall print-quality controls** (2026-08-05) — thickness-first top/bottom shells with pre-slice sanity check, solid/top-solid infill speeds, ironing, support interface controls, infill overlap; "Thick Walls (0.2 mm)" built-in slice profile

### Viewer (2026-04-15)
Plan: `Plans/viewer_features.md`
- [x] **Print time + filament estimate** — `parseGCodeStats()` in `ContentView` scans PrusaSlicer's `; estimated printing time (normal mode) =` and `; filament used [g] =` comments from the exported gcode; displayed in status row + collapsed panel subtitle
- [x] **Wireframe toggle** — `STLParser.buildGeometry` always emits a second `SCNGeometryElement` of type `.line` (3 edges per triangle); `STLSceneView.showWireframe` toggles visibility via `materials[1].transparency`; floating button in viewer overlay
- [x] **Overhang highlight** — `ViewerColorMode.overhang` mode in `STLParser`; per-vertex `SCNGeometrySource` with `.color` semantic; faces with `n.z < -0.5` (STL space) = red-orange, `n.z < 0` = yellow, upward = grey; `.constant` lighting
- [x] **Face normal colour mode** — `ViewerColorMode.faceNormal`; normal XYZ mapped to RGB via `(n+1)/2`; same per-vertex colour source path as overhang; cycled via same overlay button
- [x] **Layer preview** — `GCodeParser.swift`: full PrusaSlicer gcode parser (`parseGCode`) emitting `[GCodeLayer]` with typed `GCodeMove` (`ExtrusionType`); `GCodeSceneView.swift`: async geometry build (Task.detached), per-type line colours, bed grid + axes; `ContentView`: layer slider overlay, toggle button, parses layers immediately after export

### Material Profiles (2026-04-15)
Plan: `Plans/material_profiles.md`
- [x] `MaterialProfile` struct — Codable; filament diameter, temperatures (first layer + other, hotend + bed), extrusion multiplier, retraction (length/speed/restart extra/Z-hop/min travel), cooling/fan (min/max/bridge speed, disable-first-N-layers, fan-below-layer-time, slowdown-below-layer-time, min-print-speed)
- [x] `MaterialProfileStore` — same `@MainActor ObservableObject` pattern as `ProfileStore` / `SliceProfileStore`; JSON to `material_profiles.json`; seed version bump
- [x] `BuiltInMaterialProfiles` — PLA, PETG, ABS, TPU with sensible defaults including cooling/retraction differences per material
- [x] `SlicerMaterialConfig` C struct + `slicer_apply_material_config()` in `slicer_bridge.h/.cpp` *(removed 2026-10-22; all profiles now go through `slicer_apply_settings`)*; all per-extruder keys wrapped in single-element vectors; `retract_length=0` disables retraction natively
- [x] `MaterialProfileEditorView` — Form with Name / Filament & Temperature / Retraction / Cooling sections; sub-fields hidden behind toggles
- [x] `MaterialProfilePickerView` — circle-checkmark select, row-tap to edit, swipe-to-delete, + button
- [x] `ContentView` — "Material" row (drop icon) below slice profile row; `applyMaterialProfile()` called before slicing (optional — slicing proceeds with bridge defaults if no profile selected); call order: printer → material → slice
- [x] `PalmSliceApp` — `materialProfileStore` as third `@StateObject`, injected as `.environmentObject`, loaded in `.task`

### Slicing Profiles (2026-04-13)
Plan: `Plans/slicing_profiles.md`
- [x] `InfillPattern` enum — gyroid, grid, honeycomb, lines, triangles, cubic, adaptive cubic, lightning; `bridgeInt` ordinals verified against `PrintConfig.hpp` (gyroid=12, grid=4, etc.)
- [x] `SupportStyle` enum — Normal (Snug) / Tree (Organic); `bridgeInt` → smsSnug(1) / smsOrganic(3)
- [x] `SupportPlacement` enum — Everywhere / Touching Build Plate Only
- [x] `BrimType` enum — Outer Only / Inner Only / Outer and Inner; `bridgeInt` → btOuterOnly(1) / btInnerOnly(2) / btOuterAndInner(3)
- [x] `AdhesionType` enum — None / Skirt / Brim / Raft (top-level wrapper; maps to PrusaSlicer's separate `brim_type` / `skirts` / `raft_layers` keys). *Replaced 2026-10-22 by independent skirt / brim / raft settings*
- [x] `SliceProfile` struct — all settings Codable; `pickerSubtitle` computed property (layer height · infill % · speed · supports on/off)
- [x] `SliceProfileStore` — `@MainActor ObservableObject`; JSON load/save to `slice_profiles.json`; seed version bump
- [x] `BuiltInSliceProfiles` — Draft (0.3 mm / 15% grid / 80 mm/s), Standard (0.2 mm / 20% gyroid / 60 mm/s), Fine (0.1 mm / 20% gyroid / 40 mm/s)
- [x] `SlicerSliceConfig` C struct + `slicer_apply_slice_config()` *(removed 2026-10-22, see above)* — sets all 26 slice settings on `DynamicPrintConfig`; adhesion type fan-out to correct PrusaSlicer keys; speed type bug fixed (`perimeter_speed` / `infill_speed` are `ConfigOptionFloat`, not `ConfigOptionFloatOrPercent`)
- [x] `slice_config_applied` flag on `SlicerContext` — prevents `slicer_slice_with_progress` legacy params from overwriting the slice config
- [x] `SliceProfileEditorView` — Form with Name / Layers / Walls / Top-Bottom / Infill / Speed / Support / Adhesion sections; support sub-options revealed when generate support is on; adhesion sub-options switch by type; help button at bottom
- [x] `SliceProfilePickerView` — circle-checkmark select, row-tap to edit, swipe-to-delete, + button; subtitle shows live profile summary
- [x] `SliceProfileHelpView` — full plain-English descriptions for every setting, organized by section, presented as a sheet from the editor
- [x] `ContentView` — "Slice Profile" row (slider icon) alongside printer row; guards slice if no profile selected; calls `slicer_apply_slice_config` before every slice; status subtitle and gcode filename reflect the active profile
- [x] `PalmSliceApp` — `SliceProfileStore` as second `@StateObject`, injected as `.environmentObject`, loaded in `.task`

### Printer Profiles (2026-04-13)
- [x] `GCodeFlavor` enum — 12 flavors with `bridgeInt` mapping to PrusaSlicer's `GCodeFlavor` enum order
- [x] `BuildPlateShape` — rectangular / circular
- [x] `ExtruderProfile` — nozzle diameter, material diameters, X/Y offset, fan number, change duration, per-extruder start/end gcode
- [x] `PrinterProfile` — full machine + printhead + extruder settings, Codable
- [x] `BuiltInProfiles` — Ender 3 S1 seeded with correct PrusaSlicer placeholder syntax (`{first_layer_temperature[0]}` etc.; `{machine_depth}` hardcoded to 220 — no PrusaSlicer equivalent)
- [x] `ProfileStore` — `@MainActor ObservableObject`; JSON load/save; seed version bump forces re-seed when built-in profiles change
- [x] `GCodeEditorView` — reusable bordered monospaced TextEditor with copy button
- [x] `PrinterProfileEditorView` — Form with Name / Machine / G-Code / Printhead / per-Extruder sections
- [x] `ProfilePickerView` — list with circle-checkmark select, row-tap to edit, swipe-to-delete, + button
- [x] `slicer_bridge` — `SlicerPrinterConfig` C struct + `slicer_apply_printer_config()` *(removed 2026-10-22, see above)*; `kFlavorMap[]` keeps Swift `bridgeInt` and C++ enum in sync
- [x] `ContentView` — profile row shows active printer name; "No Printer Selected" alert guards slice; `applyPrinterProfile()` called before every slice
- [x] `PalmSliceApp` — `ProfileStore` created as `@StateObject`, injected as `.environmentObject`, loaded via `.task`

### Build Chain
- [x] iOS CMake toolchain (leetal/ios-cmake, SIMULATORARM64)
- [x] Device build (leetal/ios-cmake, OS64/arm64) — `build_device.sh` → `~/ios-sysroot-dev` fully populated; `libslic3r.xcframework` has both `ios-arm64` and `ios-arm64-simulator` slices; Debug + Release both build clean for `iphoneos` SDK
- [x] Clipper2 — polygon clipping
- [x] Eigen3 — linear algebra headers
- [x] zlib
- [x] libpng
- [x] Boost (b2 cross-compile, static runtime, ~20 libs)
- [x] boost::nowide — UTF-8 file I/O on all platforms
- [x] boost::locale stub — safe no-op (only used in preset loading, not slicing)
- [x] oneTBB — task-based parallelism
- [x] libexpat — XML parsing
- [x] GMP 6.3.0 — exact arithmetic (pure-C, no assembly, C++ bindings enabled)
- [x] MPFR 4.2.2 — multi-precision float (depends on GMP)
- [x] CGAL 5.6.2 — computational geometry (headers + cmake config pointing to our GMP/MPFR)
- [x] cereal — serialization headers
- [x] Qhull — convex hull (custom iOS CMakeLists, no shared lib export issues)
- [x] heatshrink — data compression (custom wrapper, no executable target)
- [x] LibBGCode — Prusa binary gcode format
- [x] nlohmann/json — header-only JSON
- [x] NanoSVG — header-only SVG (fltk fork)
- [x] NLopt 2.5.0 — header-only for compilation (SLA only, not called in FDM path)
- [x] libslic3r — PrusaSlicer core, cross-compiled for arm64-apple-ios-simulator (OrcaSlicer's since 2026-11-06, with Eigen 5, NLopt, libnoise, draco, libjpeg-turbo from `13b_orca_deps.sh`; LibBGCode / heatshrink no longer used)
- [x] XCFramework packaging of libslic3r.a

### PrusaSlicer Patches (PrusaSlicer backend, replaced by `patches/orcaslicer_ios.patch` 2026-11-06)
- [x] `SLIC3R_IOS` cmake option added to root CMakeLists
- [x] CURL, OpenGL, GLEW, NLopt, OpenVDB gated behind `SLIC3R_IOS`
- [x] Z3 / libseqarrange excluded from build (sequential arrange is GUI-only)
- [x] JPEG excluded (thumbnails are optional in gcode)
- [x] `ArrangeHelper_ios_stub.cpp` — satisfies linker without Z3
- [x] `Thumbnails_ios_stub.cpp` — satisfies linker without JPEG
- [x] Stub `seq_interface.hpp` header in sysroot (Sequential types, no Z3)

### App (2026-09-12)
- [x] **First-launch EULA** — `EULAView.swift`; beta-software / no-liability disclaimer, shown once via `hasAcceptedEULA` UserDefaults flag; Accept continues, Decline exits the app
- [x] **About & Licenses moved to floating (i) button** — bottom-right corner, above the collapsed slice panel; expanded panel overlaps it naturally (same z-order as the rest of the bottom panel)
- [x] **README "Tested Printers" section** — lists real-world print validation; Ender 3 S1 so far
- [x] **Live output filename preview** — output filename field's placeholder shows the exact `.gcode` name that will be saved (model name + layer height + infill %) instead of a generic "(auto)" label; stem-naming logic shared between the preview and the actual save path via `autoOutputStem()` so they can't drift

### App
- [x] SwiftUI single-screen UI
- [x] C bridge (`slicer_bridge.h` / `.cpp`) — Swift ↔ libslic3r
- [x] STL load from app bundle (`cube.stl`)
- [x] FDM slicing with hardcoded settings (0.2 mm / 20% gyroid / Ender-class printer)
- [x] G-code export to app Documents directory
- [x] Share Sheet for AirDrop / Files / send anywhere
- [x] Files app integration (`UIFileSharingEnabled`)
- [x] Xcode project via xcodegen (`app/project.yml`)
- [x] Confirmed: valid G-code produced on-device in iOS Simulator
- [x] Real STL file picker — `UIDocumentPickerViewController`; file copied to temp dir before slicing
- [x] Slicing progress indicator — `Print::set_status_callback` → `ProgressView(value:)`
- [x] Slicing cancellation — `slicer_cancel()` calls `Print::cancel()`; returns to idle cleanly
- [x] Error UI — all failures shown via SwiftUI `.alert` modal
- [x] **SceneKit 3D viewer** — `STLParser.swift` (binary + ASCII STL → `SCNGeometry`, flat normals, unit-box normalisation); `STLSceneView.swift` (`SCNView` with orbit-turntable camera control, print-bed grid, XYZ axis gizmo); mesh rotated −90° around X to convert STL Z-up to SceneKit Y-up (Cura convention: X=right/red, Y=forward/green, Z=up/blue); sample STLs copied to app Documents on first launch

### App Store preparation
- [x] **TestFlight build** — build 1.0 (1) archived, signed (Apple Distribution cert, auto-managed), and uploaded to App Store Connect via `xcodebuild -exportArchive` with `destination: upload` (2026-09-01); real team ID is `S2S63V4EZ9` (`project.local.yml` previously had a stale `5QZ67PK66C`, now fixed)
- [x] **App Store Connect app record** — created (bundle ID `com.adickin.PalmSlice`); screenshots/description/category/age rating/support URL still needed before public release, not required for TestFlight
- [x] **Privacy policy URL** — `PRIVACY.md` added (app collects no data at all); linked from App > About & Licenses and to be pasted into App Store Connect at submission time: `https://github.com/adickin/PalmSlice/blob/main/PRIVACY.md`
- [x] **In-app About/Credits screen** — `AboutView.swift`; reachable via a floating (i) button in the bottom-right corner (visible when the slice panel is collapsed, covered by the panel when expanded); links to source repo, AGPL-3.0 license, privacy policy, and the full third-party license table from `LICENSE.md`
- [x] **First-launch safety notice** — `EULAView.swift`; full-screen, non-dismissible cover shown once (gated on `hasAcceptedEULA` in `UserDefaults`) after the splash screen; "Before You Print": sliced output can contain errors, use is at your own risk, supervise the printer (no "beta" wording — App Review guideline 2.2 rejects apps that call themselves beta); "I Understand & Accept" continues, "Decline" keeps the cover up with a must-accept note (no `exit(0)`)
- [x] **Fix `UIDeviceFamily` Info.plist warning** — removed from `project.yml` Info.plist properties; `TARGETED_DEVICE_FAMILY: "1,2"` build setting added instead
- [x] **`ITSAppUsesNonExemptEncryption`** — added to Info.plist via `project.yml` (`false`)
- [x] **Privacy manifest `UserDefaults` declaration** — `NSPrivacyAccessedAPICategoryUserDefaults` / `CA92.1` added to `PrivacyInfo.xcprivacy` (2026-10-04)
- [x] **Build number bumped to 2** — `CFBundleVersion: "2"` in `project.yml` (1.0 (1) already uploaded)
- [x] **App Store listing copy drafted** — `APP_STORE_LISTING.md` (name, subtitle, description, keywords, category, age rating, review notes). Screenshots still need to be captured manually
- [x] **Upload build 1.0 (2)** — archived and uploaded via `xcodebuild -exportArchive` (`method: app-store-connect`, `destination: upload`) on 2026-10-14; includes the export sheet and OctoPrint upload. `CFBundleVersion` bumped to `"3"` for the next upload (iPad UI + Apple Pencil)
- [x] **Upload build 1.0 (3)** — uploaded 2026-11-06 (multi-tool, U1, ColorMix, painting incl. supports/seam, part settings, auto-orient, background slicing). The API key route failed (an App Manager key can't cloud-sign; needs an Admin key or a local distribution certificate), so it went through the Xcode account. `CFBundleVersion` bumped to `"4"` for the next upload. Later builds (4–15) used the App Store Connect API key route (see BUILDING.md "Upload to App Store Connect")
- [x] **basic automated tests** — new `PalmSliceTests` XCTest target (hosted by `PalmSlice`, auto-attached by xcodegen); initially 15 tests (since grown to cover presets, 3MF import, file settings and per-printer slicing) covering profile Codable round-trips, built-in profile sanity, bridge-int enum uniqueness, and `GCodeParser` layer/extrusion-type parsing — all passing on `iphonesimulator`

### Model Manipulation (Plan: `Plans/model_manipulation.md`)
- [x] **Transform controls** — `ModelTransform` state (positionMM / rotationDeg / scale); `pivotNode` in `STLSceneView` applies transform live; `TransformPanelView` sheet with Move / Rotate / Scale sections (2026-04-17)
- [x] **Snap-to-face** — "Lay Flat" button in rotate section; picks largest downward-facing face via `STLMeshInfo` normals + area weighting; converts to SceneKit Euler angles via quaternion (2026-04-17)
- [x] **Fit to bed / Center / Drop to bed** — helper buttons in Move and Scale sections; "Fit to Bed" scales to 90% of bed footprint (2026-04-17)
- [x] **Interactive 3D translate gizmo** — world-aligned X/Y/Z arrows follow model; tap "Move" overlay button to enter transform mode (disables orbit); drag an arrow to translate along that axis; gizmo scales with model; "Orbit" button returns to camera control (2026-04-18)
- [x] **Multi-model** — `PlacedModel` list, per-model transforms/selection, `ModelListView`, multi-object slicing (2026-04-22); precise BVH mesh-collision (`TriangleBVH`, `PreciseIntersectionChecker`) with debounced red-highlight feedback and bed-footprint checks (2026-05-10)
- [x] **Type-in scale sizing + unit-mismatch detection** — mm-per-axis entry back-solves scale; sub-2 mm imports offered a one-tap ×1000 fix (2026-08-23)

### Infrastructure
- [x] **Proper bundleId** — `com.adickin.PalmSlice` via `bundleIdPrefix` in `project.yml` + `project.local.yml` (team ID set)
- [x] **App icon + launch screen**
