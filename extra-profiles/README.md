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

- **eSUN PLA-LW**: foaming lightweight PLA. 240 °C (230 °C on the U1) on
  every layer, 0.5 flow multiplier, near-zero retraction, fan 0–50 % only on
  fast layers. Calibrate the multiplier by weighing a test part, on each printer.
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
tower, brim) is the U1's own.

After a first U1 print strung between parts, the U1 files were brought closer
to 3DLabPrint's own LW-PLA settings (3dlabprint.com/faq/prusaslicer and
/faq/materials-for-3d-printing-planes):

- Material: 230 °C instead of 240 °C ("the higher the temperature, the more it
  foams", so it oozes more on travel), 0.04 mm extra length on restart after
  each travel, no retract on layer change, bed 56 °C.
- RC Plane: travel at the U1's 500 mm/s instead of 150 (travel is the one thing
  3DLabPrint says to speed up: less time to ooze), bridge flow 0.8 with thick
  bridges.

3DLabPrint print LW-PLA with retraction off and expect some stringing, which
they trim with a knife or sand off: it can be reduced, not removed.

`app/PalmSliceTests/ExtraProfilesTests.swift` checks that each file still
imports with its settings intact.
