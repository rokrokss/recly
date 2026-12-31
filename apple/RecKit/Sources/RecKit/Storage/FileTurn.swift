#if os(iOS) || os(macOS)
import Foundation
import os
import ReclyCore

/// docs/03 "Storage location": a coordinated read or write of a file other programs also reach — in the app's iCloud folder
/// (`ICloudContainer`) or in the folder the user picked (`PickedFolder`). `NSFileCoordinator` waits until every other reader and
/// writer lets the file go, for as long as that takes; this gives up on it.
struct FileTurn {
    /// How long a turn is waited for. The core runs one job at a time, so a turn that never comes would hold every other
    /// recording's upload behind this one.
    static let limit: TimeInterval = 60
    /// A wait this long is logged even when the turn came: what an ordinary long wait looks like on a user's device is only
    /// known from there.
    private static let slow: TimeInterval = 10
    /// Its own queue: the shared one is where the blocked calls are.
    private static let timer = DispatchQueue(label: "app.recly.file-turn")

    /// Whose files these are: what the core waits for, and the name in the log.
    let storage: StorageKind

    func read(_ operation: String, _ url: URL, limit: TimeInterval = limit, _ body: (URL) throws -> Void) throws {
        try take(operation, url, writing: nil, limit: limit, body)
    }

    func write(
        _ operation: String,
        _ url: URL,
        options: NSFileCoordinator.WritingOptions,
        limit: TimeInterval = limit,
        _ body: (URL) throws -> Void
    ) throws {
        try take(operation, url, writing: options, limit: limit, body)
    }

    /// Runs [body] when the file is free — to write with [writing], or to read when that is nil — and gives up after [limit]
    /// seconds of waiting for that. Cancelling ends only the wait: [body] then never runs, so a write given up on cannot land
    /// later over a newer one, and a [body] that has begun is finished however long it takes.
    ///
    /// The system cancels the wait the same way when it suspends the app. Either way the file is as it was, and the storage is
    /// one the core comes back to: a `StorageUnavailableException`, kept inside the `NSError` by `asError()`, is a wait that
    /// spends no attempt.
    private func take(
        _ operation: String,
        _ url: URL,
        writing: NSFileCoordinator.WritingOptions?,
        limit: TimeInterval,
        _ body: (URL) throws -> Void
    ) throws {
        let name = storage == .icloud ? "icloud" : "folder"
        let logger = os.Logger(subsystem: CoreBridge.appName, category: name)
        let coordinator = NSFileCoordinator(filePresenter: nil)
        let giveUp = DispatchWorkItem { coordinator.cancel() }
        let asked = DispatchTime.now()
        func waited() -> Int { Int((DispatchTime.now().uptimeNanoseconds - asked.uptimeNanoseconds) / 1_000_000_000) }
        Self.timer.asyncAfter(deadline: asked + limit, execute: giveUp)
        defer { giveUp.cancel() }

        var coordination: NSError?
        var failure: Error?
        func turn(_ target: URL) {
            giveUp.cancel()
            let seconds = waited()
            if TimeInterval(seconds) >= Self.slow {
                logger.notice("\(name, privacy: .public).wait.slow op=\(operation, privacy: .public) sec=\(seconds, privacy: .public)")
            }
            do { try body(target) } catch { failure = error }
        }
        if let writing {
            coordinator.coordinate(writingItemAt: url, options: writing, error: &coordination, byAccessor: turn)
        } else {
            coordinator.coordinate(readingItemAt: url, options: [], error: &coordination, byAccessor: turn)
        }
        if let error = coordination, error.domain == NSCocoaErrorDomain, error.code == NSUserCancelledError {
            let seconds = waited()
            logger.warning("\(name, privacy: .public).wait.cancelled op=\(operation, privacy: .public) sec=\(seconds, privacy: .public)")
            throw StorageUnavailableException(kind: storage, message: "gave up waiting for a file after \(seconds)s (\(operation))").asError()
        }
        if let error = coordination ?? failure { throw error }
    }
}
#endif
