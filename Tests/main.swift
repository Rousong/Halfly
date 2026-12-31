import Foundation

for bad in ["", "0.001", "-8", "1..2", "1.", "1e3", "9999999999", "a"] {
    precondition(cents(bad) == nil, bad)
}
precondition(cents("0.01") == 1 && cents("2,8") == 280 && cents("10") == 1000)
var trip = Book(kind: .trip, name: "大理", people: ["我", "小林", "阿南", "月月"])
let shares = equalShares(10000, among: [0,1,2])
precondition(shares == [0:3334,1:3333,2:3333])
trip.expenses.append(Expense(amount: 10000, payer: 3, shares: shares))
precondition(trip.balances == [-3334,-3333,-3333,10000])
trip.payments = trip.suggestions
precondition(trip.suggestions.isEmpty && trip.total == 10000)
trip.expenses[0].shares = [1:3000,2:7000]
precondition(trip.balances == [3334,333,-3667,0])
trip.payments += trip.suggestions
precondition(trip.balances.allSatisfy { $0 == 0 })
trip.payments.removeLast()
precondition(!trip.suggestions.isEmpty)
var home = Book(kind: .home, name: "家", people: ["甲","乙"])
home.expenses = [Expense(amount: 1299, payer: 1, shares: equalShares(1299, among: [0,1]))]
precondition(home.balances == [-650,650])
home.people.append("丙")
home.people[0] = "小甲"
precondition(home.balances == [-650,650,0])
let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer { try? FileManager.default.removeItem(at: file) }
try Archive.save([home,trip], to: file)
let saved = try Archive.load(file)
precondition(saved == [home,trip])
for count in 2...24 {
    var test = Book(kind: .trip, name: "多人", people: (1...count).map(String.init))
    for i in 1...100 {
        let members = (0..<count).filter { ($0+i)%3 != 0 }
        let amount = i*i
        let split = equalShares(amount, among: members)
        precondition(split.values.reduce(0,+) == amount)
        test.expenses.append(Expense(amount: amount, payer: i%count, shares: split))
    }
    precondition(test.balances.reduce(0,+) == 0)
    test.payments = test.suggestions
    precondition(test.balances.allSatisfy { $0 == 0 })
}
print("通过：金额、家庭、旅行、指定分摊、结清与撤销、成员变化、本地保存、2～24 人共 2300 笔支出")

var example = Book(kind: .trip, name: "旅行", people: ["甲","乙","丙"])
example.expenses = [
    Expense(amount: 10000, payer: 0, shares: equalShares(10000, among: [0,1,2])),
    Expense(amount: 3000, payer: 1, shares: equalShares(3000, among: [1,2]))
]
precondition(example.total == 13000 && example.balances == [6666,-1833,-4833])
let first = example.suggestions[0]
precondition(first.from == 2 && first.to == 0 && first.amount == 4833)
example.payments.append(first)
precondition(example.balances == [1833,-1833,0])
example.payments += example.suggestions
try Archive.save([example], to: file)
let reopened = try Archive.load(file)[0]
precondition(reopened.total == 13000 && reopened.payments.count == 2 && reopened.suggestions.isEmpty)
example.expenses.removeAll()
precondition(example.balances == [-6666,1833,4833])
precondition(money(123456) == "¥1,234.56")
for value in [0,1,9,10,11,101,9999999999] {
    precondition(cents(decimalText(value)) == value)
}
try Data("invalid".utf8).write(to: file)
do {
    _ = try Archive.load(file)
    fatalError("损坏文件不能当作新账本打开")
} catch is DecodingError {}
print("通过：三人旅行示例、结算后删账、金额显示、损坏文件保护")

var rounds = Book(kind: .home, name: "结清标记", people: ["甲","乙","丙"])
rounds.expenses = [Expense(amount: 300, payer: 0, shares: equalShares(300, among: [0,1,2]))]
rounds.payments.append(rounds.suggestions[0])
rounds.markSettled()
precondition(rounds.expenses[0].settlement == nil)
rounds.payments += rounds.suggestions
rounds.markSettled()
let firstRound = rounds.expenses[0].settlement
precondition(firstRound != nil)
rounds.expenses.append(Expense(amount: 200, payer: 1, shares: [0:100,1:100]))
rounds.markSettled()
try Archive.save([rounds], to: file)
rounds = try Archive.load(file)[0]
precondition(rounds.expenses.map(\.settlement) == [firstRound, nil])
rounds.payments += rounds.suggestions
rounds.markSettled()
precondition(rounds.expenses[1].settlement != nil && rounds.expenses[1].settlement != firstRound)
rounds.reopen(rounds.payments.removeLast().settlement)
rounds.markSettled()
precondition(rounds.expenses.map(\.settlement) == [firstRound, nil])
print("通过：部分转账、分批结清、新增支出、重启和撤销标记")

let original = rounds
var changed = rounds.expenses[0]
changed.note = "修改备注"
precondition(!rounds.replaceExpense(changed))
precondition(!rounds.deleteExpense(changed.id))
precondition(rounds == original)
let payment = rounds.payments.removeLast()
rounds.reopen(payment.settlement)
changed.settlement = nil
precondition(rounds.replaceExpense(changed))
precondition(rounds.deleteExpense(changed.id))

var offset = Book(kind: .home, name: "抵消", people: ["甲","乙"])
offset.expenses = [0,1].map { Expense(amount: 100, payer: $0, shares: [0:50,1:50]) }
offset.markSettled()
precondition(!offset.deleteExpense(offset.expenses[0].id))
offset.reopen(offset.expenses[0].settlement)
offset.markSettled()
try Archive.save([offset], to: file)
offset = try Archive.load(file)[0]
offset.markSettled()
precondition(offset.deleteExpense(offset.expenses[0].id))
print("通过：已结清禁止改删、撤销后解锁、自动抵消撤销后重启可编辑")

let export = Backup(books: [home, original])
let data = try JSONEncoder().encode(export)
let backup = try Backup.read(data)
precondition(backup.books == [home, original])
try Archive.save(backup.books, to: file)
let restored = try Archive.load(file)
precondition(restored == backup.books)
func reject(_ books: [Book]) throws {
    let data = try JSONEncoder().encode(Backup(books: books))
    precondition((try? Backup.read(data)) == nil)
}
try reject([])
try reject([home, home])
var corrupt = home
corrupt.expenses[0].payer = 3
try reject([corrupt])
corrupt = home
corrupt.expenses[0].shares = [-1:1299]
try reject([corrupt])
corrupt.expenses[0].shares = [0:1200]
try reject([corrupt])
corrupt.expenses[0].shares = [0:Int.max,1:1]
try reject([corrupt])
corrupt = home
corrupt.payments = [Payment(from: 0, to: 3, amount: 20)]
try reject([corrupt])
precondition((try? Backup.read(Data("{}".utf8))) == nil)
let unchanged = try Archive.load(file)
precondition(unchanged == restored)
print("通过：备份还原保留结清状态，空文件、重复账本、无效成员和分摊错误均被拒绝")

let legacy = Data("""
{"version":1,"createdAt":0,"books":[{"id":"00000000-0000-0000-0000-000000000001",
"kind":"家庭","name":"旧账","people":["甲","乙"],"payments":[],"expenses":[
{"id":"00000000-0000-0000-0000-000000000002","date":0,"category":"日用","note":"",
"amount":500,"payer":0,"shares":{"0":250,"1":250},"custom":false}]}]}
""".utf8)
var family = try Backup.read(legacy).books[0]
precondition(family.categories.map(\.name) == ["餐饮","交通","住宿","购物","日用","玩乐","居家","其他"])
precondition(family.expenses[0].category == Category(.daily))
let otherFamily = Book(kind: .home, name: "父母家", people: ["甲","乙"])
let utilities = Category.suggestions(for: .home)
precondition(utilities.map(\.name) == ["电费","网费","瓦斯","保险"])
let power = Category(.power, name: "  峰谷电费 ")
precondition(power.name == "峰谷电费")
precondition(family.setCategories([power] + utilities + family.categories))
precondition(otherFamily.categories == Category.defaults && trip.categories == Category.defaults)
precondition(!family.setCategories([]))
precondition(!family.setCategories([Category(.water, name: "  ")]))
precondition(!family.setCategories([power, Category(.gas, name: "峰谷电费")]))
precondition(family.categories.first == power)
family.expenses.append(Expense(category: power, amount: 900, payer: 1, shares: [0:450,1:450]))
family.payments = family.suggestions
family.markSettled()
let history = family.expenses
precondition(family.setCategories([Category(.water), Category(.power, name: "夜间用电")]))
precondition(family.expenses == history && family.expenses[1].title == "峰谷电费")
precondition(family.expenses[1].settlement != nil && !family.deleteExpense(family.expenses[1].id))
let customized = [family, otherFamily, trip]
try Archive.save(customized, to: file)
let savedCategories = try Archive.load(file)
let importCategories = try Backup.read(JSONEncoder().encode(Backup(books: savedCategories)))
precondition(importCategories.version == 2 && importCategories.books == customized)
try reject([Book(kind: .home, name: "空列表", people: ["甲","乙"], customCategories: [])])
try reject([Book(kind: .home, name: "重复分类", people: ["甲","乙"], customCategories: [power,power])])
corrupt = family
corrupt.expenses[0].category = Category(.tag, name: " ")
try reject([corrupt])
print("通过：旧版分类、家庭常用分类、同类与跨类型账本隔离、重名和空分类、历史结清保护、保存与恢复")

precondition(family.cover == nil && family.displayCover == .art(.home))
precondition(trip.cover == nil && trip.displayCover == .art(.trip))
let assets = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .appending(path: "Halfly/Resources/Assets.xcassets")
for art in CoverArt.allCases {
    let source = try Data(contentsOf: assets.appending(path: "\(art.rawValue).imageset/\(art.rawValue).jpg"))
    guard let photo = BookCover.fromPhoto(source) else { fatalError("无法处理图片：\(art)") }
    family.cover = .art(art)
    trip.cover = photo
    try Archive.save([family, trip], to: file)
    let books = try Archive.load(file)
    let recovered = try Backup.read(JSONEncoder().encode(Backup(books: books)))
    precondition(recovered.books == [family, trip])
    precondition(recovered.books[0].displayCover == .art(art) && recovered.books[1].displayCover == photo)
}
let invalidPhoto = Data("invalid".utf8)
precondition(BookCover.fromPhoto(invalidPhoto) == nil)
corrupt = home
corrupt.cover = .photo(invalidPhoto)
try reject([corrupt])
guard case .photo(let jpeg) = trip.cover else { fatalError("未保存自选照片") }
corrupt.cover = .photo(jpeg.prefix(jpeg.count / 2))
try reject([corrupt])
print("通过：旧账本默认封面、内置插画与自选照片、独立保存与备份恢复、拒绝无效图片")
