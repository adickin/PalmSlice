# Extra profiles

Optional profiles that aren't built into PalmSlice, kept here so they're easy to
get onto a phone. Each is a complete, standalone OrcaSlicer `.ini`: the
Creality Ender-3 S1's OrcaSlicer preset with the profile's changes on top.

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
  the multiplier by weighing a test part.
- **Lightweight LW-PLA**: 2 walls, thin shells, 10 % gyroid, first layer at
  print speed.
- **3DLabPrint RC Plane**: one wall, no shells or infill, Even/Odd slicing and
  Classic walls, as 3DLabPrint's models require. Not for ordinary models: they'd
  print as hollow single-wall shells.

`app/PalmSliceTests/ExtraProfilesTests.swift` checks that each file still
imports with its settings intact.
