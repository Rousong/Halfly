import SwiftUI

struct SettlementView: View {
    @Environment(\.theme) private var theme
    let id: UUID
    let relatedBatch: UUID?
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var pending: Payment?

    var body: some View {
        NavigationStack {
            if let book = library.books.first(where: { $0.id == id }) {
                let suggestions = book.suggestions
                let net = book.balances
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(book.name).font(.headline)
                            Text(suggestions.isEmpty ? "已结清" : "待转账 " + money(suggestions.reduce(0) { $0 + $1.amount }))
                                .font(.system(.title, design: .rounded).bold())
                            Text("全部支出 \(money(book.total)) · \(book.people.count) 人").font(.subheadline)
                        }.foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                            .padding(22).background(theme.fill, in: RoundedRectangle(cornerRadius: 24))
                        if !suggestions.isEmpty {
                            Heading(title: "转账建议")
                            VStack(spacing: 16) {
                                ForEach(suggestions.indices, id: \.self) { index in
                                    let transfer = suggestions[index]
                                    HStack {
                                        details(transfer, in: book)
                                        Spacer()
                                        Button("记为已转") { pending = transfer }
                                            .font(.subheadline.bold()).buttonStyle(.bordered)
                                    }
                                }
                                Divider()
                                Text("请先在其他应用或线下转账。这里仅记录结果。")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }.panel()
                        }
                        Heading(title: "成员明细")
                        VStack(spacing: 18) {
                            ForEach(book.people.indices, id: \.self) { i in
                                let paid = book.expenses.reduce(0) { $0 + ($1.payer == i ? $1.amount : 0) }
                                let share = book.expenses.reduce(0) { $0 + ($1.shares[i] ?? 0) }
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Portrait(name: book.people[i], index: i)
                                        Text(book.people[i]).font(.headline)
                                        Spacer()
                                        Text(status(net[i])).font(.subheadline.bold())
                                            .foregroundStyle(net[i] > 0 ? Color.teal : net[i] < 0 ? theme.accent : .secondary)
                                    }
                                    Text("垫付 \(money(paid))  ·  分摊 \(money(share))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }.panel()
                        if !book.payments.isEmpty {
                            Heading(title: "转账记录")
                            VStack(spacing: 16) {
                                ForEach(book.payments.reversed()) { payment in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            if let relatedBatch, payment.settlement == relatedBatch {
                                                Text("与该支出同批结清").font(.caption.bold()).foregroundStyle(theme.accent)
                                            }
                                            details(payment, in: book)
                                            Text(payment.date, format: .dateTime.year().month().day().hour().minute())
                                                .font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Button("撤销") { pending = payment }.font(.subheadline)
                                    }
                                }
                            }.panel()
                        }
                    }.padding(18)
                }
                .background(Color.paper)
                .navigationTitle("分账结算").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("完成") { dismiss() } }
                    ToolbarItem(placement: .primaryAction) {
                        ShareLink(item: summary(book)) { Image(systemName: "square.and.arrow.up") }
                    }
                }
                .alert("确认转账记录", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), presenting: pending) { transfer in
                    let undo = book.payments.contains(transfer)
                    Button(undo ? "撤销记录" : "确认已转") {
                        var next = book
                        if undo {
                            next.reopen(transfer.settlement)
                            next.payments.removeAll { $0.id == transfer.id }
                        }
                        else { next.payments.append(Payment(from: transfer.from, to: transfer.to, amount: transfer.amount)) }
                        library.save(next)
                    }
                    Button("取消", role: .cancel) {}
                } message: { transfer in
                    Text(line(transfer, in: book) + "\n此操作只更新账本，不会收付款。")
                }
                .storageAlert(library)
            }
        }
    }

    private func status(_ amount: Int) -> String {
        amount == 0 ? "已结清" : (amount > 0 ? "应收 " : "应付 ") + money(amount)
    }

    private func details(_ transfer: Payment, in book: Book) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("\(book.people[transfer.from]) → \(book.people[transfer.to])").font(.subheadline)
            Text(money(transfer.amount)).font(.system(.title3, design: .rounded).bold())
        }
    }

    private func line(_ transfer: Payment, in book: Book) -> String {
        "\(book.people[transfer.from]) → \(book.people[transfer.to])  \(money(transfer.amount))"
    }

    private func summary(_ book: Book) -> String {
        var lines = ["【\(book.name)】合计 \(money(book.total))", ""]
        let net = book.balances
        lines += book.people.indices.map { "\(book.people[$0])  \(status(net[$0]))" }
        if !book.suggestions.isEmpty {
            lines += ["", "待转账"] + book.suggestions.map { line($0, in: book) }
        }
        return lines.joined(separator: "\n")
    }
}
