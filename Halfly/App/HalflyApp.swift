import SwiftUI

@MainActor @Observable
final class Library {
    private(set) var books = [Book]()
    var loadFailed = false
    var saveFailed = false
    private let url = URL.applicationSupportDirectory.appending(path: "books.json")

    init() { reload() }

    func reload() {
        do {
            books = try Archive.load(url)
            for i in books.indices { books[i].markSettled() }
            loadFailed = false
        } catch { loadFailed = true }
    }

    @discardableResult
    func save(_ book: Book, deleting: Bool = false) -> Bool {
        guard !loadFailed else { return false }
        var book = book
        book.markSettled()
        var next = books
        if deleting { next.removeAll { $0.id == book.id } }
        else if let index = books.firstIndex(where: { $0.id == book.id }) { next[index] = book }
        else { next.insert(book, at: 0) }
        return write(next)
    }

    func restore(_ backup: Backup) -> Bool {
        var restored = backup.books
        for i in restored.indices { restored[i].markSettled() }
        return write(restored)
    }

    private func write(_ next: [Book]) -> Bool {
        do {
            try Archive.save(next, to: url)
            loadFailed = false
            books = next
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}

@main
struct HalflyApp: App {
    @State private var library = Library()
    @State private var lock = AppLock()
    @Environment(\.scenePhase) private var phase
    @AppStorage("appearance") private var appearance = Appearance.system
    @AppStorage("theme") private var theme = Theme.iris

    var body: some Scene {
        WindowGroup {
            BooksView()
                .environment(library)
                .environment(\.locale, Locale(identifier: "zh_CN"))
                .environment(lock)
                .environment(\.theme, theme)
                .tint(theme.accent)
                .preferredColorScheme(appearance.scheme)
                .onChange(of: phase, initial: true) { _, phase in
                    lock.update(phase, scheme: appearance.scheme, theme: theme)
                }
        }
    }
}
