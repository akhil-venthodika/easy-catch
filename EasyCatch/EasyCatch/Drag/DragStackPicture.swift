//
//  DragStackPicture.swift
//  EasyCatch
//
//  The gathering stack as a picture (decision 47, Figma "Drag · Stack spec"): up to four of the dragged files' pictures,
//  fanned, in the tile's look. The drag source draws it ahead of time, one picture per step of the gathering, and AppKit
//  shows them as the drag image. The numbers come from `DragStack`; the look from the tokens.
//  The count badge is not drawn here: macOS draws it from the number of files dragged.
//

import AppKit
import SwiftUI

/// One picture in the stack: what the file's tile shows.
struct DragPicture {
    let image: NSImage
    /// A real preview gets the tile's look (rounded corners, hairline, soft shadow). A file's icon is drawn as it is,
    /// as in the tile.
    let isPreview: Bool
}

/// One drawn step of the gathering.
struct DragStackFrame {
    let image: NSImage
    /// Where the image sits round the pointer: from the stack's centre, y pointing down (`DragStack.bounds`).
    let bounds: CGRect
}

/// The stack at one moment of the gathering. `spread` is 1 scattered and 0 gathered. The view is exactly as big as
/// `bounds`, with the stack's centre `bounds.minX` and `bounds.minY` in from the top-left.
struct DragStackPicture: View {
    let pictures: [DragPicture]
    let sizes: [CGSize]
    let spread: Double
    let bounds: CGRect

    var body: some View {
        ZStack(alignment: .topLeading) {
            // The front picture is drawn last, so it sits on top.
            ForEach(Array(pictures.prefix(DragStack.maxPictures).enumerated().reversed()), id: \.offset) {
                index, picture in
                let placement = DragStack.placement(at: index, spread: spread)
                tile(picture, size: sizes[index])
                    .rotationEffect(.degrees(placement.angle))
                    .position(x: -bounds.minX + placement.offset.width, y: -bounds.minY + placement.offset.height)
            }
        }
        .frame(width: bounds.width, height: bounds.height, alignment: .topLeading)
    }

    @ViewBuilder private func tile(_ picture: DragPicture, size: CGSize) -> some View {
        let image = Image(nsImage: picture.image)
            .resizable()
            .interpolation(.high)
            .frame(width: size.width, height: size.height)
        if picture.isPreview {
            image
                .clipShape(.rect(cornerRadius: Radius.thumbnail))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.thumbnail)
                        .strokeBorder(Surface.separator, lineWidth: PanelMetrics.hairline)
                }
                .shadow(
                    color: .black.opacity(ThumbnailShadow.opacity), radius: ThumbnailShadow.radius,
                    y: ThumbnailShadow.offset)
        } else {
            image
        }
    }
}

/// Draws the steps of the gathering ahead of time. In the spike, 12 steps took about 25 ms.
@MainActor
enum DragStackRenderer {
    /// One frame per step of `Gathering.frameSpreads`: scattered first, gathered last. A single gathered frame under
    /// Reduce Motion.
    static func frames(
        for pictures: [DragPicture], reduceMotion: Bool, scale: CGFloat, colorScheme: ColorScheme
    ) -> [DragStackFrame] {
        let sizes = pictures.map { DragStack.pictureSize(for: $0.image.size) }
        return Gathering.frameSpreads(reduceMotion: reduceMotion).map { spread in
            let bounds = DragStack.bounds(of: sizes, spread: spread)
            let view = DragStackPicture(pictures: pictures, sizes: sizes, spread: spread, bounds: bounds)
                .environment(\.colorScheme, colorScheme)
            let renderer = ImageRenderer(content: view)
            renderer.scale = scale
            return DragStackFrame(image: renderer.nsImage ?? NSImage(size: bounds.size), bounds: bounds)
        }
    }
}
