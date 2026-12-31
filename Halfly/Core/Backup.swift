import Foundation

struct Backup: Codable {
    let version: Int
    let createdAt: Date
    let books: [Book]

    init(books: [Book]) {
        version = 2
        createdAt = Date()
        self.books = books
    }

    static func read(_ data: Data) throws -> Backup {
        let backup = try JSONDecoder().decode(Backup.self, from: data)
        let books = backup.books
        guard (1...2).contains(backup.version), !books.isEmpty,
              Set(books.map(\.id)).count == books.count,
              books.allSatisfy(valid) else { throw CocoaError(.fileReadCorruptFile) }
        return backup
    }

    // 外部文件中的成员位置会被直接用作数组下标，写入本地之前先检查整本账。
    private static func valid(_ book: Book) -> Bool {
        let indices = book.people.indices
        guard indices.count >= 2, Set(book.people).count == indices.count,
              !book.people.contains(""), !book.name.isEmpty, book.displayCover.isValid, Category.valid(book.categories),
              Set(book.expenses.map(\.id)).count == book.expenses.count,
              Set(book.payments.map(\.id)).count == book.payments.count else { return false }

        var remaining = Int.max
        for expense in book.expenses {
            guard !expense.category.name.isEmpty,
                  indices.contains(expense.payer), (1...9_999_999_999).contains(expense.amount),
                  expense.amount <= remaining else { return false }
            var due = expense.amount
            for (person, share) in expense.shares {
                guard indices.contains(person), (0...due).contains(share) else { return false }
                due -= share
            }
            guard due == 0 else { return false }
            remaining -= expense.amount
        }
        for payment in book.payments {
            guard indices.contains(payment.from), indices.contains(payment.to),
                  payment.from != payment.to, payment.amount > 0,
                  payment.amount <= remaining else { return false }
            remaining -= payment.amount
        }
        return true
    }
}
