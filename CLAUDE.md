# CLAUDE.md — PalmSlice

Guidelines and context for AI-assisted development on this project.

## Project Summary

iOS on-device 3D printing slicer. Embeds libslic3r (OrcaSlicer's C++ core) as a static library, wrapped by a thin C bridge, consumed by a SwiftUI app. No cloud, no network, all slicing runs on-device.

This project is entirely AI-written. See README.md for the app overview, BUILDING.md for build, device-install and App Store upload instructions, PROGRESS.md for feature status, FUTURE_FEATURES.md for what's next, CHANGELOG.md for change history, APP_STORE_LISTING.md for the store listing, and additional_notes.md for extra build reference.

## Key Paths

| Path | Purpose |
|------|---------|
| `~/ios-sysroot-sim/` | All cross-compiled deps (static `.a` + headers) |
| `~/ios-sysroot-sim/orca/` | OrcaSlicer's libslic3r + the deps only it needs (`ORCA_PREFIX`) |
| `~/ios-sources/OrcaSlicer/` | Full OrcaSlicer tree (patched by `patches/orcaslicer_ios.patch`) — libslic3r lives at `src/libslic3r/` |
| `scripts/common.sh` | Shared env vars — read this before touching any build script |
| `app/project.yml` | xcodegen spec — source of truth for Xcode build settings |
| `BUILDING.md` | Full build steps, prerequisites, and Xcode setup |
| `CHANGELOG.md` | Change history — see Workflow below for when to update it |

## Build System

- Steps are numbered scripts in `scripts/`. Each is idempotent via a sentinel file (typically a `.a` in `~/ios-sysroot-sim/lib/`).
- To force a rebuild of a step, delete its sentinel and re-run. E.g.: `rm ~/ios-sysroot-sim/orca/lib/libslic3r.a && bash scripts/14_orca_libslic3r.sh`
- After any change to `app/project.yml` run `xcodegen` from the `app/` directory before building in Xcode.
- After any change to libslic3r or its deps, re-run `scripts/11_xcframework.sh` to update the XCFramework headers.
- Primary target: **SIMULATORARM64** (iPhone Simulator on Apple Silicon), via `build.sh`. Device build (`PLATFORM=OS64`) also works, via `build_device.sh` → `~/ios-sysroot-dev`.

## C Bridge (`app/PalmSlice/slicer_bridge.h/.cpp`)

The only interface between Swift and C++. Swift cannot call C++ directly.

Core of the API (the header has ~100 functions: import, painting, mixes, presets, modifiers, stats):
```c
SlicerHandle slicer_create(void);
void         slicer_destroy(SlicerHandle);
int          slicer_presets_load(const char* profiles_dir);       // OrcaSlicer vendor presets
int          slicer_import_model_file(SlicerHandle, const char* path, const char* out_dir);
int          slicer_add_model_object(SlicerHandle, const char* path, int keep_volume_settings);
int          slicer_apply_preset(SlicerHandle, int type, const char* name);
int          slicer_apply_settings(SlicerHandle, const char* ini_text);  // profiles go through here
int          slicer_slice_with_progress(SlicerHandle, ...);
int          slicer_export_gcode(SlicerHandle, const char* output_path);
const char*  slicer_print_stats(SlicerHandle);                     // JSON
const char*  slicer_last_error(SlicerHandle);
```
Settings use OrcaSlicer key names (PrusaSlicer names are translated in libslic3r's `handle_legacy`).

When adding new slicing features (supports, brim, printer profiles, etc.), add parameters or new functions here first — don't reach into libslic3r types from Swift.

## Common Failure Modes

| Symptom | Likely cause | Fix |
|---------|-------------|-----|
| `cmake_minimum_required < 3.5` error | CMake 4.x broke older projects | Add `-DCMAKE_POLICY_VERSION_MINIMUM=3.5` to the cmake invocation |
| CGAL version mismatch | libslic3r uses the CGAL 5.6 API; CGAL 6.x changed `property_map()` | Use the CGAL 5.6.2 headers from `~/ios-sources/cgal-5.6.2-src/`, not homebrew |
| Undefined symbol at link | A new dep was added to libslic3r but not to `OTHER_LDFLAGS` | Add the `.a` path to `app/project.yml` and run `xcodegen` |
| Crash in Boost.Log / Filesystem | Built without `-DBOOST_AC_USE_PTHREADS -DBOOST_SP_USE_PTHREADS` (Boost's ABI) | Use the same defines as `07_boost.sh` |

## Coding Conventions

- **C bridge functions** return `int` (0 = success, negative = error) and store the error string in the context via `slicer_last_error()`. Don't throw across the C boundary.
- **Swift side** always checks the return value and shows an alert on failure — don't silently swallow errors.
- **No shared libraries** anywhere in the dep chain. iOS prohibits loading dynamic libraries at runtime (outside of system frameworks).
- **No bitcode** (`ENABLE_BITCODE: NO`) — deprecated in Xcode 14 and incompatible with our cross-compiled static libs.
- C++ standard is **C++17** throughout. Match this in any new files.

## Workflow

- **Always update `CHANGELOG.md` when committing.** Add an entry (dated, most-recent-first) for any user-visible change, build-chain change, or notable fix included in the commit. Don't skip this even for small commits.
