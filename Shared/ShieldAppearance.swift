import UIKit

/// How the block screen looks: its message, color theme and picture.
/// The app saves it to the App Group; the ShieldConfiguration extension reads it each time
/// it draws a shield. One setting covers every group.
struct ShieldAppearance: Codable, Equatable {
    enum MessageStyle: String, Codable {
        /// "[App name] is blocked", as in v1.0.
        case standard
        case preset
        case custom
    }

    var messageStyle: MessageStyle = .standard
    var preset: String = ShieldAppearance.presets[0]
    var customMessage: String = ""
    var themeID: String = ShieldTheme.classic.id
    /// True when a photo was saved; the file itself lives in the App Group container.
    var hasPhoto = false

    static let presets = [
        "Save your time",
        "Think again.",
        "Are you sure?",
        "Is this worth it?",
        "Go outside.",
        "You've got better things to do.",
    ]
    static let customMessageLimit = 40

    var theme: ShieldTheme { ShieldTheme.named(themeID) }

    /// The big line of text on the shield.
    func title(for name: String?) -> String {
        switch messageStyle {
        case .standard:
            return ShieldCopy.title(for: name)
        case .preset:
            return preset
        case .custom:
            let text = customMessage.trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? ShieldCopy.title(for: name) : String(text.prefix(Self.customMessageLimit))
        }
    }

    init() {}

    /// Reads each field on its own, so settings saved by an older or newer version still load.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = ShieldAppearance()
        messageStyle = (try? c.decodeIfPresent(MessageStyle.self, forKey: .messageStyle)) ?? defaults.messageStyle
        preset = (try? c.decodeIfPresent(String.self, forKey: .preset)) ?? defaults.preset
        customMessage = (try? c.decodeIfPresent(String.self, forKey: .customMessage)) ?? defaults.customMessage
        themeID = (try? c.decodeIfPresent(String.self, forKey: .themeID)) ?? defaults.themeID
        hasPhoto = (try? c.decodeIfPresent(Bool.self, forKey: .hasPhoto)) ?? defaults.hasPhoto
    }

    // MARK: Saving

    private static let key = "shieldAppearance"

    static func load() -> ShieldAppearance {
        guard let data = AppGroup.defaults.data(forKey: key),
              let appearance = try? JSONDecoder().decode(ShieldAppearance.self, from: data) else {
            return ShieldAppearance()
        }
        return appearance
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            AppGroup.defaults.set(data, forKey: Self.key)
        }
    }

    // MARK: Photo

    /// Size the photo is shown at on the shield, in points.
    static let photoPoints: CGFloat = 80
    /// Saved at 3x, so 240 x 240 pixels: sharp on screen, but only about 230 KB in memory.
    /// The shield extension has a very small memory limit, so it must never load a full-size photo.
    private static let photoScale: CGFloat = 3

    private static var photoURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppGroup.id)?
            .appendingPathComponent("shield-photo.png")
    }

    /// The saved photo, already small. Nil if there isn't one.
    static func loadPhoto() -> UIImage? {
        guard let url = photoURL, let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data, scale: photoScale)
    }

    /// Crops the photo to a centered square, shrinks it and rounds its corners, then saves it.
    /// Returns the small version that was saved.
    @discardableResult
    static func savePhoto(_ image: UIImage) throws -> UIImage {
        guard let url = photoURL else { throw CocoaError(.fileNoSuchFile) }
        let size = CGSize(width: photoPoints, height: photoPoints)
        let format = UIGraphicsImageRendererFormat()
        format.scale = photoScale
        let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: photoPoints * 0.22).addClip()
            // Fill the square, cutting off whichever sides are too long.
            let ratio = max(size.width / image.size.width, size.height / image.size.height)
            let drawn = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
            image.draw(in: CGRect(x: (size.width - drawn.width) / 2, y: (size.height - drawn.height) / 2,
                                  width: drawn.width, height: drawn.height))
        }
        guard let data = small.pngData() else { throw CocoaError(.fileWriteUnknown) }
        try data.write(to: url, options: .atomic)
        return small
    }

    static func removePhoto() {
        if let url = photoURL { try? FileManager.default.removeItem(at: url) }
    }

    /// The shield's icon: the saved photo, or the hourglass in the theme's text color.
    func icon() -> UIImage? {
        if hasPhoto, let photo = Self.loadPhoto() {
            return photo.withRenderingMode(.alwaysOriginal)
        }
        // Drawn in color up front; as a template image iOS tints it too dark.
        return UIImage(
            systemName: ShieldCopy.iconName,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: ShieldCopy.iconPointSize, weight: .bold)
        )?.withTintColor(theme.title, renderingMode: .alwaysOriginal)
    }
}
