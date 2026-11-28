import SwiftUI

/// First-launch screen that explains how the app uses Screen Time before iOS asks about it.
/// App Review wants a neutral "Continue" here, not wording that pushes people to say yes.
struct OnboardingView: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            Image(systemName: "hourglass")
                .font(.system(size: 64, weight: .semibold))
                .foregroundStyle(.tint)

            Text("Take your time back")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: 20) {
                point("hand.raised", "Block the apps that pull you in, right now or on a daily schedule.")
                point("lock.shield", "Blocking works through Apple's Screen Time, so iOS does the blocking.")
                point("eye.slash", "Your privacy matters: This app never learns which apps you pick or what you do in them.")
            }

            Spacer()

            VStack(spacing: 12) {
                Button(action: onContinue) {
                    Text("Continue")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Text("Next, iOS asks about Screen Time access. You can change it anytime in Settings > Screen Time.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
    }

    private func point(_ icon: String, _ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: icon)
                .foregroundStyle(.tint)
                .frame(width: 28)
        }
        .font(.body)
    }
}

#Preview {
    OnboardingView {}
}
