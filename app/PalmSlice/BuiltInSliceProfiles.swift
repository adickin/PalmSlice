import Foundation

/// PalmSlice's own qualities: only what they deliberately change, applied over
/// the printer's OrcaSlicer quality nearest their layer height. None are
/// seeded at the moment: everyday qualities (Draft, Standard, Fine…) come from
/// OrcaSlicer for each printer, and a user's saved qualities keep a link
/// (`builtInName`) to one of these only for Reset to Default.
enum BuiltInSliceProfiles {
    static let all: [SliceProfile] = []

    static func template(named name: String?) -> SliceProfile? { all.first { $0.builtInName == name } }
}
