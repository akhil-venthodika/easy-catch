//
//  PreviewCard.swift
//  EasyCatch
//
//  Quick Look inside the panel (INTERACTION §6, decision 44, reference screen 7). Space opens a large card over the
//  files with a dimmed layer behind it; the panel never changes size. It is part of the panel's own window on purpose:
//  a click in any other window closes the menu bar panel, so a separate Quick Look window made every click close
//  everything, and a panel that grew made macOS move it on every resize (spike 7).
//  The body is `QLPreviewView`, the same Quick Look engine Finder uses.
//

import AppKit
import Observation
import QuickLookUI
import SwiftUI

/// Which file the preview shows: the one the keyboard is on, or the first selected.
nonisolated enum PreviewTarget {
    static func url(for selection: Selection) -> URL? {
        if let focus = selection.focus, selection.contains(focus) { return focus }
        return selection.items.first
    }
}

/// The pager (‹ 2 of 3 ›) for when several files are selected. Pure, so the rules can be tested.
nonisolated enum PreviewPager {
    /// Where `url` is among the selected files, counting from 1. `nil` with one file selected, or when the file shown
    /// isn't one of them (the right-click menu can preview a file outside the selection).
    static func position(of url: URL, in selected: [URL]) -> (number: Int, count: Int)? {
        guard selected.count > 1, let index = selected.firstIndex(of: url) else { return nil }
        return (index + 1, selected.count)
    }

    /// The file one step further on (`delta` +1) or back (−1) through the selection. `nil` at the first or last file:
    /// nothing moves there.
    static func step(from url: URL, by delta: Int, in selected: [URL]) -> URL? {
        guard selected.count > 1, let index = selected.firstIndex(of: url) else { return nil }
        let target = index + delta
        return selected.indices.contains(target) ? selected[target] : nil
    }
}

@Observable
final class PreviewModel {
    private(set) var url: URL?

    var isOpen: Bool { url != nil }

    /// Space: opens on the selection, or closes if it is already open.
    func toggle(_ selection: Selection) {
        if isOpen {
            close()
        } else if let target = PreviewTarget.url(for: selection) {
            url = target
        }
    }

    /// The right-click menu's Quick Look: opens on that file.
    func show(_ file: URL) { url = file }

    /// The selection moved while the card is open: show the new file. With nothing selected it closes.
    func follow(_ selection: Selection) {
        guard isOpen else { return }
        url = PreviewTarget.url(for: selection)
    }

    /// An arrow key or the pager with several files selected: steps through the selection without changing it.
    /// Returns whether it moved.
    @discardableResult
    func step(_ delta: Int, in selected: [URL]) -> Bool {
        guard let url, let target = PreviewPager.step(from: url, by: delta, in: selected) else { return false }
        self.url = target
        return true
    }

    func close() { url = nil }
}

// MARK: - The card

/// The dimmed layer and the card on it. It sits over the whole panel, so clicks on the dimmed rim don't reach the files
/// underneath (the preview follows the selection, and a stray click would change it).
struct PreviewOverlay: View {
    let url: URL

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.black.opacity(Scrim.opacity(for: colorScheme)))
                .contentShape(.rect)
                .onTapGesture {}
                .accessibilityHidden(true)
            PreviewCard(url: url)
                .padding(PreviewMetrics.inset)
        }
        .accessibilityAddTraits(.isModal)
    }
}

private struct PreviewCard: View {
    let url: URL

    @Environment(PreviewModel.self) private var preview
    @Environment(SelectionModel.self) private var selection
    @Environment(Catalog.self) private var catalog
    @Environment(OpenRequests.self) private var openRequests

    var body: some View {
        let selected = selection.urls
        let position = PreviewPager.position(of: url, in: selected)
        return VStack(spacing: 0) {
            header
            QuickLookView(url: url, onSpace: closeWithSpace)
                .clipShape(.rect(cornerRadius: PreviewMetrics.bodyRadius))
                .padding(.top, PreviewMetrics.bodyTop)
                .padding(.horizontal, PreviewMetrics.bodyInset)
                // With several files selected the pager has a strip of its own under the preview, so it never covers
                // a video's or a PDF's controls (Akhil's test, 2026-11-24).
                .padding(.bottom, position == nil ? PreviewMetrics.bodyInset : 0)
                .accessibilityLabel(Text("Preview of \(url.lastPathComponent)"))
            if let position {
                pager(position, in: selected)
                    .padding(.top, PreviewMetrics.pagerTop)
                    .padding(.bottom, PreviewMetrics.pagerBottom)
            }
        }
        .background(Surface.content)
        .clipShape(.rect(cornerRadius: PreviewMetrics.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: PreviewMetrics.cornerRadius)
                .strokeBorder(Surface.separator, lineWidth: PanelMetrics.hairline)
        }
        .shadow(color: .black.opacity(PreviewMetrics.haloOpacity), radius: PreviewMetrics.haloRadius)
        .shadow(
            color: .black.opacity(PreviewMetrics.dropOpacity), radius: PreviewMetrics.dropRadius,
            y: PreviewMetrics.dropOffset
        )
        .accessibilityElement(children: .contain)
    }

    // MARK: Header

    private var header: some View {
        let item = catalog.items(in: url.deletingLastPathComponent()).first { $0.url == url }
        return HStack(spacing: Space.s2) {
            VStack(alignment: .leading, spacing: PreviewMetrics.titleLineGap) {
                Text(item?.name ?? url.lastPathComponent)
                    .font(.headline)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let item {
                    Text(ItemFormatting.previewDetails(item))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            HStack(spacing: PreviewMetrics.buttonGap) {
                Button("Open") { openRequests.request([url]) }
                ShareLink(item: url) { Text("Share…") }
                Button {
                    preview.close()
                } label: {
                    Image(systemName: "xmark")
                }
                .accessibilityLabel("Close preview")
            }
            .buttonStyle(.glass)
            .controlSize(.extraLarge)
        }
        .padding(.leading, PreviewMetrics.headerLeading)
        .padding(.trailing, PreviewMetrics.headerTrailing)
        .padding(.top, PreviewMetrics.headerTop)
        .padding(.bottom, PreviewMetrics.headerBottom)
    }

    // MARK: Pager

    private func pager(_ position: (number: Int, count: Int), in selected: [URL]) -> some View {
        HStack(spacing: PreviewMetrics.buttonGap) {
            Button {
                preview.step(-1, in: selected)
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(position.number == 1)
            .accessibilityLabel("Previous file")

            Text("\(position.number) of \(position.count)")
                .font(.body)
                .monospacedDigit()
                .padding(.horizontal, Space.s4)
                .frame(height: PanelMetrics.selectionBarHeight - Space.s1)
                .glassEffect(.regular, in: .capsule)
                .accessibilityLabel("File \(position.number) of \(position.count)")

            Button {
                preview.step(1, in: selected)
            } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(position.number == position.count)
            .accessibilityLabel("Next file")
        }
        .buttonStyle(.glass)
        .controlSize(.extraLarge)
    }

    /// Space closes the card, as in Finder's Quick Look, even after a click in a video or a PDF. While the "open many"
    /// question is showing it is not ours.
    private func closeWithSpace() -> Bool {
        guard !openRequests.isAsking else { return false }
        preview.close()
        return true
    }
}

// MARK: - Quick Look

private struct QuickLookView: NSViewRepresentable {
    let url: URL
    /// Space was pressed; returns whether the card used it.
    let onSpace: () -> Bool

    func makeCoordinator() -> KeyboardReturner { KeyboardReturner() }

    func makeNSView(context: Context) -> QLPreviewView {
        let view = QLPreviewView(frame: .zero, style: .normal)!
        view.shouldCloseWithWindow = false
        view.previewItem = url as NSURL
        context.coordinator.onSpace = onSpace
        context.coordinator.start(watching: view)
        return view
    }

    func updateNSView(_ view: QLPreviewView, context: Context) {
        context.coordinator.onSpace = onSpace
        if (view.previewItem as? NSURL) != (url as NSURL) {
            view.previewItem = url as NSURL
            context.coordinator.returnKeyboard()
        }
    }

    /// Stops a video or sound when the card closes.
    static func dismantleNSView(_ view: QLPreviewView, coordinator: KeyboardReturner) {
        coordinator.stop()
        view.close()
    }
}

/// Keeps the keyboard with the panel. A click on a video's controls or in a PDF makes that view the first
/// responder, so the arrows and Esc stopped reaching the panel, and Space went to the video's own play/pause
/// (Akhil's test, 2026-11-24). After every click in the card, and when the card opens, the panel's own view takes the
/// keyboard again; the mouse keeps working inside the preview. Space is caught before any view can use it and closes the
/// card, as in Finder (Akhil, 2026-11-24). The cost: Space no longer pauses a video; click it instead.
@MainActor
final class KeyboardReturner {
    private weak var preview: QLPreviewView?
    private var monitor: Any?
    private var keyMonitor: Any?
    var onSpace: () -> Bool = { false }

    func start(watching preview: QLPreviewView) {
        self.preview = preview
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseUp, .rightMouseUp, .otherMouseUp]) {
            [weak self] event in
            // After the click has been handled: the click itself must still reach the video or the PDF.
            MainActor.assumeIsolated { self?.returnKeyboardSoon() }
            return event
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let isSpace = event.keyCode == Self.spaceKeyCode
            let plain = event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty
            let isRepeat = event.isARepeat
            let window = event.window
            let swallow = MainActor.assumeIsolated {
                guard let self, isSpace, plain, let window, window === self.preview?.window else { return false }
                // Held down: swallow the repeats so the card doesn't close and reopen.
                return isRepeat || self.onSpace()
            }
            return swallow ? nil : event
        }
        // The preview view may also claim the keyboard when it finishes loading.
        returnKeyboardSoon()
    }

    private static let spaceKeyCode: UInt16 = 49

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        monitor = nil
        keyMonitor = nil
    }

    func returnKeyboard() { returnKeyboardSoon() }

    private func returnKeyboardSoon() {
        DispatchQueue.main.async { [weak self] in self?.giveBack() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.giveBack() }
    }

    private func giveBack() {
        guard let preview, let window = preview.window,
            let holder = window.firstResponder as? NSView, holder.isDescendant(of: preview)
        else { return }
        window.makeFirstResponder(panelView(above: preview) ?? window.contentView)
    }

    /// The SwiftUI hosting view the preview sits in: it routes keys to the files' key handler.
    private func panelView(above view: NSView) -> NSView? {
        var current = view.superview
        while let candidate = current {
            if String(describing: type(of: candidate)).contains("HostingView") { return candidate }
            current = candidate.superview
        }
        return nil
    }
}
