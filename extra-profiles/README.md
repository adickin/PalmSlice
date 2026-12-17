# Extra profiles

Optional profiles that aren't built into PalmSlice, kept here so they're easy to
get onto a phone. There's one folder per printer. Each file is a complete,
standalone OrcaSlicer `.ini`: that printer's OrcaSlicer preset with the
profile's changes on top. Use the files from your printer's folder.

| Folder | Based on |
|--------|----------|
| `Creality Ender-3 S1/` | Creality Generic PLA, 0.20mm Standard @Creality Ender3S1 |
| `Snapmaker U1/` | Generic PLA @System, 0.20 Standard / 0.28 Extra Draft @Snapmaker U1 (0.4 nozzle) |

Each folder holds:

| File | Type | Import from |
|------|------|-------------|
| `eSUN PLA-LW (Lightweight).ini` | Material | Material picker → + → Import .ini… |
| `Lightweight LW-PLA (0.2 mm).ini` | Quality | Quality picker → + → Import .ini… |
| `3DLabPrint RC Plane (LW-PLA 0.3 mm).ini` | Quality | Quality picker → + → Import .ini… |

AirDrop the file to the device (or download it to Files), then import it from
the matching picker. The files also load in desktop OrcaSlicer
(File → Import → Import Configs).

- **eSUN PLA-LW**: foaming lightweight PLA. 240 °C on every layer, 0.5 flow
  multiplier, near-zero retraction, fan 0–50 % only on fast layers. Calibrate
  the multiplier by weighing a test part, on each printer.
- **Lightweight LW-PLA**: 2 walls, thin shells, 10 % gyroid, first layer at
  print speed.
- **3DLabPrint RC Plane**: one wall, no shells or infill, Even/Odd slicing and
  Classic walls, as 3DLabPrint's models require. Not for ordinary models: they'd
  print as hollow single-wall shells.

## Snapmaker U1 versions

The same changes as the Ender-3 S1 files, over the U1's presets. The U1's
defaults are much faster than the S1's, so the U1 qualities also set the speeds
the S1 files left to the preset: gap fill 30, support 40, bridge 25 mm/s (the
S1 preset's values). LW-PLA foams by how much plastic goes through the nozzle,
so it needs steady speeds. Everything else (accelerations, line widths, prime
tower, brim) is the U1's own. Not yet print-tested on a U1.

`app/PalmSliceTests/ExtraProfilesTests.swift` checks that each file still
imports with its settings intact.
