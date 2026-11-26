import Foundation

/// A profile in a project: an OrcaSlicer preset by name (they ship with the
/// app), or a full copy of the user's own profile (as stored: changes only).
enum ProfileRef<P: Codable>: Codable {
    case system(preset: String)
    case custom(P)
}

/// A project's setup: what its files are sliced with. Saved as
/// "<project>.palmslice" (JSON) in the project folder. Holds copies of the
/// user's profiles, so a project still opens after one is edited or deleted,
/// or on another device.
struct ProjectSetup: Codable {
    static let fileExtension = "palmslice"
    static let currentVersion = 1

    var version = Self.currentVersion
    var name: String
    var printer: PrinterProfile?
    var quality: ProfileRef<SliceProfile>?
    /// Index 0 is tool 1; nil for a tool that follows tool 1's material.
    var materials: [ProfileRef<MaterialProfile>?] = []
    var savedAt = Date()

    // MARK: - Capture

    @MainActor
    static func capture(name: String, printers: ProfileStore, qualities: SliceProfileStore,
                        materials: MaterialProfileStore) -> ProjectSetup {
        var setup = ProjectSetup(name: name)
        setup.printer = printers.selectedProfile
        if let q = qualities.selectedProfile {
            if q.isSystem, let preset = q.basePreset { setup.quality = .system(preset: preset) }
            else if let stored = qualities.stored(q.id) { setup.quality = .custom(stored) }
        }
        func ref(_ m: MaterialProfile?) -> ProfileRef<MaterialProfile>? {
            guard let m else { return nil }
            if m.isSystem, let preset = m.basePreset { return .system(preset: preset) }
            return materials.stored(m.id).map { .custom($0) }
        }
        let tools = max(1, setup.printer?.numberOfExtruders ?? 1)
        setup.materials = [ref(materials.selectedProfile)]
        if tools > 1 {
            for tool in 2...tools {
                setup.materials.append(materials.hasOwnMaterial(tool: tool) ? ref(materials.material(forTool: tool)) : nil)
            }
        }
        return setup
    }

    // MARK: - Apply

    /// Selects the setup's printer, quality and materials, reusing the user's
    /// profiles where one has the same settings and adding the project's copy
    /// otherwise. Returns notes on anything added or substituted.
    @MainActor
    func apply(printers: ProfileStore, qualities: SliceProfileStore,
               materials: MaterialProfileStore) -> [String] {
        var notes: [String] = []

        // 1. Printer, then the per-printer lists, so steps 2–3 find their ids.
        if let printer {
            let id: UUID
            if let match = Self.matchPrinter(printer, in: printers.profiles) {
                id = match.id
            } else {
                var copy = printer
                if printers.profiles.contains(where: { $0.id == copy.id }) { copy.id = UUID() }
                copy.name = Self.freeName(copy.name, taken: printers.profiles.map(\.name), project: name)
                copy.lastUsed = nil
                printers.add(copy)
                id = copy.id
                notes.append("Added printer “\(copy.name)”.")
            }
            printers.select(id: id)
        }
        let preset = printers.selectedProfile?.systemPreset
        qualities.setPrinter(preset)
        materials.setPrinter(preset)

        // 2. Quality.
        switch quality {
        case .system(let p):
            let id = PresetLibrary.stableID(.print, p)
            if qualities.profiles.contains(where: { $0.id == id }) {
                qualities.select(id: id)
            } else {
                notes.append("This printer has no quality “\(PresetLibrary.shortName(p))”, so its default is used.")
            }
        case .custom(let q):
            let (id, added) = Self.place(q, stored: qualities.storedProfiles, project: name,
                                         add: { qualities.add($0) })
            qualities.select(id: id)
            if let added { notes.append("Added quality “\(added)”.") }
        case nil:
            break
        }

        // 3. Materials, tool by tool.
        for (index, ref) in self.materials.enumerated() {
            let tool = index + 1
            var id: UUID?
            switch ref {
            case .system(let p):
                if PresetLibrary.filaments(forPrinter: preset).contains(p) {
                    id = materials.pin(p)
                } else {
                    notes.append("“\(PresetLibrary.shortName(p))” doesn't suit this printer, so tool \(tool) keeps its material.")
                }
            case .custom(let m):
                let (placed, added) = Self.place(m, stored: materials.storedProfiles, project: name,
                                                 add: { materials.add($0) })
                id = placed
                if let added { notes.append("Added material “\(added)”.") }
            case nil:
                if tool > 1 { materials.setMaterial(MaterialProfileStore.followsToolOne, forTool: tool) }
            }
            if let id { materials.setMaterial(id, forTool: tool) }
        }
        return notes
    }

    // MARK: - Matching

    /// An existing printer with the same settings: the same one (by id) if
    /// it's unchanged, else any with identical settings, preferring the name.
    static func matchPrinter(_ printer: PrinterProfile, in profiles: [PrinterProfile]) -> PrinterProfile? {
        let key = comparable(printer)
        let same = profiles.filter { comparable($0) == key }
        return same.first { $0.id == printer.id } ?? same.first { $0.name == printer.name } ?? same.first
    }

    /// A printer's settings without its identity and bookkeeping.
    private static func comparable(_ p: PrinterProfile) -> Data? {
        var p = p
        p.id = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
        p.name = ""
        p.verified = false
        p.lastUsed = nil
        p.builtInKey = nil
        for i in p.extruders.indices { p.extruders[i].id = p.id }
        let e = JSONEncoder()
        e.outputFormatting = .sortedKeys
        return try? e.encode(p)
    }

    /// Finds a stored user profile with the same settings as `profile`, or
    /// adds the project's copy. Returns its id, and its name if it was added.
    @MainActor
    static func place<P: SlicerSettingsConvertible & Identifiable & ProjectProfile>(
        _ profile: P, stored: [P], project: String, add: (P) -> Void) -> (UUID, String?) where P.ID == UUID {
        let same = stored.filter { $0.matchKey == profile.matchKey }
        if let match = same.first(where: { $0.id == profile.id })
            ?? same.first(where: { $0.name == profile.name }) ?? same.first {
            return (match.id, nil)
        }
        var copy = profile
        if stored.contains(where: { $0.id == copy.id }) { copy.id = UUID() }
        copy.name = freeName(copy.name, taken: stored.map(\.name), project: project)
        add(copy)
        return (copy.id, copy.name)
    }

    /// `name`, or "name (project)" if a different profile already has it.
    static func freeName(_ name: String, taken: [String], project: String) -> String {
        guard taken.contains(name) else { return name }
        let base = "\(name) (\(project))"
        var candidate = base
        var n = 2
        while taken.contains(candidate) { candidate = "\(base) \(n)"; n += 1 }
        return candidate
    }

    // MARK: - File

    static func load(from url: URL) -> ProjectSetup? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return try? d.decode(ProjectSetup.self, from: data)
    }

    func save(to url: URL) throws {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        try e.encode(self).write(to: url, options: .atomic)
    }
}

/// What a stored user profile is compared by when a project is opened.
protocol ProjectProfile {
    var id: UUID { get set }
    var name: String { get set }
    var matchKey: [String: String] { get }
}

extension SliceProfile: ProjectProfile {
    var matchKey: [String: String] { extraSettings }
}

extension MaterialProfile: ProjectProfile {
    var matchKey: [String: String] {
        var k = extraSettings
        k["__base"] = basePreset ?? ""
        return k
    }
}
