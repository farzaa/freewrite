import Foundation

struct HumanEntry: Identifiable, Equatable {
    let id: UUID
    let date: String          // Display format: "MMM d"
    let filename: String      // [UUID]-[YYYY-MM-DD-HH-mm-ss].md
    var previewText: String
}

// Same on-disk format as the macOS app: plain markdown files in
// Documents/Freewrite named [UUID]-[YYYY-MM-DD-HH-mm-ss].md
final class EntryStore: ObservableObject {
    @Published var entries: [HumanEntry] = []

    private let fileManager = FileManager.default

    let directory: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Freewrite")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    private let filenameDateFormat: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd-HH-mm-ss"
        return f
    }()

    private let displayDateFormat: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f
    }()

    func loadExistingEntries() {
        guard let urls = try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else {
            entries = []
            return
        }
        let mdFiles = urls.filter { $0.pathExtension == "md" }

        let parsed: [(entry: HumanEntry, date: Date)] = mdFiles.compactMap { url in
            let filename = url.lastPathComponent
            guard let uuidMatch = filename.range(of: "\\[(.*?)\\]", options: .regularExpression),
                  let dateMatch = filename.range(of: "\\[(\\d{4}-\\d{2}-\\d{2}-\\d{2}-\\d{2}-\\d{2})\\]", options: .regularExpression),
                  let uuid = UUID(uuidString: String(filename[uuidMatch].dropFirst().dropLast())),
                  let fileDate = filenameDateFormat.date(from: String(filename[dateMatch].dropFirst().dropLast()))
            else { return nil }

            let content = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            let entry = HumanEntry(
                id: uuid,
                date: displayDateFormat.string(from: fileDate),
                filename: filename,
                previewText: Self.preview(of: content)
            )
            return (entry, fileDate)
        }

        entries = parsed.sorted { $0.date > $1.date }.map { $0.entry }
    }

    @discardableResult
    func createNewEntry(initialText: String = "") -> HumanEntry {
        let id = UUID()
        let now = Date()
        let filename = "[\(id.uuidString)]-[\(filenameDateFormat.string(from: now))].md"
        let entry = HumanEntry(
            id: id,
            date: displayDateFormat.string(from: now),
            filename: filename,
            previewText: Self.preview(of: initialText)
        )
        try? initialText.write(to: directory.appendingPathComponent(filename), atomically: true, encoding: .utf8)
        entries.insert(entry, at: 0)
        return entry
    }

    func save(entry: HumanEntry, text: String) {
        try? text.write(to: directory.appendingPathComponent(entry.filename), atomically: true, encoding: .utf8)
        if let idx = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[idx].previewText = Self.preview(of: text)
        }
    }

    func loadText(entry: HumanEntry) -> String {
        (try? String(contentsOf: directory.appendingPathComponent(entry.filename), encoding: .utf8)) ?? ""
    }

    func delete(entry: HumanEntry) {
        try? fileManager.removeItem(at: directory.appendingPathComponent(entry.filename))
        entries.removeAll { $0.id == entry.id }
    }

    private static func preview(of content: String) -> String {
        let flat = content
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return flat.isEmpty ? "" : String(flat.prefix(30)) + "..."
    }
}
