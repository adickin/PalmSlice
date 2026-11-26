import Foundation

/// The open project, if any: a folder under Projects holding a .palmslice
/// setup. Exports save into it by default, and saving a slice there records
/// the setup it was sliced with.
@MainActor
final class ProjectStore: ObservableObject {
    /// The open project's folder; nil when no project is open.
    @Published private(set) var currentFolder: URL?
    @Published private(set) var currentSetup: ProjectSetup?
    /// A problem to show the user.
    @Published var error: String?

    private let root: URL
    private let defaults: UserDefaults
    private static let currentKey = "currentProject"

    init(root: URL = AppFolders.projects, defaults: UserDefaults = .standard) {
        self.root = root
        self.defaults = defaults
        if let rel = defaults.string(forKey: Self.currentKey) {
            let folder = AppFolders.url(forRelative: rel, under: root)
            if let setup = Self.setup(in: folder) {
                currentFolder = folder
                currentSetup = setup
            }
        }
    }

    var currentName: String? { currentFolder?.lastPathComponent }

    /// Where an export saves by default: the open project, else Projects.
    var defaultSaveFolder: URL { currentFolder ?? root }

    // MARK: - Files

    /// The setup file in a folder, if it's a project.
    static func setupURL(in folder: URL) -> URL? {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let files = names.filter { ($0 as NSString).pathExtension == ProjectSetup.fileExtension }.sorted()
        // Prefer "<folder>.palmslice" if there are several.
        let preferred = files.first { ($0 as NSString).deletingPathExtension == folder.lastPathComponent }
        return (preferred ?? files.first).map { folder.appendingPathComponent($0) }
    }

    static func isProject(_ folder: URL) -> Bool { setupURL(in: folder) != nil }

    static func setup(in folder: URL) -> ProjectSetup? {
        setupURL(in: folder).flatMap(ProjectSetup.load(from:))
    }

    // MARK: - Actions

    /// Makes a project folder in `parent` with the current selections as its
    /// setup, and opens it.
    @discardableResult
    func createProject(named rawName: String, in parent: URL, printers: ProfileStore,
                       qualities: SliceProfileStore, materials: MaterialProfileStore) throws -> URL {
        let name = AppFolders.safeName(rawName)
        guard !name.isEmpty else { throw ProjectError("A project needs a name.") }
        let folder = parent.appendingPathComponent(name, isDirectory: true)
        guard !FileManager.default.fileExists(atPath: folder.path) else {
            throw ProjectError("There's already something called “\(name)” here.")
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let setup = ProjectSetup.capture(name: name, printers: printers, qualities: qualities, materials: materials)
        try setup.save(to: folder.appendingPathComponent(name + "." + ProjectSetup.fileExtension))
        setCurrent(folder, setup)
        return folder
    }

    /// Opens a project: applies its setup and makes it the save location.
    /// Returns notes on profiles added or substituted.
    func open(_ folder: URL, printers: ProfileStore, qualities: SliceProfileStore,
              materials: MaterialProfileStore) throws -> [String] {
        guard let setup = Self.setup(in: folder) else {
            throw ProjectError("“\(folder.lastPathComponent)” has no project file that PalmSlice can read.")
        }
        let notes = setup.apply(printers: printers, qualities: qualities, materials: materials)
        setCurrent(folder, setup)
        return notes
    }

    /// Records the current selections as the open project's setup.
    func updateSetup(printers: ProfileStore, qualities: SliceProfileStore,
                     materials: MaterialProfileStore) throws {
        guard let folder = currentFolder else { return }
        let url = Self.setupURL(in: folder)
            ?? folder.appendingPathComponent(folder.lastPathComponent + "." + ProjectSetup.fileExtension)
        let setup = ProjectSetup.capture(name: folder.lastPathComponent, printers: printers,
                                         qualities: qualities, materials: materials)
        try setup.save(to: url)
        currentSetup = setup
    }

    func close() { setCurrent(nil, nil) }

    /// Keeps the open project pointing at its folder after a rename or move,
    /// and closes it if it was deleted.
    func folderChanged(from old: URL, to new: URL?) {
        guard let current = currentFolder,
              let rel = AppFolders.relativePath(of: current, under: old) else { return }
        if let new {
            let moved = AppFolders.url(forRelative: rel, under: new)
            setCurrent(moved, Self.setup(in: moved) ?? currentSetup)
        } else {
            close()
        }
    }

    private func setCurrent(_ folder: URL?, _ setup: ProjectSetup?) {
        currentFolder = folder
        currentSetup = setup
        defaults.set(folder.flatMap { AppFolders.relativePath(of: $0, under: root) }, forKey: Self.currentKey)
    }
}

struct ProjectError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
