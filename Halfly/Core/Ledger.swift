import Foundation

func cents(_ input: String) -> Int? {
    let parts = input.replacingOccurrences(of: ",", with: ".")
        .split(separator: ".", omittingEmptySubsequences: false)
    guard parts.count <= 2, parts[0].count <= 8,
          parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy { ("0"..."9").contains($0) } }),
          let units = Int(parts[0]) else { return nil }
    if parts.count == 1 { return units * 100 }
    guard parts[1].count <= 2, let fraction = Int(parts[1]) else { return nil }
    return units * 100 + fraction * (parts[1].count == 1 ? 10 : 1)
}

func decimalText(_ amount: Int) -> String {
    String(format: "%lld.%02lld", amount / 100, amount % 100)
}

func money(_ amount: Int) -> String {
    "¥" + (Decimal(abs(amount)) / 100).formatted(.number.locale(Locale(identifier: "zh_CN")).precision(.fractionLength(2)))
}

func equalShares(_ amount: Int, among people: [Int]) -> [Int:Int] {
    var result = [Int:Int]()
    for (offset, index) in people.enumerated() {
        result[index] = amount / people.count + (offset < amount % people.count ? 1 : 0)
    }
    return result
}

enum Kind: String, Codable, CaseIterable {
    case home = "家庭", trip = "旅行"

    var defaultCover: BookCover { .art(self == .home ? .home : .trip) }
}

struct Expense: Identifiable, Codable, Equatable {
    var id = UUID()
    var date = Date()
    var settlement: UUID?
    var category = Category(.food)
    var note = ""
    var amount: Int
    var payer: Int
    var shares: [Int:Int]
    var custom = false
    var title: String { note.isEmpty ? category.name : note }
}

struct Payment: Identifiable, Codable, Equatable {
    var id = UUID()
    var date = Date()
    var settlement: UUID?
    let from: Int
    let to: Int
    let amount: Int
}

struct Book: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: Kind
    var name: String
    // 成员只允许改名和末尾追加，支出和转账始终引用同一位置。
    var people: [String]
    var expenses: [Expense] = []
    var payments: [Payment] = []
    private(set) var automaticSettlementPaused: Bool?
    private(set) var customCategories: [Category]?
    var cover: BookCover?

    var displayCover: BookCover { cover ?? kind.defaultCover }
    var categories: [Category] { customCategories ?? Category.defaults }

    mutating func setCategories(_ categories: [Category]) -> Bool {
        guard Category.valid(categories) else { return false }
        customCategories = categories
        return true
    }

    var total: Int { expenses.reduce(0) { $0 + $1.amount } }

    var balances: [Int] {
        var net = Array(repeating: 0, count: people.count)
        for expense in expenses {
            net[expense.payer] += expense.amount
            for (person, share) in expense.shares { net[person] -= share }
        }
        for transfer in payments {
            net[transfer.from] += transfer.amount
            net[transfer.to] -= transfer.amount
        }
        return net
    }

    mutating func replaceExpense(_ expense: Expense) -> Bool {
        guard let i = expenses.firstIndex(where: { $0.id == expense.id }),
              expenses[i].settlement == nil, expense.settlement == nil else { return false }
        expenses[i] = expense
        return true
    }

    mutating func deleteExpense(_ id: UUID) -> Bool {
        guard let i = expenses.firstIndex(where: { $0.id == id }),
              expenses[i].settlement == nil else { return false }
        expenses.remove(at: i)
        return true
    }

    mutating func markSettled() {
        guard balances.allSatisfy({ $0 == 0 }), !expenses.isEmpty else {
            automaticSettlementPaused = nil
            return
        }
        guard automaticSettlementPaused != true else { return }
        let batch = UUID()
        for i in expenses.indices where expenses[i].settlement == nil {
            expenses[i].settlement = batch
        }
        for i in payments.indices where payments[i].settlement == nil {
            payments[i].settlement = batch
        }
    }

    mutating func reopen(_ batch: UUID?) {
        guard let batch else { return }
        // 没有转账可撤销时，避免保存或重启立刻把零余额的支出锁回去。
        if !payments.contains(where: { $0.settlement == batch }) {
            automaticSettlementPaused = true
        }
        for i in expenses.indices where expenses[i].settlement == batch {
            expenses[i].settlement = nil
        }
        for i in payments.indices where payments[i].settlement == batch {
            payments[i].settlement = nil
        }
    }

    var suggestions: [Payment] {
        var net = balances
        var transfers = [Payment]()
        while let from = net.indices.min(by: { net[$0] < net[$1] }), net[from] < 0,
              let to = net.indices.max(by: { net[$0] < net[$1] }), net[to] > 0 {
            let amount = min(-net[from], net[to])
            transfers.append(Payment(from: from, to: to, amount: amount))
            net[from] += amount
            net[to] -= amount
        }
        return transfers
    }
}

enum Archive {
    static func load(_ url: URL) throws -> [Book] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        return try JSONDecoder().decode([Book].self, from: Data(contentsOf: url))
    }

    static func save(_ books: [Book], to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(books).write(to: url, options: .atomic)
    }
}
