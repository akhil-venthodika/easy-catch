//
//  FileDrag.swift
//  EasyCatch
//
//  What a tile or a row does to start a drag (INTERACTION §5, decision 47): after about 3 pt of movement it picks the
//  files (the whole selection when the file is selected, otherwise only this one, which becomes the selection as in
//  Finder) and hands them to `FileDragSource`. After a drop the selection stays, so the same files can go elsewhere.
//  While its file is being dragged the tile or row is shown at half opacity (`DraggedLook`); it fades back when the drag
//  ends, dropped or not, and changes at once under Reduce Motion.
//

import AppKit
import SwiftUI

extension View {
    /// Makes a tile or row draggable.
    func fileDrag(_ item: CatalogItem) -> some View {
        modifier(FileDrag(item: item))
    }
}

private struct FileDrag: ViewModifier {
    let item: CatalogItem

    @Environment(SelectionModel.self) private var selection
    @Environment(Catalog.self) private var catalog
    @Environment(ThumbnailStore.self) private var thumbnails
    @Environment(DragState.self) private var dragState
    @Environment(SoundEffects.self) private var sounds
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let isBeingDragged = dragState.isBeingDragged(item.url)
        content
            .opacity(DraggedLook.opacity(isBeingDragged: isBeingDragged))
            .animation(reduceMotion ? nil : Motion.quick, value: isBeingDragged)
            .gesture(DragGesture(minimumDistance: DragStack.startDistance).onChanged { _ in start() })
    }

    private func start() {
        let source = FileDragSource.shared
        // The gesture reports again at every move until the button is up; AppKit takes over after the first.
        guard !source.isActive, let event = NSApp.currentEvent, event.type == .leftMouseDragged,
            let view = event.window?.contentView
        else { return }

        let files = DragStack.files(grabbed: item.url, selection: selection.urls)
        selection.beginDrag(files)
        let pictures = DragPictures.pictures(for: files, catalog: catalog, store: thumbnails, scale: displayScale)
        source.begin(
            files: files, pictures: pictures, view: view, event: event, reduceMotion: reduceMotion,
            scale: displayScale, colorScheme: colorScheme,
            onEvent: { [dragState, sounds] in
                dragState.apply($0)
                sounds.handle($0)
            })
    }
}
