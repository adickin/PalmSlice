import Foundation
@testable import PalmSlice

/// Physical tool (0-based) that prints each labelled object's outer wall, per
/// layer. (Internal infill may use another of a mix's tools on the same layer.)
/// Needs `gcode_label_objects = octoprint`.
func toolsByLayer(_ gcode: String) -> [String: [Int]] {
    var result: [String: [Int]] = [:]
    var layer = -1, tool = 0
    var object: String?
    var outerWall = false
    var seen = Set<String>()
    for line in gcode.split(separator: "\n") {
        if line.hasPrefix(";LAYER_CHANGE") {
            layer += 1
        } else if line.first == "T", let t = line.split(separator: " ").first.flatMap({ Int($0.dropFirst()) }) {
            tool = t
        } else if line.hasPrefix("; printing object ") {
            object = line.dropFirst(18).split(separator: " ").first.map(String.init)
        } else if line.hasPrefix("; stop printing object") {
            object = nil
        } else if line.hasPrefix(";TYPE:") {
            outerWall = line == ";TYPE:Outer wall" || line == ";TYPE:External perimeter"
        } else if let object, outerWall, line.hasPrefix("G1 "), line.contains(" E"), !line.contains(" E-"),
                  seen.insert("\(object):\(layer)").inserted {
            result[object, default: []].append(tool)
        }
    }
    return result
}

/// Tool-change lines ("T0", "T1", …) in the G-code.
func toolChanges(_ gcode: String) -> Set<String> {
    Set(gcode.split(separator: "\n").compactMap { line -> String? in
        guard line.first == "T", let word = line.split(separator: " ").first, Int(word.dropFirst()) != nil else { return nil }
        return String(word)
    })
}

/// "; filament used [mm] = …" total.
func filamentUsedMM(_ gcode: String) -> Double {
    guard let line = gcode.split(separator: "\n").first(where: { $0.hasPrefix("; filament used [mm] =") }) else { return -1 }
    return line.split(separator: "=").last!.split(separator: ",")
        .compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }.reduce(0, +)
}

// Fixed, complete quality profiles for tests that need known numbers (the
// app's everyday qualities come from OrcaSlicer).
extension BuiltInSliceProfiles {
    static let draft = SliceProfile(
        name: "Draft (0.3 mm)", layerHeight: 0.3, firstLayerHeight: 0.3, wallCount: 2,
        topLayers: 3, bottomLayers: 3, infillDensity: 15, infillPattern: .grid,
        printSpeed: 80, infillSpeed: 100, travelSpeed: 150, firstLayerSpeed: 30)

    static let standard = SliceProfile(
        name: "Standard (0.2 mm)", layerHeight: 0.2, firstLayerHeight: 0.2, wallCount: 3,
        topLayers: 4, bottomLayers: 4, infillDensity: 20, infillPattern: .gyroid,
        printSpeed: 60, infillSpeed: 80, travelSpeed: 120, firstLayerSpeed: 30)
}

// A user-style quality (changes only) for tests that need non-default
// geometry settings. Not shipped in the app.
extension BuiltInSliceProfiles {
    static func changesOnly(_ name: String, _ settings: [String: String]) -> SliceProfile {
        var p = SliceProfile()
        p.name = name
        p.builtInName = name
        p.extraSettings = settings
        p.isResolved = false
        return p
    }

    // A quality that changes a lot: 3DLabPrint RC plane parts, with the settings from 3dlabprint.com/faq/prusaslicer
    // (LW-PLA values). Their models build skins, ribs and spars into the geometry,
    // so the slicer prints one wall and nothing else: no top/bottom shells, no
    // infill. Even/Odd slicing, Classic walls and a 0 gap-closing radius are
    // required for that geometry to slice correctly. First layer is 50% of wall
    // speed, as specified there. Not for ordinary models: they would print as
    // hollow single-wall shells.
    static let rcPlane = changesOnly("3DLabPrint RC Plane (LW-PLA 0.3 mm)", [
        "layer_height": "0.3",
        "initial_layer_print_height": "0.3",
        "wall_loops": "1",
        "wall_generator": "classic",
        "wall_sequence": "outer wall/inner wall",
        "top_shell_layers": "0",
        "bottom_shell_layers": "0",
        "top_shell_thickness": "0",
        "bottom_shell_thickness": "0",
        "sparse_infill_density": "0%",
        "slicing_mode": "even_odd",
        "slice_closing_radius": "0",
        "line_width": "0.42",
        "initial_layer_line_width": "0.44",
        "outer_wall_speed": "40",
        "inner_wall_speed": "40",
        "sparse_infill_speed": "40",
        "initial_layer_speed": "20",
        "travel_speed": "150",
        "skirt_loops": "1",
    ])
}
