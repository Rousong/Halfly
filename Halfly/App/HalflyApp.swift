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
        do {
            try Archive.save(next, to: url)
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

    var body: some Scene {
        WindowGroup {
            BooksView()
                .environment(library)
                .environment(\.locale, Locale(identifier: "zh_CN"))
                .tint(.brand)
        }
    }
}
