import SwiftUI

/// Strict mode's preset lengths, plus the two sheets for picking an end time or a custom length.
enum StrictModeChoice {
    /// Preset lengths for the Turn on strict mode menu, in minutes.
    static let presets: [Int] = [15, 30, 45, 60, 120, 180, 240, 24 * 60]

    static func label(minutes: Int) -> String {
        switch minutes {
        case ..<60: "For \(minutes) min"
        case 60: "For 1 hour"
        default: "For \(minutes / 60) hours"
        }
    }

    /// The next time the clock shows `time`: later today, or tomorrow if that's already passed.
    static func nextOccurrence(of time: Date, after now: Date = .now) -> Date {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        return Calendar.current.nextDate(after: now, matching: parts, matchingPolicy: .nextTime) ?? now
    }
}

/// "Until…": pick the time strict mode ends.
struct StrictUntilSheet: View {
    let onChoose: (Date) -> Void
    @State private var time = Date.now.addingTimeInterval(3600)
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let end = StrictModeChoice.nextOccurrence(of: time)
        NavigationStack {
            VStack(spacing: 16) {
                DatePicker("End time", selection: $time, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                Text("Strict until \(end.formatted(date: .omitted, time: .shortened))\(Calendar.current.isDateInToday(end) ? "" : " tomorrow")")
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding()
            .navigationTitle("Strict until…")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Set") {
                        onChoose(end)
                        dismiss()
                    }
                    .tint(Color.appAccent)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

/// "Custom…": pick how long strict mode lasts, in hours and minutes.
struct StrictDurationSheet: View {
    let onChoose: (Date) -> Void
    @State private var hours = 1
    @State private var minutes = 0
    @Environment(\.dismiss) private var dismiss

    private var totalMinutes: Int { hours * 60 + minutes }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                HStack(spacing: 0) {
                    Picker("Hours", selection: $hours) {
                        ForEach(0...24, id: \.self) { Text("\($0) hr").tag($0) }
                    }
                    Picker("Minutes", selection: $minutes) {
                        ForEach(Array(stride(from: 0, to: 60, by: 5)), id: \.self) { Text("\($0) min").tag($0) }
                    }
                    .disabled(hours == 24)
                }
                .pickerStyle(.wheel)
                .onChange(of: hours) { _, newValue in
                    // 24 hours is the longest custom length.
                    if newValue == 24 { minutes = 0 }
                }
                Text(totalMinutes == 0 ? "Choose at least 5 minutes" : "Strict until \(Date.now.addingTimeInterval(TimeInterval(totalMinutes * 60)).formatted(date: .omitted, time: .shortened))")
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding()
            .navigationTitle("Custom length")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Set") {
                        onChoose(.now.addingTimeInterval(TimeInterval(totalMinutes * 60)))
                        dismiss()
                    }
                    .tint(Color.appAccent)
                    .disabled(totalMinutes == 0)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview("Until") {
    StrictUntilSheet { _ in }
}

#Preview("Custom") {
    StrictDurationSheet { _ in }
}
