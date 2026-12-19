# Changelog

All notable changes to PalmSlice, harvested from [PROGRESS.md](PROGRESS.md) and commit history. Dates reflect when a feature was completed, not necessarily committed. Entries are grouped by date, most recent first.

## 2026-12-19

- README: removed the "Why Not Cura / Unity" section
- **Docs brought up to date.** README (features, dependencies, roadmap, U1 first prints), BUILDING (device install and App Store Connect upload steps, patch regeneration incl. `Feature/FullSpectrum`), PROGRESS (2026-11-06 onward, App Review to do), FUTURE_FEATURES, CLAUDE.md (current bridge API), `additional_notes.md` (OrcaSlicer instead of PrusaSlicer), APP_STORE_LISTING (availability: 34 territories; review status)
- Build 1.0 (15) to App Store Connect
- **Pinch to zoom no longer moves the model.** A model drag (or a gizmo rotate/scale, modifier or wipe-tower drag) used to keep going when a second finger landed, and it turned the camera gestures off, so a pinch that started on the model moved it instead of zooming. Two fingers down at once now never start a drag. A second finger landing mid-drag puts back what the drag moved, and the two fingers then zoom and slide the view. A finger and the Pencil can no longer drag at the same time

## 2026-12-18

- **Snapmaker U1 LW-PLA profiles: less stringing.** After a first U1 print strung between parts, the U1 files follow 3DLabPrint's LW-PLA settings more closely: eSUN PLA-LW at 230 °C (was 240), 0.04 mm extra length on restart, no retract on layer change, bed 56 °C; RC Plane travels at 500 mm/s (was 150), bridge flow 0.8 with thick bridges. Ender-3 S1 files unchanged

## 2026-12-17

- **Import .ini refuses a file of the wrong type.** A material `.ini` imported from the Quality picker (or a quality from the Material picker) used to add an empty profile named after the file, with nothing of the file's settings. It's now refused with a message naming the right picker, e.g. "… is a material, not a quality. Import it from the Material picker."
- **Snapmaker U1 versions of the LW-PLA extra profiles.** `extra-profiles/` now has one folder per printer: `Creality Ender-3 S1/` (the existing files) and `Snapmaker U1/`, with the eSUN PLA-LW material and the Lightweight LW-PLA and 3DLabPrint RC Plane qualities rebuilt over the U1's OrcaSlicer presets. The U1 qualities also pin gap fill, support and bridge speeds (30 / 40 / 25 mm/s) that the U1's defaults would otherwise run at 150–250 mm/s. Not yet print-tested

## 2026-11-25

- **Fill edge angle and text-aware fills.** Fill and Smart Fill show an edge-angle slider (default 30°, as in OrcaSlicer) and a "stop at" menu: **Any Edge**, **Raised Text** (stops only at inward edges, so one tap takes a raised letter's top and walls but not the surface under it) or **Engraved Text** (stops only at outward edges: a cut's walls and floor). `slicer_paint_fill` takes an `edges` argument (`SLICER_FILL_EDGES_*`)
- Fix: Fill (bucket fill) used a 90° angle that never stopped at an edge, so on an unpainted model it always filled the whole object

## 2026-11-22

- Fix: G-code thumbnails (shown on the printer's screen, e.g. the Snapmaker U1) left out colour painting, so a painted multi-colour model showed in its parts' colours only. They now draw the paint, as the 3D view does

## 2026-11-20

- **Projects and folders.** The PalmSlice folder in the Files app now holds only `Projects/` and `Models/`; the app's profile files moved out of sight to Application Support (once, never overwriting; stale files from old versions kept in `Profiles/Legacy`). A new **Project** row on the main panel opens an in-app browser of Projects: make folders to organise things, and **projects**, folders with a `.palmslice` setup recording the printer, quality and each tool's material. Opening a project restores that setup, reusing your profiles where the settings match and adding the project's copies where they don't (so a project still opens after a profile is edited or deleted, or on another device). Rename, delete and share files and folders; tap a model file to load it onto the plate
- **Export → Save to PalmSlice**: saves the G-code into the open project (or Projects), or any folder you pick, and records the setup it was sliced with. **Also Save Plate (.3mf)** is optional and off by default. Asks before replacing a file, or keeps both as "name (2)". Save to Files and Add Model now open in the project's folder (Add Model: else `Models/`)
- DEBUG launch hooks: `PALMSLICE_DEBUG_PROJECT=<path under Projects>` opens or creates a project; `PALMSLICE_DEBUG_SCREEN=projects` / `export` (with `SLICE=1`). Launch hooks now wait for the stores to load (a printer added by `PALMSLICE_DEBUG_PRINTER` was lost when the list loaded empty)

- **Full printer library in the printer picker.** Every OrcaSlicer printer (~1,000, grouped by vendor and searchable) is listed under Printer Library, not just 14 seeded built-ins. The first time you pick an untested printer, a warning explains that its settings come from the library as-is and asks you to watch the start of your first few prints. Printers you slice with move to a **Recently Used** section at the top, most recent first. A new install starts with no printers: the picker asks you to choose yours from the library (or define your own), and the main screen shows "No Printer Selected" until you do. On upgrade, seeded built-in printers you never selected or changed are removed (they're still in the library), and the selected printer counts as used
- Profiles specific to one setup are no longer built in: the eSUN PLA-LW material and the Lightweight LW-PLA and 3DLabPrint RC Plane qualities. Existing copies stay as ordinary profiles; standalone `.ini` copies are in `extra-profiles/` to AirDrop or download and import. Slice-editor help text no longer uses 3DLabPrint planes as its example

## 2026-11-15

- Builds 1.0 (13) and 1.0 (14) to TestFlight / App Store Connect
- **App Store screenshots and listing.** iPhone 6.9" and iPad 13" screenshots in `images/appstore/`, of original models from `scripts/fixtures/make_screenshot_models.py`; `APP_STORE_LISTING.md` rewritten for the OrcaSlicer engine, multi-colour, painting and Moonraker; `PRIVACY.md` mentions Moonraker uploads
- **Shaded layer preview.** Preview lines are lit by their direction, so walls coloured by filament show the model's shape instead of a flat silhouette
- Fix: on iPad the paint toolbar ran under both side panels, hiding Done; it now stays between them
- Fix: model chips scrolled under the tool buttons on iPhone; chips no longer show ".stl" / ".3mf", which wrapped onto its own line
- Fix: number fields showed "-0.00" for a value just below zero
- DEBUG launch hooks for screenshots: several models in `PALMSLICE_DEBUG_STL` ("|"), `POS` per model (";"), `ZOOM`, `COLLAPSE`, `LAYER`, `FEATURES`; `TOOL_COLOURS` now colours newly created materials
- **Support filament pickers.** On printers with more than one tool, the slice profile's Support section picks the tool for the support base / raft (`support_filament`) and for the interface (`support_interface_filament`), "Default" using whichever tool is already loaded on the layer, plus "Keep Interface Filament out of Base" (`support_interface_not_for_body`)

## 2026-11-14 (later)

- Build 1.0 (12) to TestFlight
- **Fix: rotating a model, then tapping Reset, crashed the app** (build 11, App Store / TestFlight builds only). Keeping the model on the bed re-entered its transform's setter from inside its own observer, which optimised builds turn into a trap; the observer now assigns the height directly
- **Drag a model with a finger to move it** across the bed (as the Pencil already could); models have no move arrows any more, since they only move in X and Y. Modifiers keep theirs
- The Z position no longer reads "-0"
- DEBUG: `PALMSLICE_DEBUG_ROTATE=x,y,z` rotates the first model in small steps, then taps the Rotate bar's Reset (`PALMSLICE_DEBUG_PANEL=1` opens the transform panel first)

## 2026-11-14 (bug audit fixes)

- Build 1.0 (11) to TestFlight
- **Fix: the OrcaSlicer project (.3mf) offered next to the G-code was never written** when the printer asks for thumbnails (OrcaSlicer's writer refuses a thumbnail without plate data); it's now saved without one. Found because project export failures are now reported
- **Fix: scale size fields swapped Y and Z.** Typing a depth in mm changed the height and the reverse (scale bar, transform panel and the model list's size text)
- **Fix: no layer preview for Bambu Lab printers.** The preview and summary now read OrcaSlicer's Bambu G-code tags (`; CHANGE_LAYER`, `; Z_HEIGHT:`, `; FEATURE:`, `; total estimated time:`) as well as the generic ones
- **Fix: arcs missing from the preview.** `G2`/`G3` moves (arc fitting, on in 207 bundled process presets) are drawn as short segments instead of dropped
- **Fix: Windows (CRLF) files.** An ASCII STL or `.ini` saved with Windows line endings loaded empty / as one garbage setting; `.ini` import also reads UTF-16 and Latin-1 files
- **Fix: an unreadable profile file was overwritten with the defaults.** It's now kept as `<name>.bad-<date>` and you're told; failed saves are reported too. Printer tool settings decode with defaults for missing fields, so a new field can't make saved printers unreadable
- **Models always sit on the bed**, as they slice: OrcaSlicer drops every object to the bed, so a model raised in the editor used to preview in the air and print on the bed. Z is shown, not edited; the Z move arrow and Drop to Bed buttons are gone (rotating or scaling keeps the model on the bed)
- **Fix: two quick taps could start two slices** sharing one slicer context and output file
- Fix: Cancel tapped before slicing began was ignored; Cancel while writing G-code showed an error instead of cancelling; a background-expiry cancel could reach a freed slicer context; the "Settings May Not Print Cleanly" alert could leave the slice waiting if dismissed another way
- Fix: auto-orient could turn the wrong model if the selection changed while it worked; upload progress could stay on screen after an upload; Undo stayed enabled past the 64 strokes painting keeps; failures of thumbnails, wipe tower placement, the project 3MF and painting calls are reported
- Fix: a filament colour over ~400 characters broke the slice statistics; number fields accepted "nan" and "inf"; new imports could land off a small bed (they're moved to free space on it); a custom export name with "/" or ":" made an invalid path; Arrange / stand-in colours / sub-layer profiles / model import could crash on empty or out-of-range input
- OctoPrint / Moonraker: uploads wait up to 3 minutes for the host's answer (was 15 s), form fields with line breaks no longer corrupt the request, and the API key is saved to the Keychain when typing pauses, not on every keystroke
- Migrations no longer mark themselves done when the OrcaSlicer presets failed to load, so they retry; the splash stays until the presets and profiles have loaded (at least 1 s) instead of a fixed 2 s
- Temp files are cleaned up: cleared at launch, a removed model's files are deleted (unless a copy uses them), the previous slice's output and export copies go when you slice again, and painting keeps one saved file per model instead of one per part switch
- "Save OrcaSlicer Project (.3mf)…" (was labelled PrusaSlicer)
- Performance: the G-code preview reads the file once, parses bytes without per-line strings, and shows / hides only the layers between slider positions; STL imports are read and parsed once, colour-mode changes reuse the parsed mesh; drop-to-bed, footprints and auto-orient scan each distinct vertex once; painting reads the other parts' paint once per part instead of on every brush move and draws only the paint states in use; the 3D views render on change instead of every frame; preset settings are parsed once; slice progress updates are throttled; importing and converting a model for painting run off the main thread; BVH queries don't allocate per leaf pair (none of this was profiled)
- Bridge: `SLICER_PAINT_UNDO_LIMIT`; `slicer_set_model_transform` reuses the per-object transform code; the three `.ini` line loops share one helper; `slicer_preset_name` returns a copy
- Tests: Bambu tags, arcs, CRLF G-code / STL / `.ini`, store backup, cancel before slicing and during export, empty arrange outline, long colour in statistics, file-name sanitising. Tests no longer use one developer's files: `sphere.stl` and `20mm_cube.obj` (PrusaSlicer test data) and a generated `ranges.3mf` are in `Fixtures/`; the Cub parity test runs only with `PALMSLICE_TEST_DATA` set. Each test's files go in a scratch folder removed afterwards, and the store tests use their own folder and defaults instead of the app's

## 2026-11-14

- Build 1.0 (10) to TestFlight
- **Fix: picking T3's filament froze T2 on T1's.** A tool skipped over (no filament of its own) was stored as T1's filament at that moment, so later changing T1 no longer changed it; it now keeps following T1. Tools already saved that way keep their filament
- The material editor says which tools a save changes on a multi-tool printer: "Loaded in T1, T2: changes apply to each." for your own materials, "Saving keeps your changes as your own material, loaded in T2." for an OrcaSlicer filament
- **Fix: editing a material from T2's (or T3's…) sheet loaded the result in T1.** Changing an OrcaSlicer filament saves it as your own copy, and that copy now goes in the tool whose sheet you edited it from
- Tests: `MaterialEditToolTests` (an edit for T2 leaves T1's filament alone, and the other way round; setting T3 leaves T2 following T1; which tools use a material); the copy is made by `MaterialProfileStore.keepEdit`
- **Slice panel fits the screen**: the expanded panel takes at most 75% of the window, its details scroll (sized to their content when they fit), and Slice / Export stay pinned below them, so the handle to close it is always reachable. It has a plain sheet background instead of the blur (a material's vibrancy hid secondary text and bordered buttons inside the scroll view)
- **Whole bed in view on a phone**: in portrait, the bed and sliced preview fit their field of view to the screen's width (a 45° vertical view was only ~22° wide and cropped the bed's sides, hiding the wipe tower at its back corner)
- After slicing, the status says where the prime tower is ("Prime tower: 35 × 4 mm at X 184, Y 184"); on a tool changer like the Snapmaker U1 it can be a thin strip

- **Clearer per-object filament on multi-tool printers**: the tool rows are labelled "Loaded Filaments" (what's in each tool, for the whole plate), and a "<model> prints with" tool picker for the selected model sits under them, so an object gets another filament by printing with another tool. The tool's material sheet is titled "T*n* Loaded Filament" and says it applies to every object on that tool

## 2026-11-13

- **Add modifiers** to a model (Parts & Tools → Add Modifier): a box, cylinder or sphere that changes settings (e.g. 100% infill around a screw hole) or the tool where it overlaps the model. Tap one to move and size it with the arrows in the 3D view; its detail screen sets shape, position and size (mm, in the model's frame), tool and settings. Modifiers follow the model's move, scale and rotation, and Duplicate / Fill Plate copies keep them
- A selected model's modifiers (its own and those from its file, with negative volumes and support blockers) show see-through in the 3D view
- **Fix: models with modifiers printed off their spot.** OrcaSlicer centred objects on their modifiers too, so a modifier reaching past the part moved the print (8.7 mm on a dowel bracket from Snapmaker Orca); objects are now centred on their printable parts, like the editor shows them
- "Start printing after upload" (OctoPrint / Moonraker) is off each time the upload sheet opens
- Bridge: `slicer_add_object_modifier`
- DEBUG: `PALMSLICE_DEBUG_POS=x,y,z`, `PALMSLICE_DEBUG_MODIFIER=box|cylinder|sphere`
- Build 1.0 (9) to TestFlight

## 2026-11-11 (sub-layer mixing)

- **Sub-layer mixing** for blends (on by default for new blends, a toggle in the mix editor): each layer is split into one thinner sub-layer per tool, sized like Snapmaker Orca's local-Z mixing (0.04 + share × 0.12 mm per 0.2 mm layer, within the printer's layer height limits), instead of whole layers alternating. The tool order alternates every layer, so it needs about one tool change per layer where Snapmaker Orca needs two. When a plate uses it, every object is sliced in the sub-layers (the prime tower needs matching layers), and organic tree supports print as slim trees (organic supports assume equal layer heights)
- The chairlift frame in Snapmaker Orca's grey (39% black): 2h 13m, 22.5 g, 175 tool changes, 8.9 g of prime tower, vs Snapmaker Orca's 2h 36m, 26.7 g, 353 and 13.6 g, for the same part filament
- Mix colour previews follow the sub-layer heights
- Build 1.0 (8) to TestFlight

## 2026-11-11 (later)

- **ColorMix is back** on the OrcaSlicer backend: PrusaSlicer 2.9.6's Full Spectrum virtual extruders (blends and gradients; whole objects, parts, height bands and painting) are ported into OrcaSlicer's libslic3r (`patches/orcaslicer_ios.patch`: `Feature/FullSpectrum`, region / MM-segmentation remapping, PrusaSlicer 3MF mixes), with the calibrated `prusa_fdm_mixer` colour predictor (MIT). Painting holds tools 1–8 and mixes 1–8 (OrcaSlicer stores 16 paint states). The ColorMix / mix import tests run again, plus a 70/30 blend slice on the Snapmaker U1
- **Fix: crash slicing a full plate** (e.g. Fill Plate with a painted multi-part model): identical copies are now sliced once and printed as instances (memory 2.9 → 1.9 GB peak, and faster), the slice is freed before the G-code is read back for the preview, the preview reader no longer copies every G-code line, and the app asks iOS for the increased memory limit (`com.apple.developer.kernel.increased-memory-limit`)
- Bridge: `slicer_add_object_instance`, `slicer_release_print`; the mix functions work again
- Build 1.0 (7) to TestFlight

## 2026-11-11

- **Duplicate** and **Fill Plate** for a model (Move bar, and the model's long-press menu). Copies go where there's room, 6 mm clear of the other models and the prime tower: a duplicate as near the original as it can, Fill Plate as many as fit, in rows. Placement works on each model's outline seen from above (its convex hull), so wedge-shaped parts nest. Copies share the original's files; painting one saves its own
- **Filament Use & Cost** after slicing: grams for the model, supports, prime tower and flushing, overall and per filament (with each tool's material); length; filament changes and the time spent on them; and cost. The status line shows total grams, cost and filament changes
- **Pricing:** materials have a price per kg (OrcaSlicer's `filament_cost`) and density, and printers a cost per hour (`time_cost`), added to the cost
- Slice warns about overlapping models only after the mesh check confirms it (the quick box check flagged nested copies)
- Bridge: `slicer_print_stats` (JSON from OrcaSlicer's G-code processor statistics)
- DEBUG: `PALMSLICE_DEBUG_FILL=1`, `PALMSLICE_DEBUG_SCREEN=sliceStats`
- Build 1.0 (6) to TestFlight

## 2026-11-07

- **Defaults come from OrcaSlicer, per printer.** The quality list is the selected printer's own OrcaSlicer qualities (e.g. 15 for the Snapmaker U1, 2 for the Ender-3 S1), and switching printers switches to that printer's default quality. Materials list the printer's default filament and OrcaSlicer's generic per type, with **All OrcaSlicer Filaments…** to search every compatible filament (a pick stays on the list)
- Your own qualities and materials store **only what you change** and apply it over OrcaSlicer: a quality over the printer's OrcaSlicer quality nearest its layer height (so it works on every printer), a material over its filament (or the printer's filament of its type). Editing an OrcaSlicer entry saves your copy as a new one
- Saved qualities and materials were **reset** (new `slice_qualities.json` / `materials.json`); PalmSlice's own Draft / Standard / Fine / Thick Walls / PLA / PETG / ABS / TPU are replaced by OrcaSlicer's. Lightweight LW-PLA, 3DLabPrint RC Plane and eSUN PLA-LW remain, as their changes only
- Saved copies of the built-in printers are refreshed once from their OrcaSlicer presets (they still carried PrusaSlicer's start G-code and limits), keeping name and verified state
- DEBUG: `PALMSLICE_DEBUG_SCREEN=qualityPicker` / `materialPicker`

## 2026-11-06

- **Slicing engine moved from PrusaSlicer 2.9.6 to OrcaSlicer 2.4.2** (branch `orcaslicer`; the PrusaSlicer version is on `PrusaSlicerVersion`). libslic3r is built from OrcaSlicer (`scripts/13_orcaslicer.sh`, `13b_orca_deps.sh`, `14_orca_libslic3r.sh`, `patches/orcaslicer_ios.patch`) into `~/ios-sysroot-*/orca`; the PrusaSlicer-only build steps are gone. The bridge keeps its C API
- **OrcaSlicer's vendor profiles** (1,001 printers, incl. a native Snapmaker U1) replace the PrusaSlicer `.ini` bundles and PalmSlice's own U1 bundle; `scripts/15_orca_profiles.sh` copies them into `app/PalmSlice/OrcaResources` (generated, not committed). Built-in printers point at the OrcaSlicer presets (the CR-10 becomes the CR-10 V2, which OrcaSlicer has)
- Profiles use **OrcaSlicer setting names**. Saved printer / material / slice profiles are migrated once on launch (`OrcaMigration`); PrusaSlicer `.ini` files, PrusaSlicer 3MF projects and their per-object settings are read through a PrusaSlicer → OrcaSlicer key translation in libslic3r. A material's bed temperature applies to every OrcaSlicer plate type; the slice starts on the printer's default plate
- **ColorMix (mixes) is not available** on the OrcaSlicer backend: the Mixes button is hidden and a file's mixes import as the object's own tool. Colour painting is limited to 16 tools (OrcaSlicer's limit)
- New import formats via OrcaSlicer: DRC, PLY and USD/USDZ (through ModelIO)
- Fixes found along the way: the bridge now sizes multi-tool settings like OrcaSlicer's GUI (filament map, per-filament values, purge volumes computed from filament colours, `filament_self_index` — without it every tool printed at tool 1's temperature); uninitialized `Print` members (`m_isBBLPrinter`, plate origin) are set; Boost's ABI defines are now used everywhere (the cause of the old Boost.Filesystem empty-path workaround)
- Build 1.0 (4) — the first on OrcaSlicer — uploaded to App Store Connect (via the App Store Connect API key, Xcode's account sign-in had expired); `CFBundleVersion` bumped to 5
- Build 1.0 (3) uploaded to App Store Connect; `CFBundleVersion` bumped to 4

## 2026-11-01

- **Support and seam painting**: paint mode has Colour / Supports / Seam. Supports and Seam paint Enforce / Block (or Seam Here / No Seam) and Erase, with the brush and both fills, drawn blue / red while painting. Saved into the object's native 3MF (`supported_facets` / `seam_facets`), read back on import and shown in Parts & Tools. Paint is now offered on single-tool printers (supports and seam only), with a hint when supports are off. Bridge: `slicer_paint_begin_layer`, `SLICER_PAINT_*`, `slicer_imported_volume_painted_layers`
- **Part Settings** (Settings button in the 3D view, or long-press a model): any setting a part can have (PrusaSlicer's per-object and per-region keys, `slicer_object_setting_keys`) for the whole part and for height ranges, over the slice profile and the part's file settings. `slicer_set_object_file_settings` can now be called more than once; overlapping height ranges are split, later settings winning
- **Reset to Default** in the printer, slice profile and material editors for saved copies of built-ins (slice profiles and materials now remember their built-in, `builtInName`)
- **Auto-Orient** in the rotate bar and the transform panel: tries the axes, the largest flat areas and 200 even directions, scoring overhang area, bed contact and height
- **Haptic feedback** when a slice finishes (success) or fails (error). **Long slices keep running in the background**: every slice gets a short grace period, and on iOS 26 a slice still running after 4 s becomes a continued-processing task with the system's progress UI (`SliceActivity`, `BGTaskSchedulerPermittedIdentifiers`). A slice that ends while the app is in the background **posts a notification** with the print time and filament (or the error); notification permission is asked the first time a slice runs past 4 s
- Fix: rotated models that aren't boxes floated above the bed when sliced (the bridge dropped them using their unrotated bounding box); objects are now put on the bed with libslic3r's `ensure_on_bed`
- Fix: drop to bed, the overlap checks and Lay Flat used a different Euler order from SceneKit, so models rotated about several axes could sink into or float above the bed, overlaps were misjudged, and Lay Flat could tip the model the wrong way
- DEBUG: `PALMSLICE_DEBUG_SCREEN=partSettings`
- The app remembers the last printer, slice profile and (tool 1's) material across launches; tools 2+ already were. A remembered profile that has been deleted falls back to the default
- **Painting camera**: in paint mode a one-finger drag that starts off the model turns the view, two fingers move it, and pinch zooms while moving
- Fix: painting an STL model drew the paint offset from the model (below it) and the brush often painted nothing. Reloading the object's native 3MF moves its offset from the volume onto the instance; paint sessions now use instance × volume as the display frame (`PaintingTests.testBrushOnImportedSTLStaysInDisplayFrame`)
- Fix: the first material picked for a tool after switching printers went to tool 1 (the picker sheet now carries its tool)
- Fix: slicing crashed when a model's paths ran into the wipe tower (or another model). `Print::export_gcode` writes the conflict into its result without a null check, so `slicer_export_gcode` now passes one; the conflict is reported by `slicer_path_conflict` and a **Paths Collide** alert names the model and height (`SnapmakerU1Tests.testModelOverlappingWipeTowerDoesNotCrash`)
- Painting: a stroke the first finger began is taken back when a second finger arrives (pan / pinch), without leaving a redo step (`slicer_paint_cancel_stroke`); the Pencil no longer drags models or the wipe tower while painting

## 2026-10-31

- **Painting on the phone**: the paint controls open where the Position / Rotation / Scale fields go instead of under the slide-up panel, and starting to paint collapses the panel. Tapping Paint again ends painting
- Tools that would show the same colour as an earlier tool (e.g. a tool still using tool 1's material) get a distinct stand-in colour in the 3D view, painting, badges and mix previews, so paint stays readable. Slicing still uses each material's own colour

## 2026-10-29

- **Multi-colour printing on multi-tool printers.** 3MF / OBJ / AMF objects are now imported natively instead of being flattened to one mesh: parts, modifiers, negative volumes and support blockers, each part's tool, PrusaSlicer colour painting and ColorMix mixes all survive. Each imported object keeps a native copy (`<i>.3mf`, written with libslic3r's `store_3mf`) next to its display STL; slicing adds it with `slicer_add_model_object`. Tool numbers are stored printer-independently (1–99 physical, 101+ = Mix 1, 2, …) and converted to libslic3r's numbering when slicing, so switching between e.g. a 5-tool XL and a 4-tool U1 never renumbers paint. A file's mixes join the session's, reusing an identical mix's number
- **Tools per object, part, modifier and height.** A tool badge on each model opens **Parts & Tools**: the object's tool, each part's tool (or Default), modifiers that set a tool, painted parts with their painted tools, and **Colour by Height** bands (also from the sliced preview: "Tool from here"). The 3D view tints parts by tool colour, draws modifiers that set a tool see-through, and shows any other volume on request. Turning a file's settings off removes settings-only modifiers but keeps tools
- **One material per tool.** Multi-tool printers show a tool strip (T1…Tn) instead of one material row; tools the plate doesn't use say so. Each tool's filament preset and material go into libslic3r's per-extruder settings (`slicer_apply_tool_settings` / `slicer_apply_tool_preset`). Materials have a **colour** (`filament_colour`) used for tints, the preview and mix colours
- **Wipe tower** on the bed (estimated before slicing, exact after), draggable; Multi-Material section in the slice profile (wipe tower, width, brim, bridging, wipe into infill/objects, ooze prevention). PrusaSlicer 2.9 keeps the tower's position on the model: `slicer_set_wipe_tower_position`
- **Preview by tool**: "Colour by Feature | Tool"; the wipe tower has its own feature colour; the status shows filament per tool and the number of tool changes (`GCodeSummary`)
- **Snapmaker U1** built-in printer (untested on hardware) from PalmSlice's own vendor bundle `profiles/PalmSlice.ini`, generated from OrcaSlicer's Snapmaker profiles by `scripts/profiles/make_palmslice_bundle.py` (0.08 / 0.12 / 0.16 / 0.20 / 0.28 print presets, Generic PLA / PETG / TPU). Start, end, tool change and layer G-code ported to PrusaSlicer's macro language; only used tools are fed and flow-calibrated. `12_vendor_profiles.sh` copies the bundle in
- **G-code thumbnails** (e.g. the U1's 48×48 and 300×300 PNGs): rendered offscreen with SceneKit and embedded through libslic3r's thumbnail callback (`slicer_enable_thumbnails`, `slicer_thumbnail_sizes`, `slicer_set_thumbnail`). The iOS build of `GCode/Thumbnails.cpp` (`patches/Thumbnails_ios_stub.cpp`) now has upstream's PNG encoder and thumbnail-list parser; it used to return nothing, which silently dropped all thumbnails
- **Moonraker uploads** for Klipper printers (Mainsail / Fluidd / Snapmaker U1): Printer Connection picks OctoPrint or Moonraker (API key optional), browses and creates folders, uploads and optionally starts the print, and shows the printer's current job with Cancel
- **ColorMix**: a **Mixes** sheet to make blends (2–3 tools with shares) and gradients (stops and an optional height range) with PrusaSlicer's predicted colour, and **Suggest Mixes** (distinct 2- and 3-tool blends of the loaded filaments, by CIEDE2000). Mixes appear wherever a tool is picked; a hint suggests 0.08–0.12 mm layers when a mix is used with thicker ones. Bridge: `slicer_set/get_virtual_extruders`, `slicer_mix_color`, `slicer_color_delta_e`
- **Painting**: a Paint button in the 3D view paints the selected model's parts with a tool or mix (one finger or the Pencil; two fingers turn, pinch zooms): Brush (with a "through" option), Smart Fill, Fill, Erase, undo/redo, Clear Part. Paint from desktop 3MFs is drawn too, and painted models get a badge. Bridge: `slicer_paint_*` (libslic3r's `TriangleSelector`)
- **Save PrusaSlicer Project (.3mf)** in Export: the plate as placed, with parts, tools, painting, mixes and settings, for desktop PrusaSlicer
- Spike: ColorMix slices on iOS; the reference slice of a ColorMix 3MF resolves mixes to physical tools only (`ColorMixTests`). New tests: `NativeImportTests`, `ToolMaterialsTests`, `SnapmakerU1Tests`, `PaintingTests`, `GCodeToolTests`; the Cub parity test now uses the native path. Hand-made fixtures `colormix.3mf` and `parts.3mf` come from `scripts/fixtures/make_3mf_fixtures.py`
- Build: `10_libslic3r.sh` always configures from an empty build directory (re-running `cmake` with `-DCMAKE_CXX_FLAGS` on an existing one dropped the toolchain's `-fvisibility=hidden`, which made the app's link fail on unused SLA code); `02_prusaslicer.sh` re-copies changed stub sources
- DEBUG builds: `PALMSLICE_DEBUG_PRINTER=<preset>`, `PALMSLICE_DEBUG_TOOL_COLOURS=#…,#…`, `PALMSLICE_DEBUG_SLICE=1`, and `PALMSLICE_DEBUG_SCREEN=parts|paint`
- Plan for multi-tool printing, Snapmaker U1 support, ColorMix (Prusa's layer-alternating colour mixing, already in our libslic3r 2.9.6) and painting colours onto the model: [Plans/u1_colormix.md](Plans/u1_colormix.md), with a handoff for starting the work in [Plans/u1_colormix_handoff.md](Plans/u1_colormix_handoff.md). `FUTURE_FEATURES.md`'s multi-extruder entry points to it

## 2026-10-24

- Docs brought up to date: README feature list and roadmap (3MF settings, vendor presets, All Settings, `.ini`, OctoPrint, iPad/Pencil; 3MF settings are no longer "ignored"); BUILDING step count (22 steps, 0–21), friction-table step numbers and project layout; App Store listing and `PRIVACY.md` mention 3MF/OBJ/AMF and `.ini` files; `PROGRESS.md` notes which early bridge calls and the single adhesion setting were later replaced; `additional_notes.md` API notes refreshed; old "SlicePal" name replaced in `Plans/`
- cereal (BSD-3-Clause) added to the third-party licenses in `LICENSE.md` and the About screen
- Build scripts find the repo from their own location instead of a hardcoded `~/work/IosSlicer`, so the checkout can live anywhere; `BUILDING.md`'s "Updating PrusaSlicer" commands use repo-relative paths
- `BACKLOG.md` removed (it only pointed at `FUTURE_FEATURES.md`); App Store keywords drop the "prusa" trademark (now "3mf")
- Fix: `project.local.yml.example` set the Team ID on a nonexistent `SlicePal` target (now `PalmSlice`); `build.sh` told you to open `IosSlicer.xcodeproj` (now `PalmSlice.xcodeproj`)

## 2026-10-22

- **Repository moved to https://github.com/adickin/PalmSlice.** The About screen's source, license and privacy links, `PRIVACY.md` and the App Store listing URLs point there
- **Profile screens no longer mention PrusaSlicer.** The section at the bottom of each printer, material and slice editor is now **Defaults** ("Based On", "Choose Different Defaults…", "Use the Printer's Defaults", All Settings, "Export .ini"); a changed setting's reset is **Use Default**; "+" menus read **From Default Slice Settings… / From Default Filaments… / From Printer Library… / Import .ini…**; help text says "the default" instead of "PrusaSlicer's default". The About screen still credits PrusaSlicer/libslic3r
- Docs: `PROGRESS.md` To Do lists only outstanding work (finished items moved to Completed); `FUTURE_FEATURES.md` drops items that are done (extra speeds, seam position and per-feature widths are in All Settings; vendor `printer_model` placeholders; more built-in printers), merges the reset items, rewrites multi-extruder, and adds **Settings for one part**

- **Importing a 3MF that carries print settings asks whether to use them.** "Use File's Settings" adds (or selects) the file's slice profile and material; "Keep My Profiles" leaves yours. Not asked when they're already selected, so importing more parts of the same project doesn't repeat the question. A same-named profile with different settings is added as "name (2)" instead of reusing the wrong one. The printer profile is never changed; the part's own settings from the file apply either way
- **Skirt, brim and raft are independent**, as in PrusaSlicer: skirt loops (0 = off), brim type including None, raft layers (0 = off), in any combination. Profiles saved with the old single adhesion choice keep just that one switched on

- **PrusaSlicer .ini import and export.** "+" in the printer, material and slice profile lists has **Import PrusaSlicer .ini…**: a flat exported config (File > Export > Export Config) becomes one profile, named after its preset; a config bundle imports every preset of that type, resolving `inherits` (another preset in the bundle, or a PrusaSlicer system preset, which becomes the profile's base). Each editor's PrusaSlicer section has **Export PrusaSlicer .ini**: the profile's complete settings, preset values included, for desktop PrusaSlicer's Import Config

- **3MF files keep their per-part PrusaSlicer settings.** Overrides for the whole part, overrides for height ranges (e.g. a 3DLabPrint aileron's solid end caps, or a two-wall first layer) and variable layer heights are imported with each part and applied on top of the profiles when slicing. Parts carrying them get a badge (model strip on iPhone, sidebar on iPad; also in the touch-and-hold menu) that opens **Settings from File**: what the file sets, in plain language, a switch to turn them off, and a warning when a tilted part makes the height-based ones not line up (they're skipped then; a Z scale stretches them)
- **Create Profiles from This File**: adds the slice profile and material a 3MF was set up with (e.g. "0.3 mm 3DLabPrint" / "3DLabPrint PolyLight 1.0 LW-PLA"), with every one of its settings, and selects them; selects the existing ones if already added
- Verified against the 3MF projects themselves: four Piper J-3 Cub parts imported the PalmSlice way produce the same layer heights and filament use (to 0.001%) as slicing the project directly
- Fix: a single-object 3MF lost its stored settings when renamed after the file
- Bridge: `slicer_imported_object_settings`, `slicer_imported_project_settings`, `slicer_set_object_file_settings`; test-only `slicer_reference_slice_3mf`. Test data for the Cub tests lives in `~/ios-sources/test-data/PS_3MF` (tests skip without it); the simulator can't read `~/Downloads` (macOS privacy protection)

- **All Settings screen** in every printer, material and slice editor: all ~150–300 PrusaSlicer settings of that type, grouped by PrusaSlicer's categories with its labels, units and help text, searchable, with "Changed Only" and expert-level filters. Each value is checked by libslic3r before it's accepted; "Use Preset Value" undoes a change. The editor also shows which PrusaSlicer preset the profile is based on, and slice/material profiles can change it ("Change Base Preset…")
- **New profiles start from PrusaSlicer.** "+" in the slice/material lists: **New Profile** is filled in from the PrusaSlicer preset for the selected printer; **From PrusaSlicer Preset… / Filament…** lists the presets compatible with it. Printers: **From PrusaSlicer Library…** (searchable, ~1,000 printers, added as untested) or **Custom Printer**
- **Built-in printers are generated from their PrusaSlicer presets** (`BuiltInProfiles.swift`: ~930 lines of hand-copied data → 70). Fixes left over from the hand copies: Prusa start G-code uses `[printer_model]` again, and Creality beds keep their real outline (e.g. Ender-3 S1 X 5–215 mm, not 0–215). Copies already saved on a device keep their values
- Profile stores load after the vendor presets (during the splash); if the presets ever fail to load, printers aren't reseeded as an empty list
- Bridge: `slicer_setting_info` (a setting's type, label, category, units, help text and choices from libslic3r's option definitions)
- DEBUG builds: `PALMSLICE_DEBUG_SCREEN=<screen>` opens a screen at launch for simulator screenshots (`DebugScreen.swift`)

- **Profiles convert losslessly to and from PrusaSlicer settings** (`ProfileSettings.swift`). Each printer / material / slice profile is its typed fields plus `extraSettings`: any other PrusaSlicer setting, in PrusaSlicer's .ini format. Values the typed fields can't hold exactly (a speed given as a percentage, a "grid" support style, a bed that starts at X = 5 mm, …) are kept verbatim until that field is edited. Tests import real Creality print, filament and printer presets and check they slice to byte-identical G-code
- **One settings path.** Slicing applies the PrusaSlicer presets, then each profile as `key = value` text through `slicer_apply_settings`, which libslic3r validates. The struct-based `slicer_apply_printer_config` / `_material_config` / `_slice_config` bridge functions are gone. Slice and material profiles can name their own base PrusaSlicer preset (`basePreset`)
- **Material retraction follows PrusaSlicer's model.** New **Set Retraction Here** switch: on (the default, and how existing materials behave) overrides the printer's retraction; off uses the printer's own, as most PrusaSlicer filaments do
- Fix: slicing with only a print preset applied (no PalmSlice slice profile) no longer hangs on a zero layer height

- **Slices now start from PrusaSlicer's own presets.** PrusaSlicer's vendor profile bundles ship in the app (3.2 MB, 32 vendors, ~1,000 printers) and load at launch with libslic3r's `PresetBundle`. Each slice applies the printer's PrusaSlicer preset, its default print preset and a matching filament preset first, then the PalmSlice printer / material / slice profiles on top. Settings PalmSlice doesn't expose (about 150) previously fell back to libslic3r's bare defaults; they now match PrusaSlicer. For the Ender-3 S1 that means, among others: no extra perimeters on overhangs, small areas no longer forced solid, thin walls off, 0.1 mm elephant-foot compensation, nearest seam, 0.85 bridge flow, objects labelled in the G-code
- Built-in printers are linked to their PrusaSlicer printer presets (0.4 mm nozzle variants). Custom printers use the Ender-3 S1's print and filament presets but never its printer settings
- Materials gain a **Type** (PLA, PETG, ABS, FLEX, …) which picks the matching PrusaSlicer filament preset. Saved PETG/ABS/TPU built-ins are typed automatically
- Material retraction now also sets PrusaSlicer's filament retraction overrides, so a vendor filament preset can't silently replace it
- Line Width / First Layer Line Width of 0 now keep PrusaSlicer's value for the printer instead of libslic3r's auto width
- Vendor-preset features PalmSlice can't support are always off: binary G-code (Prusa MK4/MINI), post-processing scripts, embedded thumbnails
- New bridge API: `slicer_presets_load`, `slicer_preset_*` (list, settings, compatibility), `slicer_apply_preset`, `slicer_apply_settings` (PrusaSlicer `key = value` text, validated by libslic3r) and `slicer_get_setting`
- Build step 21 `12_vendor_profiles.sh` copies the vendor bundles for the pinned PrusaSlicer tag. New tests: preset loading, every built-in printer slicing from its preset, and a drift test that fails if any setting PalmSlice doesn't control differs from the vendor preset

## 2026-10-21

- New built-in slice profile **3DLabPrint RC Plane (LW-PLA 0.3 mm)**, following 3DLabPrint's PrusaSlicer guide: 1 wall, no top/bottom layers, 0% infill, Even/Odd slicing, Classic walls, outer wall first, 0 gap-closing radius, 0.42/0.44 mm line widths, 40 mm/s walls, 20 mm/s first layer. For 3DLabPrint plane parts only
- Slice profiles gain **Wall Generator** (Arachne/Classic) and **Outer Wall First** under Walls, and a new **Advanced** section with **Slicing Mode** (Regular/Even-Odd), **Gap Closing Radius** and **Line Width** / **First Layer Line Width**. Defaults match PrusaSlicer, so existing profiles slice as before
- Saved slice profiles now load even when a newer app version adds settings (missing settings take their defaults), instead of being discarded and reseeded
- **eSUN PLA-LW** material retuned to 3DLabPrint's LW-filament settings: 50% flow, 0.01 mm retraction, fan up to 50% when a layer takes under 10 s; still 240 °C. Installs with an unedited copy get the new values automatically
- **Ender 3 S1:** the PrusaSlicer vendor profile, now named **Creality Ender-3 S1**, was print-tested and is the Verified built-in. The app's original hand-written "Ender 3 S1" profile is removed, including from existing installs (one-time migration)
- Printer picker: removed drag-and-drop between Verified and Untested (it didn't work in the list). Use a right swipe or touch-and-hold → Mark Verified / Mark Untested; the Untested footer now says so
- **Slicing engine updated to PrusaSlicer 2.9.6** (from 2.9.4, Nov 2025). Mostly SLA / multi-material work upstream; FFF-relevant fixes include bridge anchoring and cooling slowdown. All 14 built-in printer profiles and the 3MF import tests slice cleanly; G-code output is within 0.01% of 2.9.4's
- Build chain pins upstream versions: `PRUSA_TAG` (`version_2.9.6`) and `LIBBGCODE_COMMIT` in `scripts/common.sh`. Step 02 refuses to build a different PrusaSlicer checkout; step 17 checks out the pinned LibBGCode commit (previously both cloned whatever `main` was)
- iOS patch updated for 2.9.6: libslic3r now links the new `prusa_fdm_mixer` and `sla_time_estimate` libraries (installed by step 18, added to `OTHER_LDFLAGS`); the `sla_time_estimate_app` CLI is skipped on iOS
- Build fixes found during the update: step 18 now fails on a compile error instead of installing a stale `libslic3r.a`; stale CMake caches pointing at a removed SDK (which silently built Mac Catalyst objects) are wiped automatically; Clang 19's new template-keyword error in Boost/CGAL headers is suppressed; step 20 verifies the XCFramework was actually created
- `BUILDING.md`: new "Updating PrusaSlicer" procedure

## 2026-10-18

- First-launch notice reworded as **"Before You Print"** (sliced output can contain errors, use at your own risk, supervise the printer) with no "beta" wording — App Review guideline 2.2 rejects apps that describe themselves as beta. Listing's "BETA NOTE" renamed "PROFILE NOTE"
- New built-in material **eSUN PLA-LW (Lightweight)** for foaming lightweight PLA: 240 °C all layers, 60% flow, 0.8 mm retraction, part fan mostly off (from eSUN's guidance and 3DLabPrint's thin-wall FAQ). Untested
- New built-in slice profile **Lightweight LW-PLA (0.2 mm)** to pair with it: 2 walls, 3 top/bottom layers, 10% gyroid, 45 mm/s with no first-layer slowdown, 150 mm/s travel
- App updates now deliver newly added built-in material and slice profiles to existing installs (previously only fresh installs got them). Each is offered once, so a deleted built-in doesn't return
- First-launch disclaimer: removed the developer liability bullet. **Decline** no longer quits the app (`exit(0)`, which App Review rejects); it keeps the disclaimer up with a note that the terms must be accepted to use PalmSlice

## 2026-10-17

- **3MF, OBJ and AMF import** (file picker and drag-and-drop), alongside STL. Each object in the file becomes its own model, named from the file, with its rotation/scale baked in and the file's plate layout kept. Print settings embedded in 3MF/AMF files are ignored. New bridge call `slicer_import_model_file` uses libslic3r's format loaders directly (not `FileReader`, which would link the OpenCASCADE-dependent STEP loader)
- Fixed picking a non-STL file silently adding an invisible, empty model: unsupported extensions and unreadable meshes now show an error alert
- "Add STL" buttons renamed "Add Model"; the meters-vs-millimeters prompt only appears for unitless formats (STL, OBJ)
- `ModelImporterTests`: 3MF names/rotation/layout, AMF, OBJ, corrupt file, and convert-then-slice of two 3MFs (fixtures in `app/PalmSliceTests/Fixtures/`)

## 2026-10-16

- iPad: the 3D view now runs edge to edge behind the Models and Slice columns, which are translucent dark glass (always dark, to match the viewer) instead of opaque grey/black panels; the floating portrait panels use the same glass
- Build number bumped to 3 for the next TestFlight upload
- **iPad layout**: on regular-width screens the viewer gets a **Models** column (model list with sizes, swipe/long-press to remove, plus the full Move / Rotate / Scale form inline) and a **Slice** column (output filename, profiles, status, Slice / Export, About). Columns dock beside the viewer when the window is ≥ 1000 pt wide and float over it one at a time when narrower (iPad portrait); Slide Over and narrow Split View fall back to the phone layout. Toolbar buttons show/hide each column
- iPad drag-and-drop: drop STL files from Files onto the viewer to import them. Keyboard shortcuts ⌘O (add STL), ⌘R (slice), ⌘E (export)
- **Apple Pencil**: Pencil drags models across the bed and drags gizmo handles while fingers orbit the camera; double-tap / squeeze cycles Move → Rotate → Scale (respects the system "Ignore" setting); Pencil hover (M2+ iPads) and trackpad pointer highlight the gizmo handle under the tip
- Fixed **Center on Bed** zeroing the model's height instead of centring it front-to-back (a rotated model could sink into the bed), and the Drop to Bed fallback resetting front/back position instead of height
- Transform action buttons (Center on Bed, Drop to Bed, Lay Flat, Fit to Bed, Reset) stay on one line instead of wrapping
- Debug builds: `PALMSLICE_DEBUG_STL` environment variable auto-imports an STL at launch for scripted simulator screenshots
- `FUTURE_FEATURES.md`: new Apple Pencil roadmap, led by paint-on supports and paint-on seams

## 2026-10-14

- Fixed the Export button opening a blank sheet: the share sheet was presented with `.sheet(isPresented:)` and read the exported URL before it was set. Export is now driven by `.sheet(item:)`
- New **Export G-code** sheet: rename the file before saving, then **Save to Files…** (choose any folder in Files / iCloud Drive), **Share…**, or **Send to OctoPrint…**. Export no longer silently copies into the app's Documents folder
- OctoPrint integration (`OctoPrintClient.swift`): set the server address and API key once (key stored in the Keychain, with a Test Connection button), browse the server's folders, create new folders, and upload into any of them with a progress bar. Optional "select after upload" and "start printing after upload" toggles. Verified against OctoPrint 1.11.8
- Info.plist: added `NSLocalNetworkUsageDescription` and ATS `NSAllowsLocalNetworking` (plain HTTP allowed only to local hosts). README, `PRIVACY.md`, and `APP_STORE_LISTING.md` updated — the app is no longer network-free
- About screen no longer claims the app makes no network requests; it now mentions the optional OctoPrint upload
- TestFlight build 1.0 (2) uploaded to App Store Connect

## 2026-10-04

- New app icon (pickup truck on a printer bed, replacing the boat) — also applied to the launch/splash image and `images/PalmSliceAppIcon.PNG` — cut out of its white rounded-square backing and filled to full-bleed 1024×1024 like the previous icon
- Slice and Export are now separate steps: **Slice** writes G-code to a temp file and automatically opens the layer preview; **Export G-code** (shown after a slice completes, in both the collapsed bar and expanded panel) copies it to Documents and opens the share sheet. Button reads **Re-slice** once a slice exists
- 8 more untested printer profiles imported from PrusaSlicer's vendor library: Creality Ender-3, Ender-3 S1 (PrusaSlicer vendor version, alongside the hand-authored verified one), Ender-5, Prusa MK4, Elegoo Neptune-3 Pro, Sovol SV06, Voron 2.4 350
- Added `PrinterProfileSliceTests`, which slices a sample model with every built-in printer profile; all 14 pass. It exposed an empty `M862.3 P ""` model check in the Prusa profiles (the bridge doesn't set `printer_model`), so MK3S+, MINI+ and MK4 now hardcode their model name
- Fixed generated G-code filenames (and the live filename preview) including the imported STL's temp-copy UUID prefix; they now use the model's original name
- Privacy manifest now declares `UserDefaults` (reason `CA92.1`); build number bumped to 2; `APP_STORE_LISTING.md` added with draft App Store Connect copy

## 2026-09-12

- Printer profile library expanded with 6 profiles imported from PrusaSlicer's bundled vendor library (Prusa i3 MK3S+, Prusa MINI+, Creality Ender-3 V2, Creality CR-10, Anycubic i3 Mega, Artillery Sidewinder X1) — bed size, max print height, G-code flavor, and start/end G-code pulled from the actual PrusaSlicer `.ini` profiles
- Printer picker now splits profiles into "Verified" (tested on real hardware — Ender 3 S1 only) and "Untested" sections; selecting an untested profile shows a warning alert before it becomes active. Profiles can be promoted/demoted between sections by dragging, a leading swipe action, or a context menu
- `ProfileStore` now merges newly-added built-in profiles into an existing user's saved profile list on load instead of only seeding them on first install, without touching profiles the user has already customized
- Live output filename preview — the output filename field's placeholder shows the exact `.gcode` name that will be saved (model name + layer height + infill %) instead of a generic "(auto)" label; naming logic shared between the preview and the actual save path via `autoOutputStem()`
- First-launch EULA — beta-software / no-liability disclaimer shown once via `hasAcceptedEULA`; Accept continues, Decline exits the app
- About & Licenses moved to a floating (i) button in the bottom-right corner, above the collapsed slice panel
- README "Tested Printers" section added, listing real-world print validation (Ender 3 S1)

## 2026-09-01

- TestFlight build 1.0 (1) archived, signed, and uploaded to App Store Connect
- App Store Connect app record created (bundle ID `com.adickin.PalmSlice`)
- Privacy policy added (`PRIVACY.md`) — the app collects no data
- In-app About/Credits screen (`AboutView.swift`) — links to source repo, AGPL-3.0 license, privacy policy, and third-party license table
- `PalmSliceTests` XCTest target added — 15 tests covering profile Codable round-trips, built-in profile sanity, bridge-int enum uniqueness, and gcode parsing

## 2026-08-19

- Device (non-simulator) build confirmed working — `build_device.sh` populates `~/ios-sysroot-dev`; `libslic3r.xcframework` carries both `ios-arm64` and `ios-arm64-simulator` slices; Debug and Release both build clean for the `iphoneos` SDK

## 2026-04-18

- Interactive 3D translate gizmo — world-aligned X/Y/Z arrows follow the model; "Move" overlay button enters transform mode; drag an arrow to translate along that axis

## 2026-04-17

- Transform controls — `ModelTransform` state (position/rotation/scale) with a `TransformPanelView` sheet (Move / Rotate / Scale sections)
- Snap-to-face ("Lay Flat") — picks the largest downward-facing face via mesh normals + area weighting, converts to SceneKit Euler angles via quaternion
- Fit to bed / Center / Drop to bed helper buttons

## 2026-04-15

- Print time + filament estimate parsed from PrusaSlicer's gcode comments, shown in the status row
- Wireframe toggle for the 3D viewer
- Overhang highlight color mode (red/orange/yellow by downward-facing angle)
- Face normal color mode (normal XYZ mapped to RGB)
- Layer preview — full PrusaSlicer gcode parser (`GCodeParser.swift`) with a layer slider and per-extrusion-type line colors
- Material Profiles — `MaterialProfile` (filament, temperatures, retraction, cooling/fan), `MaterialProfileStore`, built-in PLA/PETG/ABS/TPU profiles, editor and picker UI, `slicer_apply_material_config()` bridge call

## 2026-04-13

- Slicing Profiles — `SliceProfile` (layers, walls, infill, speed, supports, adhesion), built-in Draft/Standard/Fine profiles, editor/picker/help UI, `slicer_apply_slice_config()` bridge call
- Printer Profiles — `PrinterProfile` (machine, printhead, per-extruder), built-in Ender 3 S1 profile, editor/picker UI, `slicer_apply_printer_config()` bridge call

## Foundational

Build chain, PrusaSlicer patches, and the original v1 app prototype — no longer individually dated, see [PROGRESS.md](PROGRESS.md) for the full itemized list.

- Full iOS cross-compilation of the dependency chain (Boost, TBB, CGAL, GMP, MPFR, Qhull, LibBGCode, Clipper2, zlib, libpng, expat, nlohmann/json, cereal, heatshrink) and libslic3r itself, packaged as an XCFramework
- PrusaSlicer patched with a `SLIC3R_IOS` CMake option gating out CURL/OpenGL/GLEW/NLopt/OpenVDB/Z3/JPEG, plus stub source files and headers so the FDM path builds without them
- SwiftUI single-screen prototype: C bridge (`slicer_bridge.h`/`.cpp`), STL load from bundle, hardcoded-settings FDM slicing, G-code export to Documents + Share Sheet + Files app integration
- Real STL file picker, slicing progress indicator, cancellation, and error alerts
- SceneKit 3D viewer (`STLParser.swift`, `STLSceneView.swift`) with orbit-turntable camera, print-bed grid, and XYZ axis gizmo
