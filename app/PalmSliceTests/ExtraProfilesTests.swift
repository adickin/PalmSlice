import XCTest
@testable import PalmSlice

/// The optional profiles in extra-profiles/ (not shipped in the app) import
/// through Import .ini with their settings intact.
final class ExtraProfilesTests: XCTestCase {
    private func file(_ name: String) throws -> (text: String, name: String) {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../extra-profiles/\(name).ini").standardized
        return (try String(contentsOf: url, encoding: .utf8), url.lastPathComponent)
    }

    func testMaterialImports() throws {
        let f = try file("eSUN PLA-LW (Lightweight)")
        let m = try XCTUnwrap(ProfileIni.profiles(MaterialProfile.self, from: f.text, fileName: f.name).first)
        XCTAssertEqual(m.name, "eSUN PLA-LW (Lightweight)")
        XCTAssertEqual(m.otherLayersTemp, 240)
        XCTAssertEqual(m.extrusionMultiplier, 0.5, accuracy: 1e-6)
        XCTAssertEqual(m.retractionLength, 0.01, accuracy: 1e-6)
    }

    func testQualitiesImport() throws {
        let rc = try file("3DLabPrint RC Plane (LW-PLA 0.3 mm)")
        let p = try XCTUnwrap(ProfileIni.profiles(SliceProfile.self, from: rc.text, fileName: rc.name).first)
        XCTAssertEqual(p.name, "3DLabPrint RC Plane (LW-PLA 0.3 mm)")
        XCTAssertEqual(p.wallCount, 1)
        XCTAssertEqual(p.layerHeight, 0.3, accuracy: 1e-6)
        XCTAssertEqual(p.slicerSettings()["slicing_mode"], "even_odd")

        let lw = try file("Lightweight LW-PLA (0.2 mm)")
        let q = try XCTUnwrap(ProfileIni.profiles(SliceProfile.self, from: lw.text, fileName: lw.name).first)
        XCTAssertEqual(q.wallCount, 2)
        XCTAssertEqual(q.infillDensity, 10)
    }
}
