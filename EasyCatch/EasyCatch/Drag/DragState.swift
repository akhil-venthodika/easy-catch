//
//  DragState.swift
//  EasyCatch
//
//  Which files are being dragged right now, so the panel can show them in their dragged look (decision 47). It follows the
//  tracker's two events: a drag that starts sets the files, a drag that ends (dropped or not) clears them.
//  Files in folders that aren't on screen are in the set too; no tile asks for them, so nothing shows for them.
//

import Foundation
import Observation

@Observable
final class DragState {
    private(set) var files: Set<URL> = []

    var isDragging: Bool { !files.isEmpty }

    func isBeingDragged(_ url: URL) -> Bool { files.contains(url) }

    func apply(_ event: DragEvent) {
        switch event {
        case .started(let dragged): files = Set(dragged)
        case .ended: files = []
        }
    }
}
