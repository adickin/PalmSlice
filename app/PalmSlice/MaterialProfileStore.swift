import Foundation

/// The materials offered for the selected printer: its default filament and
/// OrcaSlicer's generic per type, the OrcaSlicer filaments the user picked
/// from the full list, and the user's own materials, which are stored as
/// changes only and work on every printer.
@MainActor
final class MaterialProfileStore: ObservableObject {
    @Published private(set) var profiles: [MaterialProfile] = []
    /// Remembered across launches.
    @Published var selectedProfileId: UUID? {
        didSet { defaults.set(selectedProfileId?.uuidString, forKey: Self.selectedKey) }
    }
    /// A load or save problem to show the user.
    @Published var storageError: String?
    private static let selectedKey = "lastMaterialID"

    var selectedProfile: MaterialProfile? {
        profiles.first { $0.id == selectedProfileId }
    }

    /// Materials loaded in tools 2, 3, … of a multi-tool printer (tool 1 is
    /// the selected profile). Missing or deleted entries fall back to tool 1's.
    @Published private(set) var toolMaterialIDs: [UUID] = []
    private static let toolMaterialsKey = "toolMaterialIDs"

    /// The material in a tool (1-based).
    func material(forTool tool: Int) -> MaterialProfile? {
        guard tool > 1, tool - 2 < toolMaterialIDs.count,
              let m = profiles.first(where: { $0.id == toolMaterialIDs[tool - 2] }) else { return selectedProfile }
        return m
    }

    /// Whether the tool has its own material (not tool 1's by default).
    func hasOwnMaterial(tool: Int) -> Bool {
        tool == 1 || (tool - 2 < toolMaterialIDs.count && profiles.contains { $0.id == toolMaterialIDs[tool - 2] })
    }

    /// Stands in for tools before the one being set that have no material of
    /// their own, so they keep following tool 1's.
    static let followsToolOne = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!

    func setMaterial(_ id: UUID, forTool tool: Int) {
        guard tool > 1 else { return select(id: id) }
        while toolMaterialIDs.count < tool - 1 { toolMaterialIDs.append(Self.followsToolOne) }
        toolMaterialIDs[tool - 2] = id
        defaults.set(toolMaterialIDs.map(\.uuidString), forKey: Self.toolMaterialsKey)
    }

    /// The tools (1…count) a material is loaded in.
    func tools(using id: UUID, count: Int) -> [Int] {
        (1...max(1, count)).filter { material(forTool: $0)?.id == id }
    }

    /// Materials for tools 2…count.
    func toolMaterials(count: Int) -> [MaterialProfile] {
        count < 2 ? [] : (2...count).compactMap { material(forTool: $0) }
    }

    /// The user's own materials (changes only), persisted.
    private var custom: [MaterialProfile] = []
    /// OrcaSlicer filaments picked from the full list, kept on the list.
    private var pinned: [String]
    private(set) var printerPreset: String?

    var systemProfiles: [MaterialProfile] { profiles.filter(\.isSystem) }
    var customProfiles: [MaterialProfile] { profiles.filter { !$0.isSystem } }

    // Saved materials were reset when defaults moved to OrcaSlicer (Nov 2026);
    // the old material_profiles.json is left in place, unread.
    private var storeURL: URL { directory.appendingPathComponent("materials.json") }

    /// Where the store's file and settings live: the app's Documents and
    /// standard defaults, or a test's own.
    private let directory: URL
    private let defaults: UserDefaults

    init(directory: URL = AppFolders.settings,
         defaults: UserDefaults = .standard) {
        self.directory = directory
        self.defaults = defaults
        pinned = defaults.stringArray(forKey: "pinnedFilaments") ?? []
    }

    // MARK: Load / Save

    func load(printerPreset: String? = nil) {
        self.printerPreset = printerPreset
        switch ProfileFile.load([MaterialProfile].self, from: storeURL) {
        case .loaded(let decoded):
            custom = decoded
        case .unreadable(let backup):
            storageError = ProfileFile.unreadableMessage("materials", backup: backup)
            fallthrough
        case .missing:
            custom = BuiltInMaterialProfiles.all
            save()
        }
        if selectedProfileId == nil {
            selectedProfileId = defaults.string(forKey: Self.selectedKey).flatMap(UUID.init(uuidString:))
        }
        toolMaterialIDs = (defaults.stringArray(forKey: Self.toolMaterialsKey) ?? [])
            .compactMap(UUID.init)
        rebuild()
    }

    /// Rebuilds the list for a printer; a selected filament the printer can't
    /// use switches to the printer's default filament.
    func setPrinter(_ printerPreset: String?) {
        guard printerPreset != self.printerPreset || profiles.isEmpty else { return }
        self.printerPreset = printerPreset
        rebuild()
    }

    private func rebuild() {
        let compatible = Set(PresetLibrary.filaments(forPrinter: printerPreset))
        var names = PresetLibrary.featuredFilaments(forPrinter: printerPreset)
        for name in pinned where compatible.contains(name) && !names.contains(name) { names.append(name) }
        profiles = names.map(MaterialProfile.system) + custom.map(resolved)
        if selectedProfileId == nil || !profiles.contains(where: { $0.id == selectedProfileId }) {
            selectedProfileId = profiles.first?.id
        }
    }

    /// The OrcaSlicer filament a material is shown and sliced over on this printer.
    func base(of material: MaterialProfile) -> String? {
        PresetLibrary.base(printerPreset: printerPreset, filamentPreset: material.basePreset,
                           filamentType: material.ownFilamentType)?.filament
    }

    /// A user material with its typed fields showing the result on this printer.
    func resolved(_ material: MaterialProfile) -> MaterialProfile {
        guard !material.isResolved else { return material }
        var m = material
        let colour = m.colour
        m.resolve(over: base(of: m).flatMap { PresetLibrary.settings(.filament, $0) } ?? [:])
        if m.extraSettings["filament_colour"] == nil, HexColour(colour) != nil { m.colour = colour }
        m.isResolved = true
        return m
    }

    /// The material as stored: only what it changes over its base here (its
    /// type and colour always kept, as they choose and show the base).
    func changesOnly(_ material: MaterialProfile) -> MaterialProfile {
        guard material.isResolved else { return material }
        var m = material
        m.isSystem = false
        m.keepChanges(from: base(of: m).flatMap { PresetLibrary.settings(.filament, $0) } ?? [:])
        m.extraSettings["filament_type"] = SlicerValue.strings([m.filamentType])
        m.extraSettings["filament_colour"] = SlicerValue.strings([m.colour])
        m.isResolved = false
        return m
    }

    /// Puts an OrcaSlicer filament on the list (from the full list) and returns its id.
    @discardableResult
    func pin(_ preset: String) -> UUID {
        if !pinned.contains(preset) {
            pinned.append(preset)
            defaults.set(pinned, forKey: "pinnedFilaments")
        }
        rebuild()
        return PresetLibrary.stableID(.filament, preset)
    }

    func save() {
        do { try ProfileFile.save(custom, to: storeURL) }
        catch { storageError = ProfileFile.saveFailedMessage("materials", error) }
    }

    // MARK: Mutations

    func add(_ profile: MaterialProfile) {
        custom.append(changesOnly(profile))
        save()
        rebuild()
    }

    /// Keeps an edited OrcaSlicer filament as the user's own copy (OrcaSlicer's
    /// aren't changed) and loads it in the tool it was edited for.
    @discardableResult
    func keepEdit(ofSystem draft: MaterialProfile, forTool tool: Int) -> UUID {
        var copy = draft
        copy.id = UUID()
        copy.isSystem = false
        if copy.name == MaterialProfile.system(draft.basePreset ?? "").name { copy.name = "My " + copy.name }
        add(copy)
        setMaterial(copy.id, forTool: tool)
        return copy.id
    }

    func update(_ profile: MaterialProfile) {
        guard !profile.isSystem, let idx = custom.firstIndex(where: { $0.id == profile.id }) else { return }
        custom[idx] = changesOnly(profile)
        save()
        rebuild()
    }

    /// Deletes a user material, or takes a picked OrcaSlicer filament off the list.
    func delete(id: UUID) {
        if let name = pinned.first(where: { PresetLibrary.stableID(.filament, $0) == id }) {
            pinned.removeAll { $0 == name }
            defaults.set(pinned, forKey: "pinnedFilaments")
        }
        custom.removeAll { $0.id == id }
        save()
        rebuild()
    }

    func select(id: UUID) {
        selectedProfileId = id
    }

    /// A user material as stored (changes only), for copying into a project.
    func stored(_ id: UUID) -> MaterialProfile? { custom.first { $0.id == id } }
    var storedProfiles: [MaterialProfile] { custom }
}
