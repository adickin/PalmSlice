import SwiftUI

/// Browses PalmSlice/Projects: folders to organise things, projects (folders
/// with a setup), and saved files. Browse mode opens projects and loads model
/// files onto the plate; pick mode chooses a folder to save into.
struct ProjectBrowserView: View {
    enum Mode {
        case browse(onLoadModel: (URL) -> Void)
        case pickFolder(initial: URL, onPick: (URL) -> Void)
    }

    let mode: Mode
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var projectStore: ProjectStore
    @State private var path: [URL] = []

    /// Where the browser opens: the folder being saved to, or the open project.
    private var startFolder: URL? {
        switch mode {
        case .pickFolder(let initial, _): return initial
        case .browse: return projectStore.currentFolder
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            FolderView(folder: AppFolders.projects, mode: mode, close: { dismiss() })
                .navigationDestination(for: URL.self) { url in
                    FolderView(folder: url, mode: mode, close: { dismiss() })
                }
        }
        .onAppear {
            // Opens at startFolder, with its parents to go back to.
            guard path.isEmpty, let start = startFolder,
                  let rel = AppFolders.relativePath(of: start), !rel.isEmpty else { return }
            var url = AppFolders.projects
            path = rel.split(separator: "/").map { url.appendPathComponent(String($0), isDirectory: true); return url }
        }
    }
}

private struct Entry: Identifiable, Hashable {
    let url: URL
    let isFolder: Bool
    let isProject: Bool
    var id: URL { url }
    var name: String { url.lastPathComponent }
    var ext: String { url.pathExtension.lowercased() }
    var isModel: Bool { supportedModelExtensions.contains(ext) }
}

private struct FolderView: View {
    let folder: URL
    let mode: ProjectBrowserView.Mode
    let close: () -> Void

    @EnvironmentObject private var projectStore: ProjectStore
    @EnvironmentObject private var profileStore: ProfileStore
    @EnvironmentObject private var sliceProfileStore: SliceProfileStore
    @EnvironmentObject private var materialProfileStore: MaterialProfileStore

    @State private var entries: [Entry] = []
    @State private var setup: ProjectSetup?
    @State private var naming: Naming?
    @State private var newName = ""
    @State private var deleting: Entry?
    @State private var sharing: URL?
    @State private var message: (title: String, text: String)?

    private enum Naming: Identifiable {
        case newFolder, newProject, rename(Entry)
        var id: String {
            switch self {
            case .newFolder: return "folder"
            case .newProject: return "project"
            case .rename(let e): return "rename " + e.url.path
            }
        }
    }

    private var isPicking: Bool { if case .pickFolder = mode { return true } else { return false } }
    private var isRoot: Bool { folder.standardizedFileURL == AppFolders.projects.standardizedFileURL }
    private var isCurrent: Bool { projectStore.currentFolder?.standardizedFileURL == folder.standardizedFileURL }

    var body: some View {
        List {
            if let setup, !isPicking { projectSection(setup) }

            let folders = entries.filter(\.isFolder)
            let files = entries.filter { !$0.isFolder }
            if !folders.isEmpty {
                Section(isPicking ? "Folders" : "Folders & Projects") {
                    ForEach(folders) { folderRow($0) }
                }
            }
            if !files.isEmpty && !isPicking {
                Section("Files") {
                    ForEach(files) { fileRow($0) }
                }
            }
            if entries.isEmpty || (isPicking && folders.isEmpty) {
                Section {
                    Text(emptyText).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(isRoot ? "Projects" : folder.lastPathComponent)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                if isRoot { Button(isPicking ? "Cancel" : "Done", action: close) }
            }
            // Deeper in, Back takes the leading spot.
            ToolbarItem(placement: .confirmationAction) {
                if !isRoot { Button(isPicking ? "Cancel" : "Done", action: close) }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button { start(.newFolder) } label: { Label("New Folder", systemImage: "folder.badge.plus") }
                    if !isPicking {
                        Button { start(.newProject) } label: { Label("New Project", systemImage: "cube.box") }
                    }
                } label: { Image(systemName: "plus") }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if case .pickFolder(_, let onPick) = mode {
                Button {
                    onPick(folder)
                    close()
                } label: {
                    Text("Save Here").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding()
                .background(.bar)
            }
        }
        .onAppear(perform: reload)
        .alert(namingTitle, isPresented: Binding(get: { naming != nil }, set: { if !$0 { naming = nil } })) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) { naming = nil }
            Button(namingAction) { finishNaming() }
        } message: {
            if case .newProject = naming {
                Text("The project starts with the current printer, quality and materials, and becomes where exports are saved.")
            }
        }
        .confirmationDialog("Delete “\(deleting?.name ?? "")”?", isPresented: Binding(
            get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button("Delete", role: .destructive) { if let e = deleting { delete(e) } }
        } message: {
            Text(deleting?.isFolder == true ? "Everything in it is deleted too." : "This can't be undone.")
        }
        .alert(message?.title ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message?.text ?? "")
        }
        .sheet(item: Binding(get: { sharing.map(SharedURL.init) }, set: { sharing = $0?.url })) {
            ShareSheetView(items: [$0.url]).ignoresSafeArea()
        }
    }

    private var emptyText: String {
        if isPicking { return "No folders here. Tap + to make one, or save here." }
        return isRoot ? "Nothing here yet. Tap + to make a folder or a project; exports save here."
                      : "Empty. Exports saved here show up in this list."
    }

    // MARK: - Rows

    @ViewBuilder
    private func projectSection(_ setup: ProjectSetup) -> some View {
        Section {
            if isCurrent {
                Label("Open — exports save here", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(Color.accentColor)
                Button { updateSetup() } label: {
                    Label("Update Setup from Current", systemImage: "arrow.triangle.2.circlepath")
                }
                Button(role: .destructive) { projectStore.close() } label: {
                    Label("Close Project", systemImage: "xmark.circle")
                }
            } else {
                Button { open(folder) } label: { Label("Open Project", systemImage: "folder.badge.gearshape") }
            }
        } header: {
            Text("Project")
        } footer: {
            Text(summary(setup))
        }
    }

    private func folderRow(_ e: Entry) -> some View {
        NavigationLink(value: e.url) {
            HStack {
                Label(e.name, systemImage: e.isProject ? "cube.box" : "folder")
                if projectStore.currentFolder?.standardizedFileURL == e.url.standardizedFileURL {
                    Spacer()
                    Text("Open").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .swipeActions(edge: .trailing) {
            if !isPicking {
                Button(role: .destructive) { deleting = e } label: { Label("Delete", systemImage: "trash") }
            }
            Button { start(.rename(e)) } label: { Label("Rename", systemImage: "pencil") }.tint(.orange)
        }
        .contextMenu {
            if e.isProject && !isPicking {
                Button { open(e.url) } label: { Label("Open Project", systemImage: "folder.badge.gearshape") }
            }
            Button { start(.rename(e)) } label: { Label("Rename", systemImage: "pencil") }
            if !isPicking {
                Button(role: .destructive) { deleting = e } label: { Label("Delete", systemImage: "trash") }
            }
        }
    }

    private func fileRow(_ e: Entry) -> some View {
        Button {
            if e.isModel { loadModel(e.url) } else { sharing = e.url }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Label(e.name, systemImage: icon(e))
                Text(details(e)).font(.caption).foregroundStyle(.secondary)
            }
        }
        .tint(.primary)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) { deleting = e } label: { Label("Delete", systemImage: "trash") }
            Button { start(.rename(e)) } label: { Label("Rename", systemImage: "pencil") }.tint(.orange)
        }
        .contextMenu {
            if e.isModel {
                Button { loadModel(e.url) } label: { Label("Load onto Plate", systemImage: "square.and.arrow.down") }
            }
            Button { sharing = e.url } label: { Label("Share…", systemImage: "square.and.arrow.up") }
            Button { start(.rename(e)) } label: { Label("Rename", systemImage: "pencil") }
            Button(role: .destructive) { deleting = e } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func icon(_ e: Entry) -> String {
        switch e.ext {
        case "gcode", "bgcode": return "doc.text"
        case "3mf": return "shippingbox"
        default: return e.isModel ? "cube" : "doc"
        }
    }

    private func details(_ e: Entry) -> String {
        let values = try? e.url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
        var parts: [String] = []
        if let size = values?.fileSize { parts.append(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)) }
        if let date = values?.contentModificationDate { parts.append(date.formatted(date: .abbreviated, time: .shortened)) }
        if e.isModel { parts.append("tap to load onto the plate") }
        return parts.joined(separator: " · ")
    }

    private func summary(_ s: ProjectSetup) -> String {
        func quality() -> String? {
            switch s.quality {
            case .system(let p): return PresetLibrary.shortName(p)
            case .custom(let q): return q.name
            case nil: return nil
            }
        }
        let mats: [String] = s.materials.enumerated().compactMap { i, ref in
            switch ref {
            case .system(let p): return PresetLibrary.shortName(p)
            case .custom(let m): return m.name
            case nil: return i == 0 ? nil : "(as tool 1)"
            }
        }
        var lines = [s.printer?.name ?? "No printer"]
        if let q = quality() { lines.append(q) }
        if !mats.isEmpty { lines.append(mats.joined(separator: ", ")) }
        return lines.joined(separator: " · ")
    }

    // MARK: - Actions

    private func reload() {
        let fm = FileManager.default
        let urls = (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey],
                                                 options: [.skipsHiddenFiles])) ?? []
        entries = urls.compactMap { url -> Entry? in
            let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            if !isDir && url.pathExtension == ProjectSetup.fileExtension { return nil }   // shown as the Project section
            return Entry(url: url, isFolder: isDir, isProject: isDir && ProjectStore.isProject(url))
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        setup = ProjectStore.setup(in: folder)
    }

    private func start(_ n: Naming) {
        if case .rename(let e) = n {
            newName = e.isFolder ? e.name : e.url.deletingPathExtension().lastPathComponent
        } else {
            newName = ""
        }
        naming = n
    }

    private var namingTitle: String {
        switch naming {
        case .newFolder: return "New Folder"
        case .newProject: return "New Project"
        case .rename: return "Rename"
        case nil: return ""
        }
    }

    private var namingAction: String {
        if case .rename = naming { return "Rename" }
        return "Create"
    }

    private func finishNaming() {
        guard let n = naming else { return }
        naming = nil
        let name = AppFolders.safeName(newName)
        guard !name.isEmpty else { return }
        do {
            switch n {
            case .newFolder:
                let url = folder.appendingPathComponent(name, isDirectory: true)
                guard !FileManager.default.fileExists(atPath: url.path) else {
                    throw ProjectError("There's already something called “\(name)” here.")
                }
                try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
            case .newProject:
                try projectStore.createProject(named: name, in: folder, printers: profileStore,
                                               qualities: sliceProfileStore, materials: materialProfileStore)
            case .rename(let e):
                let newURL = e.url.deletingLastPathComponent()
                    .appendingPathComponent(e.isFolder || e.ext.isEmpty ? name : name + "." + e.url.pathExtension)
                guard newURL.lastPathComponent != e.name else { return }
                guard !FileManager.default.fileExists(atPath: newURL.path) else {
                    throw ProjectError("There's already something called “\(newURL.lastPathComponent)” here.")
                }
                try FileManager.default.moveItem(at: e.url, to: newURL)
                if e.isFolder { projectStore.folderChanged(from: e.url, to: newURL) }
            }
        } catch {
            message = ("Couldn't Do That", error.localizedDescription)
        }
        reload()
    }

    private func delete(_ e: Entry) {
        do {
            try FileManager.default.removeItem(at: e.url)
            if e.isFolder { projectStore.folderChanged(from: e.url, to: nil) }
        } catch {
            message = ("Couldn't Delete", error.localizedDescription)
        }
        deleting = nil
        reload()
    }

    private func open(_ url: URL) {
        do {
            let notes = try projectStore.open(url, printers: profileStore, qualities: sliceProfileStore,
                                              materials: materialProfileStore)
            if notes.isEmpty { close() }
            else { message = ("Opened “\(url.lastPathComponent)”", notes.joined(separator: "\n")) }
        } catch {
            message = ("Couldn't Open Project", error.localizedDescription)
        }
    }

    private func updateSetup() {
        do {
            try projectStore.updateSetup(printers: profileStore, qualities: sliceProfileStore,
                                         materials: materialProfileStore)
            reload()
        } catch {
            message = ("Couldn't Save Setup", error.localizedDescription)
        }
    }

    private func loadModel(_ url: URL) {
        guard case .browse(let onLoadModel) = mode else { return }
        onLoadModel(url)
        close()
    }
}

private struct SharedURL: Identifiable {
    let url: URL
    var id: URL { url }
}
