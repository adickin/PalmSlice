import SwiftUI

/// The printer picker: printers used to slice (most recent first), the
/// user's other saved printers, and every printer in OrcaSlicer's library,
/// grouped by vendor. Picking a library printer the first time adds it to the
/// saved printers, with a warning unless PalmSlice has print-tested it.
struct ProfilePickerView: View {
    @EnvironmentObject var profileStore: ProfileStore
    @Environment(\.dismiss) private var dismiss

    @State private var showAddEditor = false
    @State private var showIniImport = false
    @State private var profileToEdit: PrinterProfile? = nil
    @State private var pendingLibraryPreset: String? = nil
    @State private var search = ""
    /// Library printers by vendor, loaded off the main thread.
    @State private var library: [(vendor: String, printers: [String])]? = nil

    private func matches(_ text: String) -> Bool {
        let terms = search.lowercased().split(separator: " ")
        let t = text.lowercased()
        return terms.allSatisfy { t.contains($0) }
    }

    private var usedProfiles: [PrinterProfile] {
        profileStore.profiles
            .filter { $0.lastUsed != nil && matches($0.name) }
            .sorted { ($0.lastUsed ?? .distantPast) > ($1.lastUsed ?? .distantPast) }
    }
    private var otherProfiles: [PrinterProfile] {
        profileStore.profiles.filter { $0.lastUsed == nil && matches($0.name) }
    }

    var body: some View {
        NavigationStack {
            List {
                if profileStore.profiles.isEmpty && search.isEmpty {
                    Section {
                        Label("Find your printer in the library below, or tap + to define your own.",
                              systemImage: "printer")
                            .foregroundStyle(.secondary)
                    } header: {
                        Text("Choose Your Printer")
                    }
                }
                if !usedProfiles.isEmpty {
                    Section {
                        ForEach(usedProfiles) { row($0) }
                    } header: {
                        Text("Recently Used")
                    }
                }
                if !otherProfiles.isEmpty {
                    Section {
                        ForEach(otherProfiles) { row($0) }
                    } header: {
                        Text("My Printers")
                    } footer: {
                        Text("Printers you've picked, made or imported. Ones you slice with move to Recently Used.")
                    }
                }
                librarySections
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Search printers")
            .iniImporter(PrinterProfile.self, isPresented: $showIniImport) { imported in
                for profile in imported { profileStore.add(profile) }
                if let last = imported.last { profileStore.select(id: last.id) }
            }
            .navigationTitle("Printer")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Done") { dismiss() },
                trailing: Menu {
                    Button("Custom Printer") { showAddEditor = true }
                    Button("Import .ini…") { showIniImport = true }
                } label: {
                    Image(systemName: "plus")
                }
            )
            .sheet(isPresented: $showAddEditor) {
                PrinterProfileEditorView(mode: .add)
            }
            .sheet(item: $profileToEdit) { profile in
                PrinterProfileEditorView(mode: .edit, profile: profile)
            }
            .alert(
                "Untested Printer",
                isPresented: Binding(
                    get: { pendingLibraryPreset != nil },
                    set: { if !$0 { pendingLibraryPreset = nil } }
                )
            ) {
                Button("Cancel", role: .cancel) { pendingLibraryPreset = nil }
                Button("Use This Printer") {
                    if let preset = pendingLibraryPreset { profileStore.selectFromLibrary(preset) }
                    pendingLibraryPreset = nil
                }
            } message: {
                Text("\(pendingLibraryPreset.map(BuiltInProfiles.displayName(forPreset:)) ?? "This printer") hasn't been tested with PalmSlice. Its bed size, start/end G-code and limits come from OrcaSlicer's printer library as-is and may not match your printer.\n\nWatch the start of your first few prints closely, ready to stop the printer if anything looks wrong.")
            }
            .task {
                library = await Task.detached(priority: .userInitiated) {
                    let vendors = PresetLibrary.printerVendors
                    let grouped = Dictionary(grouping: PresetLibrary.names(.printer)) { vendors[$0] ?? "Other" }
                    return grouped.keys
                        .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
                        .map { (vendor: $0, printers: grouped[$0]!.sorted {
                            $0.localizedStandardCompare($1) == .orderedAscending }) }
                }.value
            }
        }
    }

    // MARK: - Library

    @ViewBuilder
    private var librarySections: some View {
        if let library {
            if search.isEmpty {
                Section {
                    ForEach(library, id: \.vendor) { group in
                        DisclosureGroup {
                            ForEach(group.printers, id: \.self, content: libraryRow)
                        } label: {
                            HStack {
                                Text(group.vendor)
                                Spacer()
                                Text("\(group.printers.count)").foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Printer Library")
                } footer: {
                    Text("Every printer in OrcaSlicer's library. Only those marked with a seal have been print-tested with PalmSlice.")
                }
            } else {
                let hits = library.flatMap { g in g.printers.filter { matches($0) || matches(g.vendor + " " + $0) } }
                Section("Printer Library") {
                    if hits.isEmpty {
                        Text("No printers match “\(search)”.").foregroundStyle(.secondary)
                    } else {
                        ForEach(hits, id: \.self, content: libraryRow)
                    }
                }
            }
        } else {
            Section("Printer Library") {
                HStack { ProgressView(); Text("Loading…").foregroundStyle(.secondary) }
            }
        }
    }

    private func libraryRow(_ preset: String) -> some View {
        let copy = profileStore.libraryCopy(of: preset)
        let selected = copy != nil && copy?.id == profileStore.selectedProfileId
        let verified = copy?.verified ?? BuiltInProfiles.verifiedPresets.contains(preset)
        return Button {
            pickLibrary(preset)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                Text(preset)
                    .foregroundStyle(.primary)
                    .fontWeight(selected ? .semibold : .regular)
                Spacer()
                if verified {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
                        .accessibilityLabel("Print-tested")
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// First pick of an untested library printer warns; after that (or for a
    /// tested one) it's selected straight away.
    private func pickLibrary(_ preset: String) {
        if profileStore.libraryCopy(of: preset) != nil || BuiltInProfiles.verifiedPresets.contains(preset) {
            profileStore.selectFromLibrary(preset)
        } else {
            pendingLibraryPreset = preset
        }
    }

    // MARK: - Saved printers

    private func row(_ profile: PrinterProfile) -> some View {
        ProfileRowView(
            profile: profile,
            isSelected: profileStore.selectedProfileId == profile.id,
            onSelect: { profileStore.select(id: profile.id) },
            onOpen:   { profileToEdit = profile },
            onDelete: { profileStore.delete(id: profile.id) },
            onToggleVerified: { setVerified(profile, !profile.verified) },
            canDelete: true
        )
    }

    private func setVerified(_ profile: PrinterProfile, _ verified: Bool) {
        guard profile.verified != verified else { return }
        var updated = profile
        updated.verified = verified
        profileStore.update(updated)
    }
}

private struct ProfileRowView: View {
    let profile: PrinterProfile
    let isSelected: Bool
    let onSelect: () -> Void
    let onOpen: () -> Void
    let onDelete: () -> Void
    let onToggleVerified: () -> Void
    let canDelete: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Tap circle to make this the active printer
            Button(action: onSelect) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.plain)

            // Tap name/details area to open editor
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        if !profile.verified {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                        Text(profile.name)
                            .foregroundStyle(.primary)
                            .fontWeight(isSelected ? .semibold : .regular)
                    }
                    Text(bedSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
        .swipeActions(edge: .trailing) {
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
            .disabled(!canDelete)
        }
        .swipeActions(edge: .leading) {
            Button(action: onToggleVerified) {
                Label(
                    profile.verified ? "Mark Untested" : "Mark Verified",
                    systemImage: profile.verified ? "questionmark.circle" : "checkmark.circle"
                )
            }
            .tint(profile.verified ? .orange : .green)
        }
        .contextMenu {
            Button(action: onToggleVerified) {
                Label(
                    profile.verified ? "Mark as Untested" : "Mark as Verified",
                    systemImage: profile.verified ? "questionmark.circle" : "checkmark.circle"
                )
            }
        }
    }

    private var bedSummary: String {
        String(format: "%.0f × %.0f × %.0f mm · %@",
               profile.bedX, profile.bedY, profile.bedZ, profile.gcodeFlavor.rawValue)
    }
}
