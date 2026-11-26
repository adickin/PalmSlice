import Foundation

/// Where PalmSlice keeps things. The Documents folder is what the Files app
/// shows as "PalmSlice", so it only holds the user's own files:
///
///     Projects/   saved slices, in any folders the user makes; a folder
///                 holding a .palmslice file is a project (see ProjectSetup)
///     Models/     a place for model files; Add Model opens here
///
/// The profile stores' JSON lives in Application Support, out of sight.
enum AppFolders {
    static var documents: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static var projects: URL { documents.appendingPathComponent("Projects", isDirectory: true) }
    static var models: URL { documents.appendingPathComponent("Models", isDirectory: true) }
    static var settings: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Profiles", isDirectory: true)
    }

    /// The profile stores' files.
    static let storeFiles = ["printer_profiles.json", "materials.json", "slice_qualities.json"]
    /// Files older versions kept in Documents that nothing reads any more.
    static let legacyFiles = ["material_profiles.json", "slice_profiles.json"]

    /// Creates the folders and, once, moves the stores' files out of Documents.
    /// Runs at launch, before the stores load.
    static func prepare(defaults: UserDefaults = .standard) {
        prepare(documents: documents, settings: settings, defaults: defaults)
    }

    private static let movedKey = "settingsMovedOutOfDocuments"

    static func prepare(documents: URL, settings: URL, defaults: UserDefaults) {
        let fm = FileManager.default
        for dir in [documents.appendingPathComponent("Projects", isDirectory: true),
                    documents.appendingPathComponent("Models", isDirectory: true), settings] {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        guard !defaults.bool(forKey: movedKey) else { return }
        let legacy = settings.appendingPathComponent("Legacy", isDirectory: true)
        let names = (try? fm.contentsOfDirectory(atPath: documents.path)) ?? []
        var failed = false
        for name in names {
            // A store's file (and any ".bad-<date>" copy of it) goes with the
            // store; the stale ones are kept, out of the way.
            let base = name.components(separatedBy: ".bad-").first ?? name
            let dest: URL
            if storeFiles.contains(base) && base == name {
                dest = settings.appendingPathComponent(name)
            } else if storeFiles.contains(base) || legacyFiles.contains(base) {
                try? fm.createDirectory(at: legacy, withIntermediateDirectories: true)
                dest = legacy.appendingPathComponent(name)
            } else {
                continue
            }
            let source = documents.appendingPathComponent(name)
            if fm.fileExists(atPath: dest.path) { continue }   // never overwrite
            do { try fm.moveItem(at: source, to: dest) } catch { failed = true }
        }
        if !failed { defaults.set(true, forKey: movedKey) }
    }

    // MARK: - Saving

    enum ClashPolicy { case ask, replace, keepBoth }

    /// Copies a sliced G-code (and its plate .3mf, if given, named to match)
    /// into `folder` as `fileName`. On a name clash: `.ask` saves nothing and
    /// returns nil; `.replace` overwrites; `.keepBoth` numbers the new files
    /// ("wing (2).gcode") until neither name is taken. Returns the G-code's URL.
    static func saveExport(gcode: URL, plate: URL?, as fileName: String, in folder: URL,
                           onClash: ClashPolicy) throws -> URL? {
        let fm = FileManager.default
        let plateFor = { (g: URL) in g.deletingPathExtension().appendingPathExtension("3mf") }
        let taken = { (g: URL) in fm.fileExists(atPath: g.path) || (plate != nil && fm.fileExists(atPath: plateFor(g).path)) }
        var dest = folder.appendingPathComponent(fileName)
        if taken(dest) {
            switch onClash {
            case .ask: return nil
            case .replace: break
            case .keepBoth:
                let stem = dest.deletingPathExtension().lastPathComponent, ext = dest.pathExtension
                var n = 2
                while taken(dest) { dest = folder.appendingPathComponent("\(stem) (\(n)).\(ext)"); n += 1 }
            }
        }
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        for (source, target) in [(gcode, dest)] + (plate.map { [($0, plateFor(dest))] } ?? []) {
            if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
            try fm.copyItem(at: source, to: target)
        }
        return dest
    }

    // MARK: - Paths

    /// A folder's path under Projects ("" for Projects itself), for storing:
    /// the app's container path changes between installs.
    static func relativePath(of url: URL, under root: URL = projects) -> String? {
        let base = root.standardizedFileURL.resolvingSymlinksInPath().path
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        if path == base { return "" }
        guard path.hasPrefix(base + "/") else { return nil }
        return String(path.dropFirst(base.count + 1))
    }

    static func url(forRelative path: String, under root: URL = projects) -> URL {
        path.isEmpty ? root : root.appendingPathComponent(path, isDirectory: true)
    }

    /// "Projects › RC Planes › Piper Cub" for showing where a folder is.
    static func displayPath(of url: URL, under root: URL = projects) -> String {
        guard let rel = relativePath(of: url, under: root) else { return url.lastPathComponent }
        return (["Projects"] + rel.split(separator: "/").map(String.init)).joined(separator: " › ")
    }

    /// `url`, or "name (2).ext", "name (3).ext"… if that's taken.
    static func uniqueURL(_ url: URL) -> URL {
        let fm = FileManager.default
        guard fm.fileExists(atPath: url.path) else { return url }
        let dir = url.deletingLastPathComponent()
        let ext = url.pathExtension
        let stem = url.deletingPathExtension().lastPathComponent
        for n in 2... {
            let name = ext.isEmpty ? "\(stem) (\(n))" : "\(stem) (\(n)).\(ext)"
            let candidate = dir.appendingPathComponent(name)
            if !fm.fileExists(atPath: candidate.path) { return candidate }
        }
        return url
    }

    /// A name usable as a file or folder name: no path separators, trimmed.
    static func safeName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
    }
}
