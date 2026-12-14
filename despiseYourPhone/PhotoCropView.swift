import SwiftUI
import ImageIO

/// A picked photo waiting to be cropped. Identifiable so it can drive a fullScreenCover.
struct CropItem: Identifiable {
    let id = UUID()
    let image: UIImage
}

/// Lets the person drag and pinch a photo to choose the square that goes on the lock screen,
/// like cropping a contact photo. The square always stays filled by the photo.
struct PhotoCropView: View {
    let image: UIImage
    let onDone: (UIImage) -> Void
    let onCancel: () -> Void

    /// Zoom on top of the smallest size that fills the square (1 = just fills it).
    @State private var zoom: CGFloat = 1
    @State private var zoomAtGestureStart: CGFloat = 1
    /// How far the photo's center has been moved from the square's center, in points.
    @State private var offset: CGSize = .zero
    @State private var offsetAtGestureStart: CGSize = .zero

    private let side: CGFloat = 300
    private let maxZoom: CGFloat = 5

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                // The photo, the dimming and the outline all share one full-screen frame,
                // so their centers line up exactly.
                ZStack {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: shownSize.width, height: shownSize.height)
                        .offset(offset)

                    // Dim everything outside the square.
                    Rectangle()
                        .fill(.black.opacity(0.6))
                        .mask {
                            Rectangle()
                                .overlay {
                                    RoundedRectangle(cornerRadius: side * 0.22)
                                        .frame(width: side, height: side)
                                        .blendMode(.destinationOut)
                                }
                                .compositingGroup()
                        }
                        .allowsHitTesting(false)

                    RoundedRectangle(cornerRadius: side * 0.22)
                        .strokeBorder(.white.opacity(0.8), lineWidth: 1)
                        .frame(width: side, height: side)
                        .allowsHitTesting(false)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()

                VStack {
                    Spacer()
                    Text("Drag and pinch to adjust")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.bottom, 24)
                }
            }
            .contentShape(Rectangle())
            .gesture(dragGesture.simultaneously(with: zoomGesture))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Choose") { onDone(cropped()) }
                        .bold()
                }
            }
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    // MARK: Gestures

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                offset = clamped(CGSize(width: offsetAtGestureStart.width + value.translation.width,
                                        height: offsetAtGestureStart.height + value.translation.height))
            }
            .onEnded { _ in offsetAtGestureStart = offset }
    }

    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                zoom = min(max(zoomAtGestureStart * value.magnification, 1), maxZoom)
                offset = clamped(offset)
            }
            .onEnded { _ in
                zoomAtGestureStart = zoom
                offsetAtGestureStart = offset
            }
    }

    // MARK: Math

    /// The photo's size on screen: scaled so its shorter side matches the square, then zoomed.
    private var shownSize: CGSize {
        let fill = side / min(image.size.width, image.size.height)
        return CGSize(width: image.size.width * fill * zoom, height: image.size.height * fill * zoom)
    }

    /// Stops the photo from moving so far that an edge shows inside the square.
    private func clamped(_ proposed: CGSize) -> CGSize {
        let maxX = (shownSize.width - side) / 2
        let maxY = (shownSize.height - side) / 2
        return CGSize(width: min(max(proposed.width, -maxX), maxX),
                      height: min(max(proposed.height, -maxY), maxY))
    }

    /// Draws just the part of the photo inside the square into a new square image.
    private func cropped() -> UIImage {
        // Photo points per on-screen point.
        let ratio = image.size.width / shownSize.width
        let cropSide = side * ratio
        let cropX = ((shownSize.width - side) / 2 - offset.width) * ratio
        let cropY = ((shownSize.height - side) / 2 - offset.height) * ratio

        // ShieldAppearance shrinks it again to 240 px; this just keeps detail for that step.
        let outSide = min(cropSide, 600)
        let k = outSide / cropSide
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: outSide, height: outSide), format: format).image { _ in
            image.draw(in: CGRect(x: -cropX * k, y: -cropY * k,
                                  width: image.size.width * k, height: image.size.height * k))
        }
    }

    /// Opens the photo at most 2000 px on its long side. A full 48 MP photo would use
    /// around 200 MB of memory once drawn, which is more than this screen needs.
    static func downsampled(_ data: Data, maxPixels: Int = 2000) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true, // keeps the photo the right way up
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

#Preview {
    PhotoCropView(image: UIImage(systemName: "photo")!, onDone: { _ in }, onCancel: {})
}
