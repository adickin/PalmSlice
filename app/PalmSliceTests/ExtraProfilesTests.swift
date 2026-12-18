import XCTest
@testable import PalmSlice

/// The optional profiles in extra-profiles/<printer>/ (not shipped in the app)
/// import through Import .ini with their settings intact.
final class ExtraProfilesTests: XCTestCase {
    private let printers = ["Creality Ender-3 S1", "Snapmaker U1"]

    private func file(_ printer: String, _ name: String) throws -> (text: String, name: String) {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../extra-profiles/\(printer)/\(name).ini").standardized
        return (try String(contentsOf: url, encoding: .utf8), url.lastPathComponent)
    }

    func testMaterialImports() throws {
        for printer in printers {
            let f = try file(printer, "eSUN PLA-LW (Lightweight)")
            let m = try XCTUnwrap(ProfileIni.profiles(MaterialProfile.self, from: f.text, fileName: f.name).first)
            XCTAssertEqual(m.name, "eSUN PLA-LW (Lightweight)", printer)
            XCTAssertEqual(m.otherLayersTemp, 240, printer)
            XCTAssertEqual(m.firstLayerTemp, 240, printer)
            XCTAssertEqual(m.extrusionMultiplier, 0.5, accuracy: 1e-6, printer)
            XCTAssertEqual(m.retractionLength, 0.01, accuracy: 1e-6, printer)
            XCTAssertEqual(m.maxFanSpeed, 50, printer)
        }
    }

    func testQualitiesImport() throws {
        for printer in printers {
            let rc = try file(printer, "3DLabPrint RC Plane (LW-PLA 0.3 mm)")
            let p = try XCTUnwrap(ProfileIni.profiles(SliceProfile.self, from: rc.text, fileName: rc.name).first)
            XCTAssertEqual(p.name, "3DLabPrint RC Plane (LW-PLA 0.3 mm)", printer)
            XCTAssertEqual(p.wallCount, 1, printer)
            XCTAssertEqual(p.layerHeight, 0.3, accuracy: 1e-6, printer)
            XCTAssertEqual(p.slicerSettings()["slicing_mode"], "even_odd", printer)
            XCTAssertEqual(p.slicerSettings()["wall_generator"], "classic", printer)

            let lw = try file(printer, "Lightweight LW-PLA (0.2 mm)")
            let q = try XCTUnwrap(ProfileIni.profiles(SliceProfile.self, from: lw.text, fileName: lw.name).first)
            XCTAssertEqual(q.wallCount, 2, printer)
            XCTAssertEqual(q.infillDensity, 10, printer)
            XCTAssertEqual(q.slicerSettings()["outer_wall_speed"], "45", printer)
        }
    }

    // The U1 files keep the U1's own machine-dependent defaults, but every
    // speed stays slow enough for steady LW-PLA foaming.
    func testU1QualitiesAreU1BasedAndSlow() throws {
        for name in ["Lightweight LW-PLA (0.2 mm)", "3DLabPrint RC Plane (LW-PLA 0.3 mm)"] {
            let s = SettingsText.parse(try file("Snapmaker U1", name).text)
            XCTAssertEqual(s["default_acceleration"], "10000", name)
            for key in ["gap_infill_speed", "support_speed", "bridge_speed", "travel_speed"] {
                let v = try XCTUnwrap(s[key].flatMap(Double.init), "\(name) \(key)")
                XCTAssertLessThanOrEqual(v, 150, "\(name) \(key)")
            }
        }
    }

    // A file imported in the wrong picker is refused, with a message naming
    // the right picker, instead of becoming an empty profile.
    func testWrongPickerIsRefused() throws {
        let material = try file("Snapmaker U1", "eSUN PLA-LW (Lightweight)")
        XCTAssertTrue(ProfileIni.profiles(SliceProfile.self, from: material.text, fileName: material.name).isEmpty)
        XCTAssertEqual(ProfileIni.nothingToImport(SliceProfile.self, text: material.text, fileName: material.name),
                       "eSUN PLA-LW (Lightweight).ini is a material, not a quality. Import it from the Material picker.")

        let quality = try file("Snapmaker U1", "3DLabPrint RC Plane (LW-PLA 0.3 mm)")
        XCTAssertTrue(ProfileIni.profiles(MaterialProfile.self, from: quality.text, fileName: quality.name).isEmpty)
        XCTAssertEqual(ProfileIni.nothingToImport(MaterialProfile.self, text: quality.text, fileName: quality.name),
                       "3DLabPrint RC Plane (LW-PLA 0.3 mm).ini is a quality, not a material. Import it from the Quality picker.")
        XCTAssertTrue(ProfileIni.profiles(PrinterProfile.self, from: quality.text, fileName: quality.name).isEmpty)
    }
}
