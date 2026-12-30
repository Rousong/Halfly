import SwiftUI

struct BookView: View {
    let book: Book
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var managing = false
    @State private var deleting = false
    @State private var editing: Expense?
    @State private var settling = false
    @State private var monthOnly = false

    private var expenses: [Expense] {
        book.expenses.filter {
            !monthOnly || Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .month)
        }.sorted { $0.date > $1.date }
    }

    var body: some View {
        let items = expenses
        let groups = Dictionary(grouping: items) { Calendar.current.startOfDay(for: $0.date) }
        ScrollView {
            LazyVStack(spacing: 18) {
                Cover(kind: book.kind) {
                    Text(monthOnly ? "本月支出" : "累计支出").font(.subheadline.weight(.medium))
                    Text(money(items.reduce(0) { $0 + $1.amount }))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                    Text("\(items.count) 笔 · \(book.people.count) 位成员").font(.footnote)
                    HStack(spacing: -6) {
                        ForEach(book.people.indices.prefix(4), id: \.self) { i in
                            Portrait(name: book.people[i], index: i)
                                .background(.white, in: Circle()).overlay(Circle().stroke(.white, lineWidth: 2))
                        }
                    }.padding(.top, 3)
                }
                Button { settling = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.left.arrow.right").font(.headline)
                            .frame(width: 42, height: 42).background(.white.opacity(0.16), in: Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text("分账结算").font(.headline)
                            Text(book.suggestions.isEmpty ? "暂无待转账" : "全部账单 · \(book.suggestions.count) 笔待转账")
                                .font(.caption).opacity(0.84)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.subheadline.bold())
                    }.padding(16).foregroundStyle(.white).background(Color.ink, in: RoundedRectangle(cornerRadius: 22))
                }.buttonStyle(.plain)
                HStack {
                    Heading(title: "支出明细")
                    Picker("时间", selection: $monthOnly) {
                        Text("全部").tag(false)
                        Text("本月").tag(true)
                    }.pickerStyle(.segmented).frame(width: 134)
                }.padding(.top, 6)
                if items.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "receipt").font(.largeTitle).foregroundStyle(Color.brand)
                        Text(monthOnly ? "本月还没有支出" : "记下第一笔共同开销").font(.headline)
                        Text("选好谁付了钱，再勾选一起分摊的人").font(.subheadline).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity).padding(.vertical, 22).panel()
                }
                ForEach(groups.keys.sorted(by: >), id: \.self) { day in
                    VStack(spacing: 14) {
                        Text(day, format: .dateTime.year().month().day().weekday())
                            .font(.subheadline.bold()).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(groups[day] ?? []) { item in
                            Button { editing = item } label: {
                                HStack(spacing: 12) {
                                    CategoryBadge(category: item.category)
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(item.title).font(.headline)
                                        Text("\(book.people[item.payer]) 付款 · \(item.shares.count) 人分摊")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }.lineLimit(1)
                                    Spacer(minLength: 0)
                                    Text(money(item.amount)).font(.system(.headline, design: .rounded))
                                        .lineLimit(1).minimumScaleFactor(0.65)
                                }.contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }.panel()
                }
            }.padding(.horizontal, 20).padding(.vertical, 12)
        }
        .background(Color.paper)
        .safeAreaInset(edge: .bottom) {
            Button {
                editing = Expense(amount: 0, payer: book.expenses.first?.payer ?? 0, shares: [:])
            } label: { Label("记一笔", systemImage: "plus") }
                .buttonStyle(MainButton()).padding(.horizontal, 24).padding(.vertical, 10)
                .background(.ultraThinMaterial)
        }
        .navigationTitle(book.name).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu {
                Button("管理账本与成员", systemImage: "person.2") { managing = true }
                Button("删除账本", systemImage: "trash", role: .destructive) { deleting = true }
            } label: { Image(systemName: "ellipsis.circle") }.accessibilityLabel("账本选项")
        }
        .confirmationDialog("删除「\(book.name)」及全部记录？此操作无法撤销。", isPresented: $deleting, titleVisibility: .visible) {
            Button("删除账本", role: .destructive) {
                if library.save(book, deleting: true) { dismiss() }
            }
        }
        .sheet(isPresented: $managing) { BookEditor(book: book) }
        .sheet(item: $editing) { ExpenseEditor(book: book, expense: $0) }
        .sheet(isPresented: $settling) { SettlementView(id: book.id) }
        .storageAlert(library)
    }
}
