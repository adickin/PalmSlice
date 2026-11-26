import XCTest
@testable import PalmSlice

/// Projects: a setup captured on one set of stores opens on another (a fresh
/// install, another device), reusing matching profiles and adding the rest.
@MainActor
final class ProjectTests: XCTestCase {
    private struct Stores {
        let printers: ProfileStore
        let qualities: SliceProfileStore
        let materials: MaterialProfileStore
    }

    private func freshStores() -> Stores {
        let dir = scratchDir(), defaults = scratchDefaults()
        let s = Stores(printers: ProfileStore(directory: dir, defaults: defaults),
                       qualities: SliceProfileStore(directory: dir, defaults: defaults),
                       materials: MaterialProfileStore(directory: dir, defaults: defaults))
        s.printers.load()
        s.qualities.load(printerPreset: nil)
        s.materials.load(printerPreset: nil)
        return s
    }

    private let u1 = "Snapmaker U1 (0.4 nozzle)"

    /// A U1 with a user quality, a user material in tool 1, an OrcaSlicer
    /// filament in tool 2, and tool 3 following tool 1.
    private func configuredStores() throws -> (Stores, systemFilament: String) {
        let s = freshStores()
        let printer = try XCTUnwrap(s.printers.selectFromLibrary(u1))
        XCTAssertGreaterThanOrEqual(printer.numberOfExtruders, 3)
        s.qualities.setPrinter(u1)
        s.materials.setPrinter(u1)

        s.qualities.add(BuiltInSliceProfiles.rcPlane)
        s.qualities.select(id: BuiltInSliceProfiles.rcPlane.id)

        var pla = BuiltInMaterialProfiles.pla
        pla.name = "My Test PLA"
        s.materials.add(pla)
        s.materials.select(id: pla.id)

        let featured = Set(PresetLibrary.featuredFilaments(forPrinter: u1))
        let filament = try XCTUnwrap(PresetLibrary.filaments(forPrinter: u1).first { !featured.contains($0) })
        s.materials.setMaterial(s.materials.pin(filament), forTool: 2)
        return (s, filament)
    }

    private func capture(_ s: Stores, name: String = "Piper Cub") -> ProjectSetup {
        ProjectSetup.capture(name: name, printers: s.printers, qualities: s.qualities, materials: s.materials)
    }

    @discardableResult
    private func apply(_ setup: ProjectSetup, to s: Stores) -> [String] {
        setup.apply(printers: s.printers, qualities: s.qualities, materials: s.materials)
    }

    func testCaptureRecordsEachTool() throws {
        let (s, filament) = try configuredStores()
        let setup = capture(s)
        XCTAssertEqual(setup.printer?.systemPreset, u1)
        guard case .custom(let q) = setup.quality else { return XCTFail("quality should be a copy") }
        XCTAssertEqual(q.name, BuiltInSliceProfiles.rcPlane.name)
        XCTAssertFalse(q.isResolved, "stored as changes only")
        guard case .custom(let m) = setup.materials.first ?? nil else { return XCTFail("tool 1 should be a copy") }
        XCTAssertEqual(m.name, "My Test PLA")
        guard case .system(let preset) = setup.materials[1] else { return XCTFail("tool 2 should be a preset") }
        XCTAssertEqual(preset, filament)
        XCTAssertNil(setup.materials[2] ?? nil, "tool 3 follows tool 1")
    }

    func testRoundTripsThroughItsFile() throws {
        let (s, _) = try configuredStores()
        let url = scratchDir().appendingPathComponent("Piper Cub.palmslice")
        try capture(s).save(to: url)
        let loaded = try XCTUnwrap(ProjectSetup.load(from: url))
        XCTAssertEqual(loaded.name, "Piper Cub")
        XCTAssertEqual(loaded.printer?.id, s.printers.selectedProfile?.id)
        XCTAssertEqual(loaded.materials.count, capture(s).materials.count)
    }

    func testOpensOnAFreshInstallThenReusesWhatItAdded() throws {
        let (a, filament) = try configuredStores()
        let setup = capture(a)
        let b = freshStores()

        let notes = apply(setup, to: b)
        XCTAssertEqual(notes.count, 3, "added the printer, quality and material: \(notes)")
        XCTAssertEqual(b.printers.selectedProfile?.systemPreset, u1)
        XCTAssertEqual(b.qualities.selectedProfile?.name, BuiltInSliceProfiles.rcPlane.name)
        XCTAssertEqual(b.qualities.selectedProfile?.wallCount, 1)
        XCTAssertEqual(b.materials.selectedProfile?.name, "My Test PLA")
        XCTAssertEqual(b.materials.material(forTool: 2)?.id, PresetLibrary.stableID(.filament, filament))
        XCTAssertFalse(b.materials.hasOwnMaterial(tool: 3))

        // Opening it again matches everything: nothing new.
        let counts = (b.printers.profiles.count, b.qualities.storedProfiles.count, b.materials.storedProfiles.count)
        XCTAssertEqual(apply(setup, to: b), [])
        XCTAssertEqual(counts.0, b.printers.profiles.count)
        XCTAssertEqual(counts.1, b.qualities.storedProfiles.count)
        XCTAssertEqual(counts.2, b.materials.storedProfiles.count)
    }

    func testEditedProfileKeepsTheProjectsCopySeparate() throws {
        let (a, _) = try configuredStores()
        let setup = capture(a)
        // Change the quality after the project was saved.
        var q = try XCTUnwrap(a.qualities.selectedProfile)
        q.wallCount = 3
        a.qualities.update(q)

        let notes = apply(setup, to: a)
        XCTAssertEqual(a.qualities.selectedProfile?.wallCount, 1, "the project's own copy is used")
        XCTAssertEqual(a.qualities.selectedProfile?.name, BuiltInSliceProfiles.rcPlane.name + " (Piper Cub)")
        XCTAssertEqual(notes.count, 1, "\(notes)")
    }

    func testSystemQualityIsSelectedByPreset() throws {
        let s = freshStores()
        s.printers.selectFromLibrary(u1)
        s.qualities.setPrinter(u1)
        let quality = try XCTUnwrap(PresetLibrary.qualities(forPrinter: u1).last)
        s.qualities.select(id: PresetLibrary.stableID(.print, quality))
        let setup = capture(s)

        let b = freshStores()
        apply(setup, to: b)
        XCTAssertEqual(b.qualities.selectedProfile?.basePreset, quality)
    }

    // MARK: - Project folders

    func testCreateOpenAndRename() throws {
        let (s, _) = try configuredStores()
        let root = scratchDir(), defaults = scratchDefaults()
        let store = ProjectStore(root: root, defaults: defaults)
        let planes = root.appendingPathComponent("RC Planes", isDirectory: true)
        try FileManager.default.createDirectory(at: planes, withIntermediateDirectories: true)

        let folder = try store.createProject(named: "Piper Cub", in: planes, printers: s.printers,
                                             qualities: s.qualities, materials: s.materials)
        XCTAssertTrue(ProjectStore.isProject(folder))
        XCTAssertFalse(ProjectStore.isProject(planes))
        XCTAssertEqual(store.currentName, "Piper Cub")
        XCTAssertEqual(store.defaultSaveFolder.standardizedFileURL, folder.standardizedFileURL)
        XCTAssertThrowsError(try store.createProject(named: "Piper Cub", in: planes, printers: s.printers,
                                                     qualities: s.qualities, materials: s.materials))

        // Remembered across launches, by its path under Projects.
        XCTAssertEqual(ProjectStore(root: root, defaults: defaults).currentName, "Piper Cub")

        // Renaming a parent folder keeps the project open at its new path.
        let renamed = root.appendingPathComponent("Planes", isDirectory: true)
        try FileManager.default.moveItem(at: planes, to: renamed)
        store.folderChanged(from: planes, to: renamed)
        XCTAssertEqual(AppFolders.relativePath(of: try XCTUnwrap(store.currentFolder), under: root), "Planes/Piper Cub")

        store.folderChanged(from: renamed, to: nil)
        XCTAssertNil(store.currentFolder)
        XCTAssertEqual(store.defaultSaveFolder, root)
    }

    func testOpenAppliesTheSetup() throws {
        let (a, _) = try configuredStores()
        let root = scratchDir()
        let store = ProjectStore(root: root, defaults: scratchDefaults())
        let folder = try store.createProject(named: "Hooks", in: root, printers: a.printers,
                                             qualities: a.qualities, materials: a.materials)
        store.close()
        let b = freshStores()
        _ = try store.open(folder, printers: b.printers, qualities: b.qualities, materials: b.materials)
        XCTAssertEqual(store.currentName, "Hooks")
        XCTAssertEqual(b.printers.selectedProfile?.systemPreset, u1)
        XCTAssertThrowsError(try store.open(root, printers: b.printers, qualities: b.qualities, materials: b.materials))
    }

    // MARK: - App folders

    func testSettingsMoveOutOfDocumentsOnce() throws {
        let docs = scratchDir(), settings = scratchDir().appendingPathComponent("Profiles")
        let defaults = scratchDefaults()
        let fm = FileManager.default
        for name in ["printer_profiles.json", "materials.json", "material_profiles.json",
                     "slice_qualities.json.bad-2026", "notes.txt"] {
            try Data(name.utf8).write(to: docs.appendingPathComponent(name))
        }
        try fm.createDirectory(at: settings, withIntermediateDirectories: true)
        try Data("newer".utf8).write(to: settings.appendingPathComponent("materials.json"))

        AppFolders.prepare(documents: docs, settings: settings, defaults: defaults)
        XCTAssertTrue(fm.fileExists(atPath: docs.appendingPathComponent("Projects").path))
        XCTAssertTrue(fm.fileExists(atPath: docs.appendingPathComponent("Models").path))
        XCTAssertEqual(try String(contentsOf: settings.appendingPathComponent("printer_profiles.json")), "printer_profiles.json")
        XCTAssertEqual(try String(contentsOf: settings.appendingPathComponent("materials.json")), "newer", "never overwritten")
        XCTAssertTrue(fm.fileExists(atPath: settings.appendingPathComponent("Legacy/material_profiles.json").path))
        XCTAssertTrue(fm.fileExists(atPath: settings.appendingPathComponent("Legacy/slice_qualities.json.bad-2026").path))
        XCTAssertTrue(fm.fileExists(atPath: docs.appendingPathComponent("notes.txt").path), "the user's own files stay")

        // Once only: a store file appearing later in Documents isn't moved.
        try Data("x".utf8).write(to: docs.appendingPathComponent("slice_qualities.json"))
        AppFolders.prepare(documents: docs, settings: settings, defaults: defaults)
        XCTAssertTrue(fm.fileExists(atPath: docs.appendingPathComponent("slice_qualities.json").path))
    }

    func testExportSavesGCodeAndOptionalPlate() throws {
        let src = scratchDir(), folder = scratchDir().appendingPathComponent("Piper Cub")
        let gcode = src.appendingPathComponent("slice.gcode"), plate = src.appendingPathComponent("slice.3mf")
        try Data("g1".utf8).write(to: gcode)
        try Data("p1".utf8).write(to: plate)
        let fm = FileManager.default

        // Plate off (the default): only the G-code.
        let first = try XCTUnwrap(AppFolders.saveExport(gcode: gcode, plate: nil, as: "wing.gcode", in: folder, onClash: .ask))
        XCTAssertEqual(first.lastPathComponent, "wing.gcode")
        XCTAssertFalse(fm.fileExists(atPath: folder.appendingPathComponent("wing.3mf").path))

        // A clash asks first and saves nothing.
        try Data("g2".utf8).write(to: gcode)
        XCTAssertNil(try AppFolders.saveExport(gcode: gcode, plate: nil, as: "wing.gcode", in: folder, onClash: .ask))
        XCTAssertEqual(try String(contentsOf: first), "g1")

        // Replace overwrites; Keep Both numbers the G-code and its plate together.
        _ = try AppFolders.saveExport(gcode: gcode, plate: nil, as: "wing.gcode", in: folder, onClash: .replace)
        XCTAssertEqual(try String(contentsOf: first), "g2")
        let both = try XCTUnwrap(AppFolders.saveExport(gcode: gcode, plate: plate, as: "wing.gcode", in: folder, onClash: .keepBoth))
        XCTAssertEqual(both.lastPathComponent, "wing (2).gcode")
        XCTAssertEqual(try String(contentsOf: folder.appendingPathComponent("wing (2).3mf")), "p1")
    }

    func testUniqueNames() throws {
        let dir = scratchDir()
        let url = dir.appendingPathComponent("wing.gcode")
        XCTAssertEqual(AppFolders.uniqueURL(url), url)
        try Data().write(to: url)
        XCTAssertEqual(AppFolders.uniqueURL(url).lastPathComponent, "wing (2).gcode")
        XCTAssertEqual(AppFolders.safeName("  a/b:c "), "a-b-c")
        XCTAssertEqual(AppFolders.displayPath(of: dir.appendingPathComponent("A/B"), under: dir), "Projects › A › B")
        XCTAssertEqual(ProjectSetup.freeName("PLA", taken: ["PLA"], project: "Cub"), "PLA (Cub)")
    }
}
