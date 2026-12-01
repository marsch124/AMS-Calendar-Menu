import AppKit
import UniformTypeIdentifiers
import CalendarMenuCore

/// Reads what is dropped on the menu bar item: a mail from Apple Mail (handed over as an .eml file, often only
/// "promised" and written a moment later), a mail file from Finder, or a piece of text dragged out of any mail.
enum MailDrop {
    static let types: [NSPasteboard.PasteboardType] =
        NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) } + [.fileURL, .string, .html, .URL]

    static func canRead(_ board: NSPasteboard) -> Bool {
        board.canReadObject(forClasses: [NSFilePromiseReceiver.self, NSURL.self, NSString.self], options: nil)
    }

    /// Calls back on the main thread with the mail, or nil when nothing readable came.
    static func read(_ board: NSPasteboard, done: @escaping (Mail?) -> Void) {
        // 1. A mail file already on disk (dragged from Finder).
        if let urls = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           let file = urls.first, let mail = mail(at: file) {
            done(mail); return
        }
        // 2. A promised file: Apple Mail writes the .eml into a folder of ours a moment after the drop.
        if let promises = board.readObjects(forClasses: [NSFilePromiseReceiver.self], options: nil) as? [NSFilePromiseReceiver],
           let promise = promises.first {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent("MailDrop-" + UUID().uuidString, isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let text = board.string(forType: .string)
            var answered = false
            promise.receivePromisedFiles(atDestination: folder, options: [:], operationQueue: .main) { file, error in
                guard !answered else { return }
                answered = true
                let found = error == nil ? mail(at: file) : nil
                try? FileManager.default.removeItem(at: folder)
                done(found ?? text.map { MailFile.parse($0) })
            }
            return
        }
        // 3. Text dragged out of a mail.
        if let text = board.string(forType: .string), !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            done(MailFile.parse(text)); return
        }
        done(nil)
    }

    static func mail(at file: URL) -> Mail? {
        guard let data = try? Data(contentsOf: file), !data.isEmpty, data.count < 30_000_000 else { return nil }
        let raw = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) ?? ""
        return raw.isEmpty ? nil : MailFile.parse(raw)
    }
}
