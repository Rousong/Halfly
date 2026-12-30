import SwiftUI

private let sharedCategories = ["水费", "电费", "煤气费", "物业费", "网络费", "房租"]
private let personalCategories = ["购物", "餐饮", "交通", "医疗", "娱乐", "其他"]

struct AddExpenseView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var amountText = ""
    @State private var expenseDate = Date()
    @State private var shareEnabled = true
    @State private var category = sharedCategories[0]
    @State private var payerName = ""
    @State private var memo = ""
    @State private var alertMessage: String?

    private var currentLedger: Ledger? {
        store.currentLedger
    }

    private var isShared: Bool {
        shareEnabled && currentLedger?.participantCount != 1
    }

    private var categories: [String] {
        isShared ? sharedCategories : personalCategories
    }

    var body: some View {
        NavigationStack {
            Group {
                if let currentLedger {
                    Form {
                        Section("当前账本") {
                            Text(currentLedger.name)
                            Text("\(currentLedger.kind.rawValue) · \(currentLedger.participantCount) 人")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Section("支出") {
                            TextField("金额（元）", text: $amountText)
                                .keyboardType(.decimalPad)

                            DatePicker("日期", selection: $expenseDate, displayedComponents: .date)

                            if currentLedger.participantCount > 1 {
                                Toggle("AA 平摊", isOn: $shareEnabled)
                            }

                            Picker("类别", selection: $category) {
                                ForEach(categories, id: \.self) { item in
                                    Text(item).tag(item)
                                }
                            }

                            Picker("支付者", selection: $payerName) {
                                ForEach(currentLedger.participantNames, id: \.self) { item in
                                    Text(item).tag(item)
                                }
                            }
                            .pickerStyle(.navigationLink)

                            TextField("备注（可选）", text: $memo)
                        }

                        Section {
                            Button {
                                addExpense()
                            } label: {
                                Label("添加支出", systemImage: "plus")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                } else {
                    ContentUnavailableView("请先创建账本", systemImage: "books.vertical")
                }
            }
            .navigationTitle(currentLedger?.name ?? "记录一笔支出")
            .alert("无法添加", isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )) {
                Button("好", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
            .onChange(of: isShared, initial: true) { _, _ in
                if !categories.contains(category) { category = categories[0] }
            }
            .onAppear(perform: syncPayerSelection)
            .onChange(of: store.selectedLedgerID) { _, _ in
                syncPayerSelection()
            }
        }
    }

    private func addExpense() {
        guard let amount = parseAmount(), amount > 0 else {
            alertMessage = "请输入大于 0 的金额"
            return
        }

        guard !payerName.isEmpty else {
            alertMessage = "请选择支付者"
            return
        }

        store.addExpense(
            amount: amount,
            category: category,
            memo: memo,
            expenseDate: expenseDate,
            payerName: payerName,
            isShared: isShared
        )
        amountText = ""
        memo = ""
        expenseDate = Date()
    }

    private func parseAmount() -> Double? {
        let normalized = amountText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    private func syncPayerSelection() {
        guard let currentLedger else {
            payerName = ""
            return
        }

        if !currentLedger.participantNames.contains(payerName) {
            payerName = currentLedger.participantNames.first ?? ""
        }
    }
}
