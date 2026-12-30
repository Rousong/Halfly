import SwiftUI

struct ExpenseEditor: View {
    @Environment(\.theme) private var theme
    let book: Book
    let originalCategory: Category?
    private var isNew: Bool { originalCategory == nil }
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Expense
    @State private var input: String
    @State private var selected: Set<Int>
    @State private var fields: [String]
    @State private var deleting = false
    @State private var managingCategories = false
    @FocusState private var focus: Int?

    init(book: Book, expense: Expense) {
        self.book = book
        let isNew = expense.amount == 0
        originalCategory = isNew ? nil : expense.category
        var initial = expense
        if isNew, let first = book.categories.first { initial.category = first }
        _draft = State(initialValue: initial)
        _input = State(initialValue: isNew ? "" : decimalText(expense.amount))
        _selected = State(initialValue: isNew ? Set(book.people.indices) : Set(expense.shares.keys))
        _fields = State(initialValue: book.people.indices.map { expense.shares[$0].map(decimalText) ?? "" })
    }

    private var amount: Int { cents(input) ?? 0 }
    private var participants: [Int] { book.people.indices.filter { selected.contains($0) } }
    private var shares: [Int:Int] {
        if !draft.custom { return equalShares(amount, among: participants) }
        var values = [Int:Int]()
        for i in participants { values[i] = cents(fields[i]) }
        return values
    }

    private var issue: String? {
        if amount == 0 { return input.isEmpty ? "请输入支出金额" : "请输入正数，最多 8 位整数、2 位小数" }
        if selected.isEmpty { return "请选择参与分摊的人" }
        if draft.custom {
            if shares.count != selected.count { return "请填写每位参与人的金额" }
            let delta = amount - shares.values.reduce(0,+)
            if delta != 0 { return (delta > 0 ? "还差 " : "超出 ") + money(delta) }
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("支出金额（人民币）").font(.subheadline).foregroundStyle(.secondary)
                        HStack {
                            Text("¥").foregroundStyle(theme.accent)
                            TextField("0.00", text: $input).keyboardType(.decimalPad).focused($focus, equals: -1)
                                .minimumScaleFactor(0.5).accessibilityLabel("支出金额")
                        }.font(.system(size: 38, weight: .bold, design: .rounded))
                        Divider()
                        TextField("备注，如晚餐、超市采购", text: $draft.note).focused($focus, equals: -2)
                    }.panel()
                    categoryPanel
                    VStack(spacing: 12) {
                        DatePicker("日期", selection: $draft.date, in: ...Date(), displayedComponents: .date)
                        Divider()
                        HStack {
                            Text("谁付的钱")
                            Spacer()
                            Picker("付款人", selection: $draft.payer) {
                                ForEach(book.people.indices, id: \.self) { i in Text(book.people[i]).tag(i) }
                            }.labelsHidden()
                        }
                    }.panel()
                    splitPanel
                    if !isNew {
                        Button("删除这笔支出", role: .destructive) { deleting = true }.padding()
                    }
                }.padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.paper)
            .navigationTitle(isNew ? "记一笔" : "编辑支出")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(issue != nil)
                        .foregroundStyle(issue == nil ? theme.accent : Color.secondary)
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Text(issue ?? "已分摊 \(money(amount)) · \(selected.count) 人")
                        .font(.footnote.bold()).foregroundStyle(issue == nil ? theme.accent : Color.secondary)
                        .frame(maxWidth: .infinity)
                    if focus != nil {
                        Button { focus = nil } label: {
                            Image(systemName: "keyboard.chevron.compact.down").frame(width: 44, height: 44)
                        }.accessibilityLabel("收起键盘")
                    }
                }.padding(.horizontal, 16).frame(minHeight: 48).background(Color.paper)
            }
            .confirmationDialog("删除支出后会重新计算分账，已记录的转账仍会保留。", isPresented: $deleting, titleVisibility: .visible) {
                Button("删除支出", role: .destructive) {
                    guard var updated = library.books.first(where: { $0.id == book.id }),
                          updated.deleteExpense(draft.id) else { return }
                    if library.save(updated) { dismiss() }
                }
            }
            .storageAlert(library)
            .onAppear { if isNew { focus = -1 } }
        }
    }

    private var categoryPanel: some View {
        let categories = library.books.first { $0.id == book.id }?.categories ?? book.categories
        return VStack(spacing: 14) {
            HStack {
                Text("支出分类").font(.headline)
                Spacer()
                Button {
                    focus = nil
                    managingCategories = true
                } label: {
                    Label("管理分类", systemImage: "slider.horizontal.3").font(.subheadline.weight(.medium))
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 14) {
                ForEach(categories, id: \.self) { category in
                    let selected = draft.category == category
                    Button { draft.category = category } label: {
                        VStack(spacing: 5) {
                            CategoryBadge(category: category, selected: selected)
                            Text(category.name).font(.caption.bold()).lineLimit(2).minimumScaleFactor(0.8)
                                .foregroundStyle(selected ? theme.accent : Color.primary)
                        }.frame(maxWidth: .infinity).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            if let originalCategory, !categories.contains(originalCategory) {
                Divider()
                Button { draft.category = originalCategory } label: {
                    HStack {
                        CategoryBadge(category: originalCategory)
                        Text("原分类 · \(originalCategory.name)").font(.subheadline)
                        Spacer()
                        if draft.category == originalCategory {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(theme.accent)
                        }
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityAddTraits(draft.category == originalCategory ? .isSelected : [])
            }
        }
        .panel()
        .sheet(isPresented: $managingCategories) {
            CategoryManager(book: book, categories: categories, selection: draft.category) { selected in
                if draft.category != originalCategory { draft.category = selected }
            }
        }
    }

    private var splitPanel: some View {
        VStack(spacing: 15) {
            HStack {
                Heading(title: "谁来分摊")
                Button(selected.count == book.people.count ? "清空" : "全选") {
                    selected = selected.count == book.people.count ? [] : Set(book.people.indices)
                }.font(.subheadline)
            }
            Picker("分摊方式", selection: $draft.custom) {
                Text("平均分").tag(false)
                Text("指定金额").tag(true)
            }.pickerStyle(.segmented)
            ForEach(book.people.indices, id: \.self) { i in
                HStack {
                    Button {
                        if selected.contains(i) { selected.remove(i) } else { selected.insert(i) }
                    } label: {
                        HStack {
                            Image(systemName: selected.contains(i) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selected.contains(i) ? theme.accent : Color.gray)
                            Portrait(name: book.people[i], index: i)
                            Text(book.people[i]).foregroundStyle(Color.primary)
                            Spacer()
                        }.contentShape(Rectangle())
                    }
                    if selected.contains(i) {
                        if draft.custom {
                            TextField("0.00", text: $fields[i]).keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing).frame(width: 115)
                                .textFieldStyle(.roundedBorder).focused($focus, equals: i)
                                .accessibilityLabel(book.people[i] + "分摊金额")
                        } else {
                            Text(money(shares[i] ?? 0)).font(.subheadline.monospacedDigit())
                        }
                    }
                }
            }
            if !draft.custom && !selected.isEmpty && amount % selected.count != 0 {
                Text("余下的分币按成员顺序，每人多分 0.01 元。").font(.caption).foregroundStyle(.secondary)
            }
        }.panel()
    }

    private func save() {
        guard issue == nil, var updated = library.books.first(where: { $0.id == book.id }) else { return }
        draft.note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.shares = shares
        draft.amount = amount
        if isNew {
            updated.expenses.insert(draft, at: 0)
        } else if !updated.replaceExpense(draft) {
            return
        }
        if library.save(updated) { dismiss() }
    }
}
