# PalmSlice — App Store Connect Listing

Copy/paste material for App Store Connect. Screenshots are in
[`images/appstore/`](images/appstore) (see the bottom of this file).

## App Information

- **Name:** PalmSlice
- **Subtitle (30 chars max):** 3D print slicer in your pocket
- **Primary category:** Utilities (alternative: Graphics & Design)
- **Secondary category:** Productivity
- **Bundle ID:** `com.adickin.PalmSlice`
- **Support URL:** https://github.com/adickin/PalmSlice/issues
- **Marketing URL (optional):** https://github.com/adickin/PalmSlice
- **Privacy Policy URL:** https://github.com/adickin/PalmSlice/blob/main/PRIVACY.md
- **Copyright:** © 2026 Adam Dickin

## Promotional Text (170 chars max)

Slice STL and 3MF models into G-code on your iPhone or iPad, powered by the OrcaSlicer engine. Multi-colour printing, 900+ printer profiles. No account, no cloud.

## Description

PalmSlice is a full 3D printing slicer that runs entirely on your iPhone or iPad. Open a model, arrange it on the build plate, slice it, check every layer, and send the G-code to your printer, all without a computer.

It's built on libslic3r from OrcaSlicer, the same slicing engine desktop users rely on, so your prints come out the way they would from the desktop app.

SLICE ANYWHERE
• Open STL, 3MF, OBJ and AMF files from Files, or drag them in
• Slicing runs on your device: no cloud, no account, no internet needed
• Preview the sliced print layer by layer, coloured by feature or by filament
• See print time, filament use, filament changes and cost before you print
• Save G-code into your projects, to Files, AirDrop it, or upload it to OctoPrint or Moonraker (Klipper) and start the print

MULTI-COLOUR AND MULTI-MATERIAL
• Assign a filament to each model, part or modifier
• Paint colours straight onto a model with your finger or Apple Pencil
• Change colour by height, paint where supports and seams go
• Pick the filament for supports and support interfaces
• Wipe tower you can drag into place, and ooze prevention for tool changers

ARRANGE THE PLATE
• Drag models around the bed with a finger
• Rotate, scale, Lay Flat and Auto-Orient, or type exact sizes in mm
• Duplicate a model, or fill the plate with as many copies as fit
• Overlapping and off-bed models are highlighted before you slice
• Add box, cylinder and sphere modifiers to change settings in one region

PROFILES FOR YOUR PRINTER
• 900+ printer profiles from 60+ brands, from OrcaSlicer's library: Bambu Lab, Prusa, Creality, Snapmaker, Elegoo, Anycubic, Sovol, Voron and more
• Separate printer, filament and process profiles; edit them or make your own
• Every OrcaSlicer setting is available in a searchable All Settings screen
• 3MF projects bring their per-object settings, height ranges and variable layer heights with them
• Import and export profiles as .ini files

PROJECTS
• Organise saved prints in folders, right in the app or in Files
• A project remembers its printer, process and each tool's filament: open it and you're ready to slice
• Optionally save the plate with the G-code to pick up where you left off

DESIGNED FOR IPAD
• Side panels for models and slicing, keyboard shortcuts, drag and drop
• Apple Pencil support for painting and moving models

PRIVATE BY DESIGN
PalmSlice collects no data: no analytics, no accounts, no servers of ours. The only network connection is the optional upload to an OctoPrint or Moonraker server you set up.

A NOTE ON PROFILES
Printer profiles other than the Creality Ender-3 S1 have not been print-tested by the developer; the app warns you the first time you pick one. Watch the start of your first few prints, and check the first layer and start/end G-code on your own printer.

FOUND A BUG?
Something not slicing right, or a printer profile that needs fixing? Open an issue at github.com/adickin/PalmSlice/issues with the model, printer and what went wrong, so it can be fixed in an update.

PalmSlice is open-source software licensed under AGPL-3.0. Source code and licences are linked from the in-app About screen.

## Keywords (100 chars max, comma-separated, no spaces after commas)

slicer,3d printing,gcode,stl,3mf,orcaslicer,bambu,creality,prusa,klipper,octoprint,filament,fdm

## What's New (Version 1.0)

First release.

## Availability

Set in App Store Connect → Pricing and Availability (2026-12-19): the US,
Canada, Australia, the 27 EU countries, the UK, Norway, Switzerland and Iceland
(34 territories). "Make available in new territories" is still on; turn it off
in the web UI if new territories shouldn't be added automatically.

## Review Status

Version 1.0 was submitted 2026-11-16 and rejected (Unresolved Issues). The
reviewer's message is only in App Store Connect's App Review section (the API
doesn't expose it). Latest uploaded build: 1.0 (15).

## Age Rating

Answer "None" to every content question (no objectionable content, no user-generated content shared with others, no unrestricted web access, no purchases). Expected rating: **4+**.

## App Privacy ("nutrition label")

**Data Not Collected.** Matches `PRIVACY.md` and `PrivacyInfo.xcprivacy`
(no collected data types, no tracking, `UserDefaults` declared with reason `CA92.1`).

## Export Compliance

`ITSAppUsesNonExemptEncryption = false` is already set in Info.plist. Answer
"No" if asked about encryption (uploads use only the OS's HTTPS via URLSession,
which is exempt).

## App Review Notes

PalmSlice has no login. Network access is used only for the optional upload to
an OctoPrint or Moonraker server (Export → set up a printer connection), which
needs a server on the user's own network; everything else works offline.

To test: tap Add (+) and choose any `.stl` or `.3mf` file from Files, pick a
printer from the printer list, then tap Slice. Review the layer preview, open
Filament Use & Cost, and tap Export G-code to save the file.

The app is open source (AGPL-3.0): https://github.com/adickin/PalmSlice

## Screenshots

Taken in the simulator with DEBUG launch hooks (`PALMSLICE_DEBUG_*`, see
`ContentView.swift`). The models are original, made by
`scripts/fixtures/make_screenshot_models.py`. JPEG, no alpha.

**iPhone 6.9"** (1320 × 2868, iPhone 17 Pro Max), `images/appstore/iphone-6.9/`:
1. `1-plate.jpg`: a four-colour rocket and a twisted vase on a Snapmaker U1
2. `2-layer-preview.jpg`: layer preview coloured by filament
3. `3-filaments.jpg`: the slice panel with four loaded filaments
4. `4-paint.jpg`: colour painting
5. `5-fill-plate.jpg`: Fill Plate with 22 rockets
6. `6-slice-details.jpg`: time, filament and cost

**iPad 13"** (2064 × 2752, iPad Pro 13-inch M4), `images/appstore/ipad-13/`:
1. `1-plate.jpg`, 2. `2-layer-preview.jpg`, 3. `3-paint.jpg`, 4. `4-fill-plate.jpg`

App Store Connect scales these down for the smaller iPhone and iPad sizes.
