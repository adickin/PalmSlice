import Foundation

@MainActor
final class ProfileStore: ObservableObject {
    @Published var profiles: [PrinterProfile] = []
    /// Remembered across launches.
    @Published var selectedProfileId: UUID? {
        didSet { defaults.set(selectedProfileId?.uuidString, forKey: Self.selectedKey) }
    }
    private static let selectedKey = "lastPrinterID"
    /// A load or save problem to show the user.
    @Published var storageError: String?
    /// Set once load() has run (DEBUG launch hooks wait for it).
    @Published private(set) var isLoaded = false

    var selectedProfile: PrinterProfile? {
        profiles.first { $0.id == selectedProfileId }
    }

    private var storeURL: URL { directory.appendingPathComponent("printer_profiles.json") }

    /// Where the store's file and settings live: the app's Documents and
    /// standard defaults, or a test's own.
    private let directory: URL
    private let defaults: UserDefaults

    init(directory: URL = AppFolders.settings,
         defaults: UserDefaults = .standard) {
        self.directory = directory
        self.defaults = defaults
    }

    // Bump this any time BuiltInProfiles changes in a way that would break
    // existing saved profiles (e.g. gcode syntax fix, renamed fields).
    // On mismatch the saved file is discarded and the list starts empty.
    private static let seedVersion = 2
    private static let seedVersionKey = "profileSeedVersion"

    // MARK: Load / Save

    func load() {
        let savedVersion = defaults.integer(forKey: Self.seedVersionKey)
        let versionMatch = savedVersion >= Self.seedVersion

        var decoded: [PrinterProfile] = []
        if versionMatch {
            switch ProfileFile.load([PrinterProfile].self, from: storeURL) {
            case .loaded(let p): decoded = p
            case .unreadable(let backup): storageError = ProfileFile.unreadableMessage("printers", backup: backup)
            case .missing: break
            }
        }
        let seeding = decoded.isEmpty
        if !seeding {
            profiles = decoded
        } else {
            // Nothing is seeded: the user picks their printer from the library.
            profiles = []
            defaults.set(Self.seedVersion, forKey: Self.seedVersionKey)
        }

        let migrated = retireCustomEnder3S1()
        let linked = linkSystemPresets()
        let orca = OrcaMigration.once("printer", defaults: defaults) {
            for i in profiles.indices {
                profiles[i].extraSettings = OrcaMigration.normalize(profiles[i].extraSettings)
                if let key = profiles[i].builtInKey, let name = BuiltInProfiles.systemPresetNames[key] {
                    profiles[i].systemPreset = name
                } else {
                    profiles[i].systemPreset = OrcaMigration.preset(.printer, profiles[i].systemPreset)
                }
            }
        }
        // Built-in printers copied before the move kept PrusaSlicer's preset
        // values (start G-code, limits…); take OrcaSlicer's, keeping the name,
        // identity and verified state.
        let refreshed = OrcaMigration.once("printerDefaults", defaults: defaults) {
            for i in profiles.indices {
                guard let key = profiles[i].builtInKey,
                      let entry = BuiltInProfiles.entries.first(where: { $0.key == key }),
                      var fresh = BuiltInProfiles.profile(for: entry) else { continue }
                fresh.id = profiles[i].id
                fresh.name = profiles[i].name
                fresh.verified = profiles[i].verified
                profiles[i] = fresh
            }
        }
        // A fresh seed is already library-style; only older saved lists move.
        let library = OrcaMigration.once("printerLibrary", defaults: defaults) {
            if !seeding { moveToLibrary() }
        }
        if (migrated || linked || orca || refreshed || library) && !profiles.isEmpty {
            save()
        }

        if selectedProfileId == nil,
           let saved = defaults.string(forKey: Self.selectedKey).flatMap(UUID.init(uuidString:)),
           profiles.contains(where: { $0.id == saved }) {
            selectedProfileId = saved
        }
        if selectedProfileId == nil || !profiles.contains(where: { $0.id == selectedProfileId }) {
            selectedProfileId = (profiles.first { $0.verified } ?? profiles.first)?.id
        }
        isLoaded = true
    }

    // Saved copies of built-in printers from before profiles were based on
    // PrusaSlicer presets: link each to its system preset.
    private func linkSystemPresets() -> Bool {
        var changed = false
        for i in profiles.indices where profiles[i].systemPreset == nil {
            if let key = profiles[i].builtInKey, let name = BuiltInProfiles.systemPresetNames[key] {
                profiles[i].systemPreset = name
                changed = true
            }
        }
        return changed
    }

    // One-time migration: the original hand-written "Ender 3 S1" built-in was
    // replaced by the PrusaSlicer vendor profile once that was print-tested.
    // Removes the old profile and promotes the vendor one to Verified (under
    // its new name, unless the user renamed it). Runs once, so a later
    // "Mark Untested" sticks.
    private static let retiredEnderKey = "retiredCustomEnder3S1"

    private func retireCustomEnder3S1() -> Bool {
        // The replacement comes from the presets: without them, retry next launch.
        guard PresetLibrary.isLoaded, !defaults.bool(forKey: Self.retiredEnderKey) else { return false }
        defaults.set(true, forKey: Self.retiredEnderKey)

        let replacement = BuiltInProfiles.entries[0]
        profiles.removeAll { p in
            p.builtInKey == "ender3s1" || (p.builtInKey == nil && p.name == "Ender 3 S1")
        }
        if let idx = profiles.firstIndex(where: { $0.builtInKey == replacement.key }) {
            profiles[idx].verified = true
            if profiles[idx].name == "Creality Ender-3 S1 (PrusaSlicer)" {
                profiles[idx].name = replacement.name
            }
            // Keep verified profiles at the top so the fallback selection lands on it.
            let p = profiles.remove(at: idx)
            profiles.insert(p, at: 0)
        }
        return true
    }

    // One-time move to the full printer library: older versions seeded every
    // built-in printer into the list. Drop the seeded copies the user never
    // changed (they're all still in the library), and count the selected
    // printer as used so it heads the list.
    private func moveToLibrary() {
        // The printer load() will select: the saved one if it's still there,
        // else its fallback. That one always stays, so the list never empties.
        let saved = selectedProfileId
            ?? defaults.string(forKey: Self.selectedKey).flatMap(UUID.init(uuidString:))
        let current = saved.flatMap { id in profiles.contains { $0.id == id } ? id : nil }
            ?? (profiles.first { $0.verified } ?? profiles.first)?.id
        profiles.removeAll { p in
            guard p.id != current, let key = p.builtInKey,
                  let entry = BuiltInProfiles.entries.first(where: { $0.key == key }),
                  var fresh = BuiltInProfiles.profile(for: entry) else { return false }
            fresh.id = p.id
            fresh.name = p.name
            fresh.verified = p.verified
            fresh.lastUsed = p.lastUsed
            if fresh.extruders.count == p.extruders.count {   // ids are random per copy
                for j in fresh.extruders.indices { fresh.extruders[j].id = p.extruders[j].id }
            }
            return Self.encoded(fresh) == Self.encoded(p)
        }
        if let i = profiles.firstIndex(where: { $0.id == current }), profiles[i].lastUsed == nil {
            profiles[i].lastUsed = Date()
        }
    }

    private static func encoded(_ p: PrinterProfile) -> Data? {
        let e = JSONEncoder()
        e.outputFormatting = .sortedKeys
        return try? e.encode(p)
    }

    func save() {
        do { try ProfileFile.save(profiles, to: storeURL) }
        catch { storageError = ProfileFile.saveFailedMessage("printers", error) }
    }

    // MARK: Mutations

    func add(_ profile: PrinterProfile) {
        var p = profile
        normalizeExtruders(&p)
        profiles.append(p)
        save()
    }

    func update(_ profile: PrinterProfile) {
        guard let idx = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        var p = profile
        normalizeExtruders(&p)
        profiles[idx] = p
        save()
    }

    func delete(id: UUID) {
        profiles.removeAll { $0.id == id }
        if selectedProfileId == id {
            selectedProfileId = profiles.first?.id
        }
        save()
    }

    func select(id: UUID) {
        selectedProfileId = id
    }

    /// Records a successful slice with the printer, moving it to the top of
    /// the picker's Recently Used list.
    func markUsed(id: UUID) {
        guard let idx = profiles.firstIndex(where: { $0.id == id }) else { return }
        profiles[idx].lastUsed = Date()
        save()
    }

    /// The saved copy of a library printer preset, if it's been picked before.
    func libraryCopy(of preset: String) -> PrinterProfile? {
        profiles.first { p in
            p.systemPreset == preset && (p.builtInKey != nil || p.name == preset)
        }
    }

    /// Selects a library printer, adding it to the saved printers on first
    /// use. Untested unless it's one PalmSlice has print-tested.
    @discardableResult
    func selectFromLibrary(_ preset: String) -> PrinterProfile? {
        if let existing = libraryCopy(of: preset) {
            select(id: existing.id)
            return existing
        }
        guard let printer = PrinterProfile(
            systemPreset: preset, name: BuiltInProfiles.displayName(forPreset: preset),
            builtInKey: BuiltInProfiles.libraryKey,
            verified: BuiltInProfiles.verifiedPresets.contains(preset)) else { return nil }
        add(printer)
        select(id: printer.id)
        return printer
    }

    // MARK: Helpers

    // Ensures extruders array length == numberOfExtruders.
    private func normalizeExtruders(_ p: inout PrinterProfile) {
        let target = max(1, p.numberOfExtruders)
        while p.extruders.count < target { p.extruders.append(ExtruderProfile()) }
        if p.extruders.count > target { p.extruders = Array(p.extruders.prefix(target)) }
    }
}
