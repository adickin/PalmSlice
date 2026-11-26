import XCTest
@testable import PalmSlice

/// The Snapmaker U1, from OrcaSlicer's Snapmaker profiles.
final class SnapmakerU1Tests: XCTestCase {
    private let fixtures = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().appendingPathComponent("Fixtures")
    private func u1() throws -> PrinterProfile {
        try XCTUnwrap(BuiltInProfiles.all.first { $0.builtInKey == "snapmaker-u1" })
    }

    func testU1IsABuiltInFourToolPrinter() throws {
        let printer = try u1()
        XCTAssertEqual(printer.numberOfExtruders, 4)
        XCTAssertEqual(printer.bedX, 270, accuracy: 0.01)
        XCTAssertFalse(printer.verified)
        XCTAssertEqual(printer.gcodeFlavor.slicerName, "klipper")
        XCTAssertNotNil(PresetLibrary.base(printerPreset: printer.systemPreset, filamentType: "PLA"))
    }

    /// Slices parts.3mf (tools 1–3) on the U1 and returns the G-code.
    /// slicer_path_conflict after the last sliceOnU1.
    private var lastConflict = ""

    /// `tower`: the wipe tower's front-left corner (printer mm), or the default.
    private func sliceOnU1(tower: SIMD2<Float>? = nil) throws -> String {
        let dir = scratchDir().appendingPathComponent(UUID().uuidString)
        let file = try importModelFile(at: fixtures.appendingPathComponent("parts.3mf"), outputDir: dir)
        guard let h = slicer_create() else { throw XCTSkip("slicer_create") }
        defer { slicer_destroy(h) }
        var petg = BuiltInMaterialProfiles.petg; petg.colour = "#0000FF"
        try SliceSetup.configure(h, printer: try u1(), material: BuiltInMaterialProfiles.pla,
                                 slice: SliceProfile(), toolMaterials: [petg])
        let object = file.objects[0]
        let model = PlacedModel(id: UUID(), url: object.url, name: object.name, geometry: nil,
                                transform: ModelTransform(), nativeURL: object.nativeURL,
                                extruder: object.extruder, parts: object.parts)
        if let tower { slicer_set_wipe_tower_position(h, tower.x, tower.y, 0) }
        let idx = slicer_add_model_object(h, try XCTUnwrap(object.nativeURL).path, 1)
        XCTAssertGreaterThanOrEqual(idx, 0, String(cString: slicer_last_error(h)))
        var t = SlicerModelTransform(); t.scale_x = 1; t.scale_y = 1; t.scale_z = 1
        XCTAssertEqual(slicer_set_object_transform(h, idx, &t), 0)
        XCTAssertNil(SliceSetup.applyTools(h, object: idx, model: model))
        XCTAssertEqual(slicer_slice(h, 0, 0), 0, String(cString: slicer_last_error(h)))
        let out = dir.appendingPathComponent("u1.gcode")
        XCTAssertEqual(slicer_export_gcode(h, out.path), 0, String(cString: slicer_last_error(h)))
        lastConflict = String(cString: slicer_path_conflict(h))
        return try String(contentsOf: out, encoding: .utf8)
    }

    func testFourToolSliceHasNoUnresolvedPlaceholders() throws {
        let gcode = try sliceOnU1()
        // Only the G-code body: the config footer lists the templates themselves.
        let body = gcode.components(separatedBy: "; CONFIG_BLOCK_START").first ?? gcode
        for line in body.split(separator: "\n") where !line.hasPrefix(";") && !line.hasPrefix("EXCLUDE_OBJECT_DEFINE") {
            XCTAssertFalse(line.contains("{") || line.contains("}") || line.contains("["), "unresolved: \(line)")
        }
        XCTAssertFalse(body.contains("Parsing error"))
        // OrcaSlicer's U1 start G-code feeds and calibrates all four tools.
        for i in 0..<4 { XCTAssertTrue(body.contains("SM_PRINT_AUTO_FEED EXTRUDER=\(i)\n"), "tool \(i + 1) not fed") }
        XCTAssertTrue(body.contains("PRINT_START"))
        XCTAssertTrue(body.contains("SM_PRINT_PREEXTRUDE_FILAMENT INDEX=1"))
        XCTAssertTrue(body.contains("SET_PRINT_STATS_INFO TOTAL_LAYER="))
        XCTAssertTrue(body.contains("EXCLUDE_OBJECT_DEFINE"))
        XCTAssertTrue(body.contains("BED_MESH_CALIBRATE mesh_min="))
        // PETG in tool 2 heats to its own temperature at the tool change.
        let petg = BuiltInMaterialProfiles.petg
        XCTAssertTrue(body.contains("M109 S\(petg.otherLayersTemp) T1") || body.contains("M109 S\(petg.firstLayerTemp) T1"))
        XCTAssertTrue(gcode.contains("; filament_colour = "))
    }

    // A model moved onto the wipe tower used to crash the slice.
    func testModelOverlappingWipeTowerDoesNotCrash() throws {
        let gcode = try sliceOnU1(tower: SIMD2(120, 120))   // the model sits on the bed centre
        XCTAssertTrue(gcode.contains("; filament_colour = "))
        let message = try XCTUnwrap(ContentView.pathConflictMessage(lastConflict), lastConflict)
        XCTAssertTrue(message.contains("runs into the wipe tower"), message)

        _ = try sliceOnU1()   // the default spot is clear of the model
        XCTAssertEqual(lastConflict, "")
    }

    // The U1 asks for 48×48 and 300×300 PNGs; PalmSlice renders and embeds them.
    @MainActor
    func testThumbnailsAreEmbedded() throws {
        let dir = scratchDir().appendingPathComponent(UUID().uuidString)
        let object = try XCTUnwrap(try importModelFile(at: fixtures.appendingPathComponent("parts.3mf"), outputDir: dir).objects.first)
        guard let h = slicer_create() else { throw XCTSkip("slicer_create") }
        defer { slicer_destroy(h) }
        try SliceSetup.configure(h, printer: try u1(), material: BuiltInMaterialProfiles.pla, slice: SliceProfile())
        XCTAssertEqual(slicer_enable_thumbnails(h, 1), 0)
        var sizes = [Int32](repeating: 0, count: 8)
        XCTAssertEqual(slicer_thumbnail_sizes(h, &sizes, 4), 2)
        XCTAssertEqual(Array(sizes.prefix(4)), [48, 48, 300, 300])

        let idx = slicer_add_model_object(h, try XCTUnwrap(object.nativeURL).path, 1)
        var t = SlicerModelTransform(); t.scale_x = 1; t.scale_y = 1; t.scale_z = 1
        XCTAssertEqual(slicer_set_object_transform(h, idx, &t), 0)
        XCTAssertEqual(slicer_slice(h, 0, 0), 0, String(cString: slicer_last_error(h)))

        var model = PlacedModel(id: UUID(), url: object.url, name: object.name, geometry: nil,
                                transform: ModelTransform(), nativeURL: object.nativeURL, parts: object.parts)
        model.geometry = try parseSTL(url: object.url, partFacetCounts: model.partFacetCounts)
        let pixels = try XCTUnwrap(ThumbnailRenderer.render(models: [model], palette: nil, width: 300, height: 300))
        XCTAssertEqual(pixels.count, 300 * 300 * 4)
        XCTAssertGreaterThan(stride(from: 3, to: pixels.count, by: 4).filter { pixels[$0] > 0 }.count, 300 * 300 / 20,
                             "the model should cover part of the image")
        XCTAssertEqual(slicer_set_thumbnail(h, 300, 300, pixels), 0)
        let small = try XCTUnwrap(ThumbnailRenderer.render(models: [model], palette: nil, width: 48, height: 48))
        XCTAssertEqual(slicer_set_thumbnail(h, 48, 48, small), 0)

        let out = dir.appendingPathComponent("thumb.gcode")
        XCTAssertEqual(slicer_export_gcode(h, out.path), 0, String(cString: slicer_last_error(h)))
        let gcode = try String(contentsOf: out, encoding: .utf8)
        XCTAssertTrue(gcode.contains("; thumbnail begin 48x48"))
        XCTAssertTrue(gcode.contains("; thumbnail begin 300x300"))
    }

    // Colour painting shows in the thumbnail, not just each part's tool colour.
    @MainActor
    func testThumbnailShowsPaint() throws {
        let dir = scratchDir().appendingPathComponent(UUID().uuidString)
        let object = try XCTUnwrap(try importModelFile(at: fixtures.appendingPathComponent("parts.3mf"), outputDir: dir).objects.first)
        var model = PlacedModel(id: UUID(), url: object.url, name: object.name, geometry: nil,
                                transform: ModelTransform(), nativeURL: object.nativeURL, parts: object.parts)
        model.geometry = try parseSTL(url: object.url, partFacetCounts: model.partFacetCounts)
        model.meshInfo = try parseSTLMeshInfo(url: object.url)
        // The fixture's parts use tools 1 and 2; tool 3 is the only red one.
        let white = HexColour(red: 1, green: 1, blue: 1)
        let palette = ToolPalette(physical: [white, white, HexColour(red: 1, green: 0, blue: 0)], mixes: [])
        func redPixels() throws -> Int {
            let px = try XCTUnwrap(ThumbnailRenderer.render(models: [model], palette: palette, width: 100, height: 100))
            var red = 0
            for i in stride(from: 0, to: px.count, by: 4) {
                let r = Int(px[i]), g = Int(px[i + 1]), a = Int(px[i + 3])
                if a > 0 && r > 60 && r > g * 3 { red += 1 }
            }
            return red
        }
        XCTAssertLessThan(try redPixels(), 50, "unpainted, the model is white")

        // Paint every triangle of the display STL with tool 3.
        let data = try Data(contentsOf: object.url)
        let count = Int(data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: 80, as: UInt32.self) })
        var paint = PaintMesh()
        data.withUnsafeBytes { raw in
            for t in 0..<count {
                for k in 0..<9 { paint.vertices.append(raw.loadUnaligned(fromByteOffset: 84 + t * 50 + 12 + k * 4, as: Float.self)) }
                paint.states.append(3)
            }
        }
        model.paint = paint
        XCTAssertGreaterThan(try redPixels(), 100 * 100 / 20, "painted, the model is tool 3 (red)")
    }
}
