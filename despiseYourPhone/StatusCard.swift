import SwiftUI

/// Big card at the top of the home screen: is anything blocking right now, and which groups.
struct StatusCard: View {
    let groups: [BlockGroup]

    var body: some View {
        TimelineView(.everyMinute) { context in
            let blocking: [BlockGroup] = groups.filter { GroupStore.isBlocking($0, at: context.date) }

            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: blocking.isEmpty ? "lock.open" : "lock.fill")
                    .font(.system(size: 32, weight: .semibold))
                Text(blocking.isEmpty ? "Blocking is off" : "Blocking is on")
                    .font(.title.bold())
                Text(detail(blocking: blocking))
                    .font(.subheadline)
                    .opacity(0.85)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .statusCardStyle(blocking: !blocking.isEmpty)
        }
    }

    private func detail(blocking: [BlockGroup]) -> String {
        if !blocking.isEmpty {
            return blocking.map(\.name).formatted(.list(type: .and))
        }
        return groups.isEmpty ? "Make a group of apps to get started" : "No groups are blocking right now"
    }
}

#Preview("On") {
    StatusCard(groups: BlockGroup.samples)
        .padding()
        .background(Color(.systemGroupedBackground))
}

#Preview("Off") {
    StatusCard(groups: [])
        .padding()
        .background(Color(.systemGroupedBackground))
}

/// The look shared by status cards: the blue gradient while blocking, dark grey otherwise,
/// with white text, a faint glossy edge, and a soft glow. Used on the home screen and a group's page.
struct StatusCardStyle: ViewModifier {
    let blocking: Bool

    func body(content: Content) -> some View {
        content
            .foregroundStyle(.white)
            .padding(20)
            .background(blocking ? Self.blockingGradient : Self.offGradient, in: RoundedRectangle(cornerRadius: 20))
            // A faint highlight along the edge and a soft glow make it feel glossy.
            .overlay {
                // Fainter when off, so the dark card blends into the background.
                RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(blocking ? 0.25 : 0.12), lineWidth: 1)
            }
            .shadow(color: blocking ? Self.blockingBlue.opacity(0.35) : .clear, radius: 12, y: 6)
    }

    /// The accent blue, fixed so it doesn't lighten in dark mode.
    static let blockingBlue = Color(red: 0x00 / 255, green: 0x41 / 255, blue: 0xC2 / 255)

    /// Bright blue at the top left, deepening to navy. White text reads on every part of it.
    static let blockingGradient = LinearGradient(
        colors: [Color(red: 0x2F / 255, green: 0x66 / 255, blue: 0xDB / 255), blockingBlue, Color(red: 0x00 / 255, green: 0x2B / 255, blue: 0x87 / 255)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Dark grey at the top left, fading almost to black so it blends into the background.
    private static let offGradient = LinearGradient(
        colors: [Color(red: 0x2C / 255, green: 0x2C / 255, blue: 0x2E / 255), Color(red: 0x1C / 255, green: 0x1C / 255, blue: 0x1E / 255), Color(red: 0x0E / 255, green: 0x0E / 255, blue: 0x0F / 255)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

/// The card behind a group on the home screen: the blocking gradient with the glossy edge
/// while it's blocking, a plain dark card otherwise so the blue ones stand out.
struct GroupCardBackground: View {
    let blocking: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18)
        if blocking {
            shape.fill(StatusCardStyle.blockingGradient)
                .overlay(shape.strokeBorder(.white.opacity(0.25), lineWidth: 1))
        } else {
            shape.fill(Color(.secondarySystemGroupedBackground))
        }
    }
}

extension View {
    func statusCardStyle(blocking: Bool) -> some View {
        modifier(StatusCardStyle(blocking: blocking))
    }
}
