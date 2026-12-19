# Additional Notes — PalmSlice

Reference material removed from CLAUDE.md for brevity. Last reviewed 2026-12-19 (OrcaSlicer 2.4.2).

## Additional Key Paths

| Path | Purpose |
|------|---------|
| `~/ios-sources/` | All cloned source repos |
| `~/ios-toolchain/ios.toolchain.cmake` | leetal/ios-cmake toolchain |

## OrcaSlicer Modifications

All changes to the OrcaSlicer tree are in `patches/orcaslicer_ios.patch` (applied by `scripts/13_orcaslicer.sh`), gated on the `SLIC3R_IOS` cmake option. BUILDING.md "OrcaSlicer Modifications" lists them and how to regenerate the patch. Files the patch adds (untracked in the Orca tree, so `git add -N` them before `git diff`):
- `src/libslic3r/PrusaSettingsImport.cpp/.hpp` — PrusaSlicer → OrcaSlicer setting names
- `src/libslic3r/iOS_gui_shims.cpp` — nanosvg implementation, `RGB2HSV`
- `src/libslic3r/Feature/FullSpectrum/` — ColorMix (ported from PrusaSlicer 2.9.6)

`src/libslic3r/ios_shims/` (the CommonCrypto `md5.h`) comes from `patches/orca/ios_shims/` and is left out of the patch.

The PrusaSlicer backend (before 2026-11-06) is on the `PrusaSlicerVersion` branch, with its own patch and stubs.

## Adding a New Dependency

1. Write a numbered script in `scripts/` following the existing pattern (source `common.sh`, check sentinel, build, install to `$IOS_SYSROOT`).
2. Add it to `build.sh` in the correct order.
3. If it needs a cmake package config, either install it from the build or hand-write a minimal `*Config.cmake` in `$IOS_SYSROOT/lib/cmake/<name>/`.
4. Add any headers that libslic3r or the bridge includes to `$IOS_SYSROOT/include/`.
5. Add the `.a` to `OTHER_LDFLAGS` in `app/project.yml`.
6. Run `xcodegen` and verify the app still links.

## Additional Common Failure Modes

| Symptom | Likely cause | Fix |
|---------|-------------|-----|
| `file not found` for a bundled dep header | XCFramework headers dir doesn't include bundled_deps | Add the missing header to `$IOS_SYSROOT/include/` and regenerate the XCFramework |
| `MACOSX_BUNDLE` error on an executable target | iOS toolchain treats all executables as app bundles | Write a custom CMakeLists that omits the executable, or gate it with `SLIC3R_IOS` |
| Boost static runtime mismatch | Boost built with `runtime-link=static` but cmake finder not told | Ensure `Boost_USE_STATIC_RUNTIME=ON` is passed |
| `export()` call fails at cmake configure | Upstream uses `export()` which requires shared lib targets iOS doesn't have | Write a custom minimal CMakeLists (see Qhull and heatshrink scripts for examples) |

## libslic3r API Notes

Check the actual tag: `git -C ~/ios-sources/OrcaSlicer describe --tags` (should match `ORCA_TAG` in `scripts/common.sh`).

Key call sites in `slicer_bridge.cpp` to watch when updating OrcaSlicer:
- `Slic3r::load_stl(path, &model, nullptr)` — returns bool (STL only; other formats go through the format loaders in `slicer_import_model_file`)
- `print.apply(model, config)` and `print.process()` — blocks; progress comes from `print.set_status_callback`
- `PresetBundle` — loads the vendor profiles (`slicer_presets_load`)
- `print.export_gcode(path, &result, thumbnail_cb)` — fills a `GCodeProcessorResult` (path conflicts, stats); the callback renders thumbnails
- `Print::m_isBBLPrinter` / plate origin — must be set (the GUI normally does), see the patch
