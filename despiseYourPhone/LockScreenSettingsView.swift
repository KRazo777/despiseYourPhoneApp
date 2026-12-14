import SwiftUI
import PhotosUI

/// Lets the person style the block screen: a picture, a message and a color theme.
/// Changes save right away and the preview at the top updates as they go.
struct LockScreenSettingsView: View {
    @State private var appearance = ShieldAppearance()
    /// The small saved photo, shown in the preview.
    @State private var photo: UIImage?
    @State private var pickedItem: PhotosPickerItem?
    @State private var loadingPhoto = false
    /// The picked photo, waiting to be cropped before it's saved.
    @State private var cropping: CropItem?
    @State private var errorMessage: String?
    /// The Write your own popup, and the text typed into it before Save.
    @State private var showingCustomPopup = false
    @State private var customDraft = ""

    var body: some View {
        List {
            Section {
                ShieldMiniPreview(appearance: appearance, photo: photo)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)

            pictureSection
            messageSection
            themeSection
        }
        .navigationTitle("Lock Screen")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Write your own", isPresented: $showingCustomPopup) {
            TextField("Your message", text: $customDraft)
                .onChange(of: customDraft) { _, text in
                    if text.count > ShieldAppearance.customMessageLimit {
                        customDraft = String(text.prefix(ShieldAppearance.customMessageLimit))
                    }
                }
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                appearance.customMessage = customDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                appearance.messageStyle = .custom
            }
            .disabled(customDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } message: {
            Text("Up to \(ShieldAppearance.customMessageLimit) characters.")
        }
        // Read the saved settings every time the screen opens. SwiftUI can reuse this screen's
        // @State from an earlier visit, which showed the old theme until the next visit.
        .onAppear(perform: loadSaved)
        .onChange(of: appearance) { _, new in new.save() }
        .onChange(of: pickedItem) { _, item in
            guard let item else { return }
            Task { await usePhoto(item) }
        }
        .onDisappear(perform: refreshShields)
        .fullScreenCover(item: $cropping) { item in
            PhotoCropView(image: item.image) { cropped in
                cropping = nil
                savePhoto(cropped)
            } onCancel: {
                cropping = nil
            }
        }
        .alert("Couldn't use that photo", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: Sections

    private var pictureSection: some View {
        Section {
            PhotosPicker(selection: $pickedItem, matching: .images) {
                HStack {
                    Label(photo == nil ? "Choose a photo" : "Change photo", systemImage: "photo")
                    if loadingPhoto {
                        Spacer()
                        ProgressView()
                    }
                }
            }
            if photo != nil {
                Button("Use Default instead", role: .destructive) {
                    ShieldAppearance.removePhoto()
                    photo = nil
                    appearance.hasPhoto = false
                }
            }
        } header: {
            Text("Picture")
        } footer: {
            Text("Replaces hourglass icon. Try using a photo of someone or something you'd rather spend time on.")
        }
    }

    private var messageSection: some View {
        Section {
            messageRow(ShieldCopy.title(for: "[App]"), selected: appearance.messageStyle == .standard) {
                appearance.messageStyle = .standard
            }
            ForEach(ShieldAppearance.presets, id: \.self) { preset in
                messageRow(preset, selected: appearance.messageStyle == .preset && appearance.preset == preset) {
                    appearance.messageStyle = .preset
                    appearance.preset = preset
                }
            }
            // Opens a popup to type the message. Once saved, the row shows it.
            Button {
                customDraft = appearance.customMessage
                showingCustomPopup = true
            } label: {
                HStack {
                    Label(customRowText, systemImage: "square.and.pencil")
                        .foregroundStyle(.primary)
                    Spacer()
                    if appearance.messageStyle == .custom {
                        Image(systemName: "checkmark").foregroundStyle(.tint)
                    }
                }
            }
        } header: {
            Text("Message")
        }
    }

    /// "Write your own" until a message is saved, then the message itself.
    private var customRowText: String {
        let text = appearance.customMessage
        return appearance.messageStyle == .custom && !text.isEmpty ? "\u{201C}\(text)\u{201D}" : "Write your own"
    }

    private func messageRow(_ text: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(text).foregroundStyle(.primary)
                Spacer()
                if selected {
                    Image(systemName: "checkmark").foregroundStyle(.tint)
                }
            }
        }
    }

    private var themeSection: some View {
        Section("Theme") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 12)], spacing: 16) {
                ForEach(ShieldTheme.all) { theme in
                    ThemeSwatch(theme: theme, selected: appearance.themeID == theme.id)
                        .onTapGesture { withAnimation(.snappy) { appearance.themeID = theme.id } }
                }
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: Actions

    private func loadSaved() {
        let saved = ShieldAppearance.load()
        if saved != appearance { appearance = saved }
        photo = saved.hasPhoto ? ShieldAppearance.loadPhoto() : nil
    }

    private func usePhoto(_ item: PhotosPickerItem) async {
        loadingPhoto = true
        defer {
            loadingPhoto = false
            pickedItem = nil
        }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = PhotoCropView.downsampled(data) else {
                errorMessage = "That photo couldn't be opened. Try another one."
                return
            }
            cropping = CropItem(image: image)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func savePhoto(_ image: UIImage) {
        do {
            photo = try ShieldAppearance.savePhoto(image)
            appearance.hasPhoto = true
            appearance.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// iOS keeps showing the old shield until it's asked to draw it again,
    /// so put every blocking group's shield back up with the new look.
    private func refreshShields() {
        guard !DemoMode.isOn else { return }
        GroupStore.load().forEach(GroupStore.refresh)
    }
}

/// The picture at the top of the shield: the person's photo, or the hourglass.
struct ShieldIcon: View {
    let appearance: ShieldAppearance
    let photo: UIImage?
    var scale: CGFloat = 1

    var body: some View {
        if let photo {
            Image(uiImage: photo)
                .resizable()
                .frame(width: ShieldAppearance.photoPoints * scale, height: ShieldAppearance.photoPoints * scale)
        } else {
            Image(systemName: ShieldCopy.iconName)
                .font(.system(size: ShieldCopy.iconPointSize * scale, weight: .bold))
                .foregroundStyle(Color(uiColor: appearance.theme.title))
        }
    }
}

/// A small phone-shaped copy of the block screen, so changes can be seen right away.
/// Mirrors ShieldConfigurationExtension; keep the two in sync.
struct ShieldMiniPreview: View {
    let appearance: ShieldAppearance
    let photo: UIImage?

    private var theme: ShieldTheme { appearance.theme }
    private let sample = BlockGroup.samples[0]

    var body: some View {
        VStack(spacing: 10) {
            Spacer()
            ShieldIcon(appearance: appearance, photo: photo, scale: 0.9)
            Text(appearance.title(for: "App"))
                .font(.title2.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(Color(uiColor: theme.title))
            if let subtitle = ShieldCopy.subtitle(for: sample, opensLeft: 7) {
                Text(subtitle)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(uiColor: theme.subtitle))
            }
            Spacer()
            Text(ShieldCopy.closeButton)
                .font(.headline)
                .foregroundStyle(Color(uiColor: theme.buttonText))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(uiColor: theme.buttonBackground), in: RoundedRectangle(cornerRadius: 12))
            Text(ShieldCopy.unlockButton(for: sample, opensLeft: 7) ?? "Unlock")
                .font(.subheadline)
                .foregroundStyle(Color(uiColor: theme.unlockText))
                .padding(.bottom, 4)
        }
        .padding(20)
        .frame(width: 290, height: 560)
        .background(Color(uiColor: theme.background), in: RoundedRectangle(cornerRadius: 40))
        .overlay(RoundedRectangle(cornerRadius: 40).strokeBorder(Color.secondary.opacity(0.3), lineWidth: 1))
        .animation(.snappy, value: appearance)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Preview of the block screen")
    }
}

/// One theme in the picker: its background with a button-colored dot, and its name.
private struct ThemeSwatch: View {
    let theme: ShieldTheme
    let selected: Bool

    var body: some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(uiColor: theme.background))
                .frame(width: 56, height: 56)
                .overlay(
                    VStack(spacing: 5) {
                        Capsule().fill(Color(uiColor: theme.title)).frame(width: 26, height: 5)
                        Capsule().fill(Color(uiColor: theme.buttonBackground)).frame(width: 32, height: 10)
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(selected ? Color.accentColor : .secondary.opacity(0.3), lineWidth: selected ? 3 : 1)
                )
            Text(theme.name)
                .font(.caption)
                .foregroundStyle(selected ? .primary : .secondary)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(theme.name) theme")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}

#Preview {
    NavigationStack { LockScreenSettingsView() }
}

