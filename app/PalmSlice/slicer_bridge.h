// slicer_bridge.h
// Thin C wrapper around libslic3r's C++ API.
// Swift sees this via the ObjC bridging header — it cannot call C++ directly.

#pragma once

#ifdef __cplusplus
extern "C" {
#endif

// Opaque handle to a slicer context (holds Model + Print + Config)
typedef void* SlicerHandle;

// Lifecycle
SlicerHandle slicer_create(void);
void         slicer_destroy(SlicerHandle handle);

// Load an STL file from an absolute path on the filesystem.
// Returns 0 on success, negative on error.
int slicer_load_stl(SlicerHandle handle, const char* path);

// Slice with given layer height (mm) and infill percentage (0–100).
// Blocks until slicing is complete.
// Returns 0 on success, negative on error.
int slicer_slice(SlicerHandle handle, float layer_height, int infill_percent);

// Slice with a progress callback.
// progress_cb receives a value in [0.0, 1.0] and a user-supplied ctx pointer.
// Returns 0 on success, negative on error.
int slicer_slice_with_progress(SlicerHandle handle,
                               float layer_height,
                               int   infill_percent,
                               void (*progress_cb)(float progress, void* ctx),
                               void* ctx);

// Export G-code to the given absolute output path.
// Slice must have been called successfully first.
// Returns 0 on success, negative on error.
int slicer_export_gcode(SlicerHandle handle, const char* output_path);
// After slicer_export_gcode: "" or, when two objects' (or an object's and the
// wipe tower's) paths cross, "<name 1>\n<name 2>\n<height mm>". The wipe tower
// is named "WipeTower". Valid until the next export.
const char* slicer_path_conflict(SlicerHandle handle);
// After slicer_export_gcode: the print's statistics as JSON —
//   {"time": s, "filament_changes": n, "change_time": s, "time_cost": money,
//    "filaments": [{"index": 0-based filament, "colour": "#RRGGBB",
//                   "model_g", "support_g", "tower_g", "flush_g", "total_g",
//                   "total_m", "price_per_kg", "cost"}, …]}
// Grams come from filament_density, cost from filament_cost (per kg) and
// time_cost (per hour). Valid until the next export.
const char* slicer_print_stats(SlicerHandle handle);
// Frees the sliced print and the model (most of a slice's memory) once its
// G-code, stats and project are exported. The handle stays valid; add
// objects again before the next slice.
void slicer_release_print(SlicerHandle handle);


// Where the wipe tower goes: its front-left corner in printer coordinates (mm)
// and its rotation about that corner. (PrusaSlicer 2.9 keeps these on the
// model, not in the settings.) Default 180, 140, 0.
int slicer_set_wipe_tower_position(SlicerHandle handle, float x, float y, float rotation_deg);

// Size of the wipe tower in the last slice (mm): depth along Y, brim width,
// height. Its width is the wipe_tower_width setting.
// Returns 0, or negative if the slice has no wipe tower.
int slicer_wipe_tower_size(SlicerHandle handle, float* depth, float* brim_width, float* height);

// Cancel an in-progress slice. Safe to call from any thread while
// slicer_slice / slicer_slice_with_progress is running.
// The canceled flag is cleared automatically at the start of the next slice.
void slicer_cancel(SlicerHandle handle);

// ── Thumbnails ────────────────────────────────────────────────────────────────
// G-code thumbnails (e.g. the Snapmaker U1's 48×48 and 300×300 PNGs). Enable
// before slicing to keep the printer's `thumbnails` setting (otherwise it's
// cleared); after slicing, set one RGBA image (top-down rows, width*height*4
// bytes) per size from slicer_thumbnail_sizes, then export.
int slicer_enable_thumbnails(SlicerHandle handle, int enabled);
// Sizes the printer asks for, as width/height pairs: writes up to max_sizes
// pairs into out_sizes and returns how many there are (0 = none).
int slicer_thumbnail_sizes(SlicerHandle handle, int* out_sizes, int max_sizes);
int slicer_set_thumbnail(SlicerHandle handle, int width, int height, const unsigned char* rgba);

// Writes the plate as a PrusaSlicer project (objects as placed, their parts,
// tools and painting, the mixes, and every setting) for desktop PrusaSlicer.
// Call after adding the objects (typically after slicing).
int slicer_export_project_3mf(SlicerHandle handle, const char* path);

// Returns a human-readable error string for the last failed call.
// Valid until the next call on the same handle.
const char* slicer_last_error(SlicerHandle handle);

// ── Slice profile ─────────────────────────────────────────────────────────────

// The slice profile's wall / shell / infill values, as checked by
// slicer_check_slice_config. (Settings themselves are applied as PrusaSlicer
// key/value text with slicer_apply_settings.)
typedef struct {
    // Layers
    float layer_height;          // mm — layer_height
    float first_layer_height;    // mm — first_layer_height

    // Walls
    int   wall_count;            // perimeters
    float horizontal_expansion;  // mm — xy_size_compensation (negative = shrink)
    int   wall_generator;        // 0=classic, 1=arachne — perimeter_generator
    int   external_perimeters_first; // bool — external_perimeters_first

    // Top / Bottom
    int   top_layers;            // top_solid_layers
    int   bottom_layers;         // bottom_solid_layers
    float top_thickness;         // mm — top_solid_min_thickness (0 = use layer count)
    float bottom_thickness;      // mm — bottom_solid_min_thickness (0 = use layer count)

    // Infill
    int   infill_density;        // 0–100 % — fill_density
    int   infill_pattern;        // InfillPattern::bridgeInt — fill_pattern
    // How far infill lines overlap into the perimeters, as a % of extrusion
    // width. Stock PrusaSlicer is 25%; lower it to reduce material being forced
    // out through the walls on dense/solid parts (at the cost of wall bonding).
    float infill_overlap;        // % — infill_overlap

    // Advanced
    int   slicing_mode;          // 0=regular, 1=even/odd — slicing_mode
    float gap_closing_radius;    // mm — slice_closing_radius
    float extrusion_width;       // mm — extrusion_width (0 = keep the base value)
    float first_layer_extrusion_width; // mm — first_layer_extrusion_width (0 = keep the base value)

    // Speed (mm/s)
    float print_speed;           // perimeter_speed
    float infill_speed;          // infill_speed
    float travel_speed;          // travel_speed
    float first_layer_speed;     // first_layer_speed
    float solid_infill_speed;    // solid_infill_speed — top/bottom/internal solid shells
    float top_solid_infill_speed; // top_solid_infill_speed — visible top surface only

    // Ironing — a slow, low-flow finishing pass over solid top surfaces that
    // smooths ridges left by solid infill. Most useful on parts with thick
    // top/bottom shells (many solid layers) where those ridges are most visible.
    int   ironing;                // bool — ironing
    int   ironing_type;           // 0=all top surfaces, 1=topmost only, 2=all solid surfaces — ironing_type
    float ironing_flowrate;       // % — ironing_flowrate
    float ironing_speed;          // mm/s — ironing_speed
    float ironing_spacing;        // mm — ironing_spacing

    // Support
    int   generate_support;          // bool — support_material
    int   support_style;             // 0=normal(snug), 1=tree(organic) — support_material_style
    int   support_buildplate_only;   // bool — support_material_buildplate_only
    int   support_overhang_angle;    // degrees — support_material_threshold
    float support_xy_spacing;        // mm — support_material_xy_spacing
    int   support_use_towers;        // bool — support_material_with_sheath
    // Support-to-part interface. These govern how solid the part's supported
    // (bottom-on-support) surface prints. Smaller contact distance + more/denser
    // interface layers => more solid bottom, at the cost of harder removal.
    float support_contact_distance;  // mm — support_material_contact_distance (Z gap between support top and part)
    int   support_interface_layers;  // support_material_interface_layers (dense layers under the part; also mirrored to bottom)
    float support_interface_spacing; // mm — support_material_interface_spacing (0 = fully solid interface)
} SlicerSliceConfig;

// Result of slicer_check_slice_config: flags wall/top/bottom settings that
// are too aggressive for the loaded model's geometry — e.g. more wall loops
// than fit across the model's thinnest horizontal span, or more top/bottom
// solid layers than fit in its shortest vertical span. Settings like that
// don't fail to slice, but produce overlapping/self-intersecting perimeters
// or fully-solid parts instead of a clean print.
//
// This is a bounding-box heuristic (nozzle diameter × geometry extents), not
// full per-region mesh analysis — it catches settings that are too
// aggressive for the model as a whole, not thin features buried inside an
// otherwise large part.
typedef struct {
    int needs_warning;             // 1 if any suggested value differs from cfg's input
    int suggested_wall_count;
    int suggested_top_layers;
    int suggested_bottom_layers;
} SlicerSliceConfigCheck;

// Sanity-check wall_count/top_layers/bottom_layers in cfg against the loaded
// model's geometry and the applied printer's nozzle diameter. Does not
// modify the slicer context or cfg — read-only, safe to call repeatedly
// (e.g. live as the user edits a slice profile).
//
// Must be called after slicer_load_stl/slicer_add_stl (model geometry known)
// and settings with the nozzle_diameter applied.
// Returns 0 on success, negative on error (out is left zeroed on error).
int slicer_check_slice_config(SlicerHandle handle,
                              const SlicerSliceConfig* cfg,
                              SlicerSliceConfigCheck* out);

// ── Model transform ───────────────────────────────────────────────────────────

// User transform from the 3D viewer (SceneKit coordinate space).
// Call after slicer_load_stl and before slicer_slice / slicer_slice_with_progress.
//
// Coordinate mapping (SceneKit → STL/Slic3r):
//   SceneKit X  →  STL X     (same axis)
//   SceneKit Y  →  STL Z     (up in both, but SceneKit Y = STL Z)
//   SceneKit Z  → -STL Y     (depth axis, sign-flipped)
//
// pos_x_mm / pos_z_mm: XY offset from bed centre in mm (SceneKit X / SceneKit Z).
// There's no height: objects always sit on the bed (ensure_on_bed), and the
// app keeps models there too (PlacedModel.transform).
// rot_*_deg: ZYX Euler angles as used by SceneKit, in degrees.
// scale_*: per-axis scale factors (SceneKit X/Y/Z).
typedef struct {
    float pos_x_mm;   // SceneKit X offset from bed centre  → Slic3r X delta
    float pos_z_mm;   // SceneKit Z offset from bed centre  → negated Slic3r Y delta
    float rot_x_deg;  // SceneKit Euler X (degrees)
    float rot_y_deg;  // SceneKit Euler Y (degrees)
    float rot_z_deg;  // SceneKit Euler Z (degrees)
    float scale_x;    // SceneKit scale X → Slic3r scale X
    float scale_y;    // SceneKit scale Y → Slic3r scale Z
    float scale_z;    // SceneKit scale Z → Slic3r scale Y
} SlicerModelTransform;

// Apply the viewer model transform to the loaded model.
// Drops the model to the bed (Z=0) automatically after rotation/scale.
// Returns 0 on success, negative on error.
int slicer_set_model_transform(SlicerHandle handle,
                               const SlicerModelTransform* t);

// ── Multi-model API ───────────────────────────────────────────────────────────

// Append a new STL object to the slicer model (does not reset existing objects).
// Returns the object index (≥ 0) on success, or a negative error code.
// Must be called after the printer settings (bed_shape) are applied so the bed is known.
int slicer_add_stl(SlicerHandle handle, const char* path);

// Apply a viewer transform to the Nth object added via slicer_add_stl.
// object_index is the value returned by slicer_add_stl.
// Drops the object to the bed (Z=0) automatically.
// Returns 0 on success, negative on error.
int slicer_set_object_transform(SlicerHandle handle, int object_index,
                                const SlicerModelTransform* t);

// Adds a copy of an object at another spot on the bed (SceneKit X / Z offsets
// from the bed centre, as in SlicerModelTransform), with the object's rotation
// and scale. Copies are sliced once and printed at each spot. Call after
// slicer_set_object_transform. Returns 0, or negative on error.
int slicer_add_object_instance(SlicerHandle handle, int object_index, float pos_x_mm, float pos_z_mm);

// ── Tools and mixes ───────────────────────────────────────────────────────────
//
// PalmSlice tool numbers, used everywhere a tool is stored (object / part
// extruder, painted areas, height ranges): 0 = default, 1 … SLICER_MIX_BASE-1
// = physical tools, SLICER_MIX_BASE + n = mix n (n ≥ 1). They don't depend on
// the printer's tool count; the bridge converts them to libslic3r's numbering
// (mixes after the physical tools) when objects are added and sliced.
// Painting holds tools 1–8 and mixes 1–8.
#define SLICER_MIX_BASE 100

// The session's mixes (ColorMix / PrusaSlicer "Full Spectrum" virtual
// extruders) as JSON in PrusaSlicer's Prusa_Slicer_full_spectrum.json format,
// with PalmSlice tool numbers as "id". Normalized; invalid entries dropped.
// Set before slicer_import_model_file (a file's mixes are merged into these)
// and before adding objects to slice. Returns 0, or negative on bad JSON.
int         slicer_set_virtual_extruders(SlicerHandle handle, const char* json);
// The session's mixes (after an import: including the file's new mixes).
// Valid until the next call on the handle.
const char* slicer_get_virtual_extruders(SlicerHandle handle);

// Predicted colour of a mix (PrusaSlicer's calibrated FDM colour mixer):
// parts = "#RRGGBB:ratio;#RRGGBB:ratio[;…]". Writes "#RRGGBB" into out_hex
// (len ≥ 8). Returns 0, or negative on bad input.
int slicer_mix_color(const char* parts, char* out_hex, int len);
// CIEDE2000 colour difference between two "#RRGGBB" colours.
int slicer_color_delta_e(const char* hex_a, const char* hex_b, double* out);

// ── Model file import ─────────────────────────────────────────────────────────

// ModelVolume types.
enum {
    SLICER_VOLUME_PART             = 0,
    SLICER_VOLUME_NEGATIVE         = 1,
    SLICER_VOLUME_MODIFIER         = 2,
    SLICER_VOLUME_SUPPORT_BLOCKER  = 3,
    SLICER_VOLUME_SUPPORT_ENFORCER = 4,
};

// Loads a 3MF, OBJ, AMF or STL file and writes each object instance to out_dir:
//   <i>.3mf      the object as libslic3r keeps it (all volumes, their settings,
//                painting), with the instance's rotation / scale / mirroring
//                folded into the volumes; add it with slicer_add_model_object
//   <i>.stl      the printable parts merged, in volume order (for display and
//                collision checks; part k's triangles follow part k-1's)
//   <i>.v<k>.stl volume k, for volumes that aren't printable parts
// Tool numbers in the file are converted to PalmSlice tool numbers; the file's
// mixes are merged into the handle's (slicer_get_virtual_extruders), reusing
// an identical mix's number. Settings stored in the file are available via
// slicer_imported_object_settings / slicer_imported_project_settings.
// Returns the number of objects written (> 0), or a negative error code.
// Does not touch the handle's model; only the import results below.
int slicer_import_model_file(SlicerHandle handle, const char* path, const char* out_dir);

// The Nth imported object's tool (PalmSlice number, 0 = default).
int         slicer_imported_object_extruder(SlicerHandle handle, int index);
// Volumes of the Nth imported object, in the order of its .3mf.
int         slicer_imported_volume_count(SlicerHandle handle, int index);
const char* slicer_imported_volume_name(SlicerHandle handle, int index, int volume);
int         slicer_imported_volume_type(SlicerHandle handle, int index, int volume);     // SLICER_VOLUME_*
int         slicer_imported_volume_extruder(SlicerHandle handle, int index, int volume); // 0 = the object's
int         slicer_imported_volume_facets(SlicerHandle handle, int index, int volume);   // triangles in <i>.stl
int         slicer_imported_volume_painted(SlicerHandle handle, int index, int volume);  // 1 if colour-painted
// Bit (1 << SLICER_PAINT_*) set for each layer painted on the volume.
int         slicer_imported_volume_painted_layers(SlicerHandle handle, int index, int volume);
// Tools (PalmSlice numbers) painted on the volume: writes up to `max` into
// `out` and returns how many there are.
int         slicer_imported_volume_paint_tools(SlicerHandle handle, int index, int volume, int* out, int max);

// Adds an object written by slicer_import_model_file (<i>.3mf), centred on
// the bed like slicer_add_stl. The object's own settings, height ranges and
// layer heights are left out (apply them with slicer_set_object_file_settings).
// keep_volume_settings = 0 also clears the volumes' settings except their
// tool, and removes modifiers that don't set a tool. Call after the printer
// settings and slicer_set_virtual_extruders. Returns the object index (≥ 0),
// or a negative error code.
int slicer_add_model_object(SlicerHandle handle, const char* path, int keep_volume_settings);

// Tool (PalmSlice number, 0 = default) for an added object, or for volume
// `volume` (index in the object's .3mf; 0 = the object's tool).
int slicer_set_object_extruder(SlicerHandle handle, int object_index, int tool);
int slicer_set_volume_extruder(SlicerHandle handle, int object_index, int volume, int tool);

typedef enum {
    SLICER_SHAPE_BOX      = 0,
    SLICER_SHAPE_CYLINDER = 1,   // upright (along the object's Z)
    SLICER_SHAPE_SPHERE   = 2,
} SlicerShape;

// Adds a modifier volume to an added object: a box, cylinder or sphere
// filling `size_mm` (x, y, z) around `centre_mm`, in the object's own frame
// (mm, Z up, the centre of its printable parts' bounding box at the origin,
// before the object's scale and rotation). `settings` is "key = value" lines
// for where the modifier overlaps the object; tool is a PalmSlice tool
// (0 = none). Returns 0 on success, negative on error.
int slicer_add_object_modifier(SlicerHandle handle, int object_index, int shape,
                               const float centre_mm[3], const float size_mm[3],
                               const char* settings, int tool);

// Name of the Nth object from the last slicer_import_model_file call ("" if out of range).
// The pointer is valid until the next import call or slicer_destroy.
const char* slicer_imported_object_name(SlicerHandle handle, int index);

// Position of the Nth imported object's bounding-box centre relative to the
// centre of all imported objects, in print coordinates (X, Y = bed depth), mm.
// Returns 0 on success, negative on error.
int slicer_imported_object_offset(SlicerHandle handle, int index,
                                  float* offset_x_mm, float* offset_y_mm);

// Settings the file stores on the Nth imported object (PrusaSlicer 3MF/AMF:
// per-object overrides, height-range overrides, variable layer heights), as
// text in this format ("" if none):
//   key = value              object settings
//   [range <min> <max>]      settings for that height range (mm above the bed)
//   key = value
//   [layer_heights]          variable layer height profile:
//   z;h;z;h;…                height h at z
// Valid until the next import call or slicer_destroy.
const char* slicer_imported_object_settings(SlicerHandle handle, int index);

// The project-wide PrusaSlicer settings stored in the last imported 3MF/AMF
// (print, filament and printer settings as "key = value" lines; "" if none).
const char* slicer_imported_project_settings(SlicerHandle handle);

// Applies object settings in the slicer_imported_object_settings format to an
// object added with slicer_add_stl. Height ranges and layer heights are in mm
// above the bed, so they only fit the object in its imported orientation.
// Can be called again (e.g. the file's settings, then the user's): later
// settings win, and overlapping height ranges are split so they stay separate.
// Returns 0 on success, negative on error (nothing applied).
int slicer_set_object_file_settings(SlicerHandle handle, int object_index, const char* text);
// Keys an object or height range can set (PrusaSlicer's per-object and
// per-region settings), one per line.
const char* slicer_object_setting_keys(void);

// Colour by height: tool bands for an added object, as "<from_z> <to_z> <tool>"
// lines (mm above the bed, PalmSlice tool numbers, 0 = the object's tool).
// Merged into the object's height ranges (call after
// slicer_set_object_file_settings): ranges are split at band edges and keep
// their settings; bands are clamped to the object's height, so call after
// slicer_set_object_transform. Returns 0, or negative on a bad line.
int slicer_set_object_tool_ranges(SlicerHandle handle, int object_index, const char* spec);

// ── Painting ──────────────────────────────────────────────────────────────────
//
// Colour painting on one printable volume of an imported object, like
// PrusaSlicer's multi-material painting. Points are in the object's display
// frame (the <i>.stl from slicer_import_model_file, mm); facet is the triangle
// index within the volume (display triangle index minus the earlier parts'
// counts). States are PalmSlice tool numbers; 0 erases (the part's own tool).

// What a paint session paints: tool colours (states are tool numbers) or, like
// PrusaSlicer's support and seam painting gizmos, where supports / seams must
// or mustn't go (states SLICER_PAINT_ENFORCE / SLICER_PAINT_BLOCK).
#define SLICER_PAINT_COLOUR   0
#define SLICER_PAINT_SUPPORTS 1
#define SLICER_PAINT_SEAM     2
#define SLICER_PAINT_ENFORCE  1
#define SLICER_PAINT_BLOCK    2

// Starts painting volume `volume` of the object in `path` (an <i>.3mf).
int slicer_paint_begin(SlicerHandle handle, const char* path, int volume);
// The same for one of the SLICER_PAINT_* layers (slicer_paint_begin = colour).
int slicer_paint_begin_layer(SlicerHandle handle, const char* path, int volume, int layer);
// Call at the start of each stroke or fill: saves an undo step.
int slicer_paint_stroke_begin(SlicerHandle handle);
// Brush at point (3 floats) on facet; `previous` (or NULL) is the last brush
// point of the stroke, so the stroke is continuous. camera = eye position.
// sphere = 1 paints everything within the radius, 0 only facing triangles.
int slicer_paint_brush(SlicerHandle handle, int facet, const float* point, const float* previous,
                       const float* camera, float radius, int state, int sphere);
// Which edges a fill stops at.
#define SLICER_FILL_EDGES_SHARP   0  // any edge sharper than angle_deg
#define SLICER_FILL_EDGES_INWARD  1  // inward (concave) edges only: raised text
#define SLICER_FILL_EDGES_OUTWARD 2  // outward (convex) edges only: engraved text
// Fills the surface around point: smart = 1 crosses existing colours; 0 keeps
// to the connected area of the colour under the tap. Both stop at `edges`
// sharper than angle_deg.
int slicer_paint_fill(SlicerHandle handle, int facet, const float* point, int state, float angle_deg, int smart, int edges);
int slicer_paint_clear(SlicerHandle handle);
// Undo (redo = 0) or redo (1) a stroke. Returns 1 if there was nothing to do.
// Only the last SLICER_PAINT_UNDO_LIMIT strokes can be undone.
#define SLICER_PAINT_UNDO_LIMIT 64
int slicer_paint_undo(SlicerHandle handle, int redo);
// Drops the stroke begun last (a touch that turned out to be a two-finger
// gesture), leaving nothing to redo. Returns 1 if there was nothing to do.
int slicer_paint_cancel_stroke(SlicerHandle handle);
// The painted triangles for display: returns their count; then
// slicer_paint_mesh_vertices (9 floats each, display frame) and
// slicer_paint_mesh_states (one state each) are valid until the next update.
int                  slicer_paint_mesh_update(SlicerHandle handle);
const float*         slicer_paint_mesh_vertices(SlicerHandle handle);
const unsigned char* slicer_paint_mesh_states(SlicerHandle handle);
// Tools painted now: writes up to max into out, returns how many there are.
int slicer_paint_used_tools(SlicerHandle handle, int* out, int max);
// Ends the session, writing the object with its painting to save_path
// (NULL = discard the changes).
int slicer_paint_end(SlicerHandle handle, const char* save_path);

// ── PrusaSlicer system presets ────────────────────────────────────────────────
//
// PrusaSlicer's vendor profile bundles (printer / print / filament presets,
// shipped in the app by scripts/12_vendor_profiles.sh) loaded once per
// process with libslic3r's PresetBundle. They are the base layer every slice
// starts from, so any setting a PalmSlice profile doesn't set takes the value
// PrusaSlicer itself would use for that printer — not libslic3r's bare
// built-in defaults.

// Preset types, matching PrusaSlicer's three FFF preset collections.
enum {
    SLICER_PRESET_PRINT    = 0,   // print settings   (PalmSlice: slice profile)
    SLICER_PRESET_FILAMENT = 1,   // filament settings (PalmSlice: material profile)
    SLICER_PRESET_PRINTER  = 2,   // printer settings  (PalmSlice: printer profile)
};

// Load every vendor bundle from "<profiles_dir>/vendor/*.ini". Safe to call
// again (reloads). Returns the number of system printer presets loaded (> 0),
// or a negative error code; see slicer_presets_last_error.
int slicer_presets_load(const char* profiles_dir);

// Error (or non-fatal load warnings) from the last slicer_presets_load call.
const char* slicer_presets_last_error(void);

// Number of system presets of a type (0 before slicer_presets_load).
int slicer_preset_count(int type);

// Name of the Nth system preset of a type ("" if out of range). The pointer
// stays valid until the next slicer_presets_load call.
const char* slicer_preset_name(int type, int index);

// A system preset's full, flattened settings as PrusaSlicer .ini lines
// ("key = value\n", values serialized as PrusaSlicer writes them). NULL if
// no such preset. The pointer is valid until the next call on this thread.
const char* slicer_preset_config(int type, const char* name);

// 1 if the print or filament preset `name` is compatible with the system
// printer preset `printer_name` (its compatible_printers / condition), 0 if
// not, negative if either preset is unknown. Printer presets: always 1.
int slicer_preset_is_compatible(int type, const char* name, const char* printer_name);

// ── Generic settings ──────────────────────────────────────────────────────────

// Apply a system preset's settings to the context, as PrusaSlicer does when
// that preset is selected (print/filament: also records it in
// print_settings_id / filament_settings_id for the G-code header).
// Returns 0 on success, negative if the preset is unknown.
int slicer_apply_preset(SlicerHandle handle, int type, const char* name);

// Apply settings given as .ini text ("key = value" lines; blank
// lines and lines starting with '#' or ';' are ignored). Every line is
// validated by libslic3r; on any bad key or value nothing is applied and the
// error names the offending line. PrusaSlicer keys are accepted and renamed
// to OrcaSlicer's (see slicer_normalize_settings). Returns 0 on success,
// negative on error.
int slicer_apply_settings(SlicerHandle handle, const char* ini_text);

// .ini text with PrusaSlicer settings renamed to OrcaSlicer's (values
// converted where the two differ) and settings neither knows dropped; OrcaSlicer
// settings pass through unchanged. One "key = value" line per setting, sorted.
// Unparseable values are dropped too. Valid until the next call on this thread.
const char* slicer_normalize_settings(const char* ini_text);

// Per-tool filament settings. Sets element `tool - 1` (tool is 1-based,
// physical) of each per-extruder setting in the .ini text, or in a filament
// system preset, leaving the other tools' values; vectors shorter than the
// printer's tool count are first filled with their first value. Settings
// that aren't per-extruder are ignored. Call after the printer and the
// first tool's material. Returns 0, or negative on a bad line (nothing applied).
int slicer_apply_tool_settings(SlicerHandle handle, int tool, const char* ini_text);
int slicer_apply_tool_preset(SlicerHandle handle, int tool, const char* name);

// Current value of a setting in the context, serialized as OrcaSlicer writes
// it; NULL if the key is unknown. Valid until the next call on this thread.
const char* slicer_get_setting(SlicerHandle handle, const char* key);

// Describes an OrcaSlicer setting for display, as "field = value" lines
// (values C-escaped like .ini values):
//   kind       float | int | percent | float_or_percent | bool | enum |
//              string | point | points
//   vector     1 if per-extruder (value is a comma-separated list)
//   nullable   1 if "nil" (= inherit) is allowed
//   multiline  1 for G-code and other multi-line text
//   mode       0 simple, 1 advanced, 2 develop (OrcaSlicer's UI levels)
//   label, full_label, category, sidetext (units), tooltip
//   enum_values, enum_labels   ";"-joined, for enums
// NULL for an unknown key. Valid until the next call on this thread.
const char* slicer_setting_info(const char* key);

// Tests only: slices a 3MF project the way OrcaSlicer's command
// line would (model + every setting stored in the file), as a reference for
// PalmSlice's own import path. Returns 0 on success; on error writes a message
// into `error`.
int slicer_reference_slice_3mf(const char* path, const char* out_gcode, char* error, int error_len);

#ifdef __cplusplus
}
#endif
