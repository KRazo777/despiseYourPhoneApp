import UIKit

/// A color theme for the block screen: background, text and button colors.
/// Shared so the real shield and the app's previews use the same colors.
struct ShieldTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let background: UIColor
    let title: UIColor
    let subtitle: UIColor
    /// The bright Close button.
    let buttonBackground: UIColor
    let buttonText: UIColor
    /// The Unlock button is plain text, kept dim on purpose so Close stands out.
    let unlockText: UIColor
    /// Light themes need a light blur behind the background color.
    var isLight = false

    /// The original near-black look from v1.0.
    static let classic = ShieldTheme(
        id: "classic", name: "Classic",
        background: UIColor(white: ShieldCopy.backgroundWhite, alpha: 1),
        title: .white, subtitle: .lightGray,
        buttonBackground: .white, buttonText: .black,
        unlockText: UIColor(white: ShieldCopy.unlockWhite, alpha: 1)
    )

    static let all: [ShieldTheme] = [
        classic,
        ShieldTheme(id: "Ocean", name: "Ocean",
                    background: UIColor(hex: 0x0B1530), title: UIColor(hex: 0xE6ECFF), subtitle: UIColor(hex: 0x8FA3D9),
                    buttonBackground: UIColor(hex: 0x5B7CFA), buttonText: .white, unlockText: UIColor(hex: 0x56689A)),
        ShieldTheme(id: "sunset", name: "Sunset",
                    background: UIColor(hex: 0x2A0F14), title: UIColor(hex: 0xFFE3D3), subtitle: UIColor(hex: 0xF2A285),
                    buttonBackground: UIColor(hex: 0xFF7A45), buttonText: UIColor(hex: 0x2A0F14), unlockText: UIColor(hex: 0x8A4E45)),
        ShieldTheme(id: "forest", name: "Forest",
                    background: UIColor(hex: 0x0E1F17), title: UIColor(hex: 0xE3F5E9), subtitle: UIColor(hex: 0x8CC7A1),
                    buttonBackground: UIColor(hex: 0x3FB56F), buttonText: UIColor(hex: 0x0E1F17), unlockText: UIColor(hex: 0x4C6E5A)),
        ShieldTheme(id: "ocean", name: "Ocean",
                    background: UIColor(hex: 0x052A33), title: UIColor(hex: 0xDDF7FB), subtitle: UIColor(hex: 0x7CCAD6),
                    buttonBackground: UIColor(hex: 0x2EC4D6), buttonText: UIColor(hex: 0x052A33), unlockText: UIColor(hex: 0x3F6F78)),
        ShieldTheme(id: "rose", name: "Rose",
                    background: UIColor(hex: 0x2B0B1E), title: UIColor(hex: 0xFFE0EF), subtitle: UIColor(hex: 0xE79BC0),
                    buttonBackground: UIColor(hex: 0xFF5FA2), buttonText: UIColor(hex: 0x2B0B1E), unlockText: UIColor(hex: 0x7E4466)),
        ShieldTheme(id: "Lavender", name: "Lavender",
                    background: UIColor(hex: 0x1A1033), title: UIColor(hex: 0xEDE6FF), subtitle: UIColor(hex: 0xB5A3E8),
                    buttonBackground: UIColor(hex: 0xA77BFF), buttonText: UIColor(hex: 0x1A1033), unlockText: UIColor(hex: 0x5E4F86)),
        ShieldTheme(id: "paper", name: "Paper",
                    background: UIColor(hex: 0xF4F1EA), title: UIColor(hex: 0x1C1C1E), subtitle: UIColor(hex: 0x6B6B70),
                    buttonBackground: UIColor(hex: 0x1C1C1E), buttonText: UIColor(hex: 0xF4F1EA), unlockText: UIColor(hex: 0xA3A3A8),
                    isLight: true),
    ]

    /// Falls back to Classic for an unknown id (for example, a theme removed in a later version).
    static func named(_ id: String) -> ShieldTheme {
        all.first { $0.id == id } ?? classic
    }
}

extension UIColor {
    /// A color from a hex number like 0xFF7A45.
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}
