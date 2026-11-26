import XCTest
@testable import PalmSlice

/// The printer picker's library model: older seeded lists shrink to what the
/// user chose or changed, library picks are added once, slices mark use.
@MainActor
final class PrinterLibraryTests: XCTestCase {
    private var dir: URL!
    private var defaults: UserDefaults!
    private var suite = ""

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        suite = "PrinterLibraryTests." + UUID().uuidString
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: dir)
    }

    func testOldSeededListKeepsOnlySelectedAndEdited() throws {
        var old = BuiltInProfiles.all
        XCTAssertGreaterThan(old.count, 3)
        let selected = old[1].id
        old[2].bedZ += 10                      // user-edited: kept
        let edited = old[2].id
        var custom = PrinterProfile(); custom.name = "Home-made"
        old.append(custom)
        try ProfileFile.save(old, to: dir.appendingPathComponent("printer_profiles.json"))
        defaults.set(2, forKey: "profileSeedVersion")
        defaults.set(selected.uuidString, forKey: "lastPrinterID")
        // Earlier migrations an existing install has already run.
        for key in ["orcaMigrated.printer", "orcaMigrated.printerDefaults", "retiredCustomEnder3S1"] {
            defaults.set(true, forKey: key)
        }

        let store = ProfileStore(directory: dir, defaults: defaults)
        store.load()
        XCTAssertEqual(Set(store.profiles.map(\.id)), [selected, edited, custom.id])
        XCTAssertEqual(store.selectedProfileId, selected)
        XCTAssertNotNil(store.selectedProfile?.lastUsed, "the selected printer counts as used")
    }

    func testMissingSelectionKeepsAFallbackPrinter() throws {
        try ProfileFile.save(Array(BuiltInProfiles.all.prefix(4)), to: dir.appendingPathComponent("printer_profiles.json"))
        defaults.set(2, forKey: "profileSeedVersion")
        defaults.set(UUID().uuidString, forKey: "lastPrinterID")   // no longer in the list
        for key in ["orcaMigrated.printer", "orcaMigrated.printerDefaults", "retiredCustomEnder3S1"] {
            defaults.set(true, forKey: key)
        }
        let store = ProfileStore(directory: dir, defaults: defaults)
        store.load()
        XCTAssertEqual(store.profiles.count, 1)
        XCTAssertNotNil(store.selectedProfile?.lastUsed)
    }

    func testFreshInstallSeedsNothing() throws {
        let store = ProfileStore(directory: dir, defaults: defaults)
        store.load()
        XCTAssertTrue(store.profiles.isEmpty)
        XCTAssertNil(store.selectedProfile)
        // A pick then survives a relaunch (the empty start isn't re-seeded over it).
        let picked = try XCTUnwrap(store.selectFromLibrary(PresetLibrary.fallbackPrinter))
        XCTAssertTrue(picked.verified, "the print-tested printer needs no warning")
        let again = ProfileStore(directory: dir, defaults: defaults)
        again.load()
        XCTAssertEqual(again.selectedProfileId, picked.id)
    }

    func testLibraryPickAddsOnceAndSliceMarksUsed() throws {
        let store = ProfileStore(directory: dir, defaults: defaults)
        store.load()
        let preset = try XCTUnwrap(PresetLibrary.names(.printer).first { !BuiltInProfiles.verifiedPresets.contains($0) })
        let first = try XCTUnwrap(store.selectFromLibrary(preset))
        XCTAssertFalse(first.verified)
        XCTAssertNil(first.lastUsed)
        XCTAssertEqual(store.selectFromLibrary(preset)?.id, first.id, "a second pick reuses the copy")
        XCTAssertEqual(store.profiles.filter { $0.systemPreset == preset }.count, 1)
        store.markUsed(id: first.id)
        XCTAssertNotNil(store.libraryCopy(of: preset)?.lastUsed)
    }
}
