import SwiftUI
import FamilyControls

/// Create or edit a group: name, apps, and when it blocks.
/// An app can only be in one group, so apps already in another group must be
/// moved here or dropped before saving. `onSave` removes moved apps from their old groups.
struct GroupEditorView: View {
    @State private var group: BlockGroup
    let isNew: Bool
    let otherGroups: [BlockGroup]
    let onSave: (BlockGroup) -> Void

    @State private var showingPicker = false
    /// Groups whose shared apps the user chose to move here.
    @State private var movingFrom: Set<UUID> = []
    @Environment(\.dismiss) private var dismiss

    init(group: BlockGroup, isNew: Bool, otherGroups: [BlockGroup] = [], onSave: @escaping (BlockGroup) -> Void) {
        _group = State(initialValue: group)
        self.isNew = isNew
        self.otherGroups = otherGroups
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("App Group Name", text: $group.name)
                }

                Section {
                    BlockedAppsList(group: group)
                    Button(group.hasApps ? "Edit apps" : "Choose apps") { showingPicker = true }
                } header: {
                    Text("Apps")
                } footer: {
                    if !group.hasApps {
                        Text("Choose at least one app to save this group.")
                    }
                }

                ForEach(overlapping) { other in
                    sharedAppsSection(with: other)
                }

                ScheduleSection(group: $group)

                Section {
                    Toggle("Limit opens per day", isOn: limitsOpens)
                    if group.opensPerDay != nil {
                        Picker("Opens a day", selection: opensPerDay) {
                            ForEach(Self.opensChoices, id: \.self) { opens in
                                Text("\(opens)").tag(opens)
                            }
                        }
                    }
                    Picker("Open duration", selection: $group.unlockMinutes) {
                        ForEach(durationChoices, id: \.self) { minutes in
                            Text("\(minutes) min").tag(minutes)
                        }
                    }
                    Picker("Open delay", selection: openDelay) {
                        ForEach(Self.delayChoices, id: \.self) { seconds in
                            Text(seconds == 0 ? "None" : "\(seconds) sec").tag(seconds)
                        }
                    }
                } header: {
                    Text("Opens")
                } footer: {
                    Text("With an open delay, the app opens that many seconds after you tap Unlock. Opens reset at midnight.")
                }
            }
            .navigationTitle(isNew ? "New group" : "Edit group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        group.name = group.name.trimmingCharacters(in: .whitespaces)
                        onSave(group)
                        dismiss()
                    }
                    .disabled(group.name.trimmingCharacters(in: .whitespaces).isEmpty || !group.hasApps || !unresolved.isEmpty)
                }
            }
            .familyActivityPicker(isPresented: DemoMode.isOn ? .constant(false) : $showingPicker, selection: $group.selection)
            .sheet(isPresented: DemoMode.isOn ? $showingPicker : .constant(false)) {
                DemoAppPicker(selected: demoApps)
            }
        }
    }

    /// Other groups that share apps with this one.
    private var overlapping: [BlockGroup] {
        otherGroups.filter { group.overlaps($0) }
    }

    /// Shared apps still waiting for Move or Remove.
    private var unresolved: [BlockGroup] {
        overlapping.filter { !movingFrom.contains($0.id) || !canMove(from: $0) }
    }

    /// A strict group's apps are locked, and a group can't be left with no apps.
    private func canMove(from other: BlockGroup) -> Bool {
        !other.isStrict(at: .now) && other.removingItems(of: group).hasApps
    }

    private func sharedAppsSection(with other: BlockGroup) -> some View {
        let strict = other.isStrict(at: .now)
        let movable = canMove(from: other)
        return Section {
            BlockedAppsList(group: group.shared(with: other))
            if movingFrom.contains(other.id) && movable {
                Text("Moves here when you save.")
                    .foregroundStyle(.secondary)
                Button("Undo") { movingFrom.remove(other.id) }
            } else {
                if movable {
                    Button("Move to this group") { movingFrom.insert(other.id) }
                }
                Button("Remove from this group", role: .destructive) {
                    group = group.removingItems(of: other)
                }
            }
        } header: {
            Text("Already in \(other.name)")
        } footer: {
            if strict {
                Text("An app can only be in one group, and \(other.name) is in strict mode, so its apps can't move.")
            } else if !movable {
                Text("An app can only be in one group, and moving these would leave \(other.name) with no apps.")
            } else {
                Text("An app can only be in one group.")
            }
        }
    }

    static let delayChoices = [0, 5, 10, 15, 20, BlockGroup.maxOpenDelay]
    /// 0 means the block screen never offers Unlock for this group.
    static let opensChoices = Array(0...20)
    private static let durationOptions = [1, 2, 5, 10, 15, 20, 30, 45, 60]

    /// The standard durations, plus the group's own if it was set to something else before.
    private var durationChoices: [Int] {
        Set(Self.durationOptions + [group.unlockMinutes]).sorted()
    }

    private var openDelay: Binding<Int> {
        Binding(
            get: { group.openDelay },
            set: { group.openDelaySeconds = $0 }
        )
    }

    private var limitsOpens: Binding<Bool> {
        Binding(
            get: { group.opensPerDay != nil },
            set: { group.opensPerDay = $0 ? 3 : nil }
        )
    }

    private var opensPerDay: Binding<Int> {
        Binding(
            get: { group.opensPerDay ?? 0 },
            set: { group.opensPerDay = $0 }
        )
    }

    /// The demo picker works with a set; the group keeps the apps in picker order.
    private var demoApps: Binding<Set<String>> {
        Binding(
            get: { Set(group.demoApps) },
            set: { picked in group.demoApps = DemoMode.apps.map(\.name).filter(picked.contains) }
        )
    }
}

#Preview {
    GroupEditorView(group: BlockGroup.samples[0], isNew: false) { _ in }
}
