//
//  FolderWatcher.swift
//  EasyCatch
//
//  Live updates (decision 29, spike 5): a dispatch source on the folder's file descriptor. It wakes for the folder's own
//  entries only (not subfolders), and when the folder itself is renamed, moved, deleted or its volume goes away.
//  It does not see a file's contents change; the Catalog rescans whenever the panel opens for that.
//

import Foundation

protocol FolderWatching: AnyObject {
    func stop()
}

final class FolderWatcher: FolderWatching {
    private let source: DispatchSourceFileSystemObject
    private let throttle: TimeInterval
    private let onChange: @MainActor () -> Void
    private var isScheduled = false

    /// - Parameters:
    ///   - throttle: after the first event, wait this long before reporting, so a burst (an unzip, 200 files) is
    ///     reported as one change. Spike 5: 200 files arrived within 65 ms. A later event starts a new wait, so a
    ///     long burst is reported every `throttle` seconds, not once at the end.
    ///   - onChange: entries were added, removed or renamed.
    ///   - onLost: the folder itself was renamed, moved, deleted or its volume went away. The watcher stops itself:
    ///     it follows the old location, and the folder list has to resolve the new one.
    init?(
        folder: URL, throttle: TimeInterval = 0.15, onChange: @escaping @MainActor () -> Void,
        onLost: @escaping @MainActor () -> Void
    ) {
        // `O_EVTONLY`: watch without keeping the volume busy (it can still be ejected).
        let descriptor = open(folder.path, O_EVTONLY)
        guard descriptor >= 0 else { return nil }
        self.throttle = throttle
        self.onChange = onChange
        source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor, eventMask: [.write, .delete, .rename, .revoke], queue: .main)
        source.setEventHandler { [weak self] in
            guard let self else { return }
            if !self.source.data.isDisjoint(with: [.delete, .rename, .revoke]) {
                self.stop()
                onLost()
            } else {
                self.schedule()
            }
        }
        source.setCancelHandler { close(descriptor) }
        source.resume()
    }

    private func schedule() {
        guard !isScheduled else { return }
        isScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + throttle) { [weak self] in
            guard let self, self.isScheduled else { return }
            self.isScheduled = false
            self.onChange()
        }
    }

    func stop() {
        isScheduled = false
        source.cancel()
    }

    deinit { source.cancel() }
}
