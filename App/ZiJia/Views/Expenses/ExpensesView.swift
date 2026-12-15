import ZiJiaKit
import SwiftUI

struct ExpensesView: View {
    @Environment(AppModel.self) private var model
    @State private var adding = false

    /// 按月分组
    private var months: [(key: String, items: [Expense])] {
        let f = Date.FormatStyle().year().month()
        let groups = Dictionary(grouping: model.expenses) { $0.spentAt.formatted(f) }
        return groups.map { ($0.key, $0.value.sorted { $0.spentAt > $1.spentAt }) }
            .sorted { ($0.items.first?.spentAt ?? .distantPast) > ($1.items.first?.spentAt ?? .distantPast) }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(months, id: \.key) { m in
                    Section {
                        ForEach(m.items) { ExpenseRow(expense: $0) }
                            .onDelete { idx in
                                for i in idx { Task { await model.deleteExpense(m.items[i]) } }
                            }
                    } header: {
                        HStack {
                            Text(m.key)
                            Spacer()
                            // TODO: 多币种分别合计
                            Text(m.items.reduce(Decimal(0)) { $0 + $1.amount }, format: .number.precision(.fractionLength(2)))
                        }
                    }
                }
            }
            .overlay {
                if model.expenses.isEmpty { ContentUnavailableView("还没有记录", systemImage: "yensign.circle") }
            }
            .navigationTitle("花销")
            .toolbar {
                Button { adding = true } label: { Image(systemName: "plus") }.disabled(!model.isConfigured)
            }
            .sheet(isPresented: $adding) { AddExpenseView() }
            .refreshable { await model.refreshAll() }
        }
    }
}

struct ExpenseRow: View {
    @Environment(AppModel.self) private var model
    let expense: Expense

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(expense.note.isEmpty ? expense.category.label : expense.note)
                Text("\(expense.category.label) · \(model.name(of: expense.payerID)) · \(expense.spentAt.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(expense.amount, format: .currency(code: expense.currency))
        }
    }
}

struct AddExpenseView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var amount: Decimal?
    @State private var currency = "CNY"
    @State private var category = ExpenseCategory.groceries
    @State private var note = ""
    @State private var spentAt = Date.now

    var body: some View {
        NavigationStack {
            Form {
                HStack {
                    TextField("金额", value: $amount, format: .number).keyboardType(.decimalPad).font(.title2)
                    Picker("", selection: $currency) {
                        ForEach(["CNY", "USD"], id: \.self) { Text($0) }
                    }.labelsHidden()
                }
                Picker("分类", selection: $category) {
                    ForEach(ExpenseCategory.allCases, id: \.self) { Text($0.label) }
                }
                TextField("备注", text: $note)
                DatePicker("日期", selection: $spentAt, displayedComponents: .date)
            }
            .navigationTitle("记一笔")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        guard let amount else { return }
                        Task {
                            let ok = await model.addExpense(ExpenseInput(
                                amount: amount, currency: currency, category: category, note: note, spentAt: spentAt))
                            if ok { dismiss() }
                        }
                    }
                    .disabled((amount ?? 0) <= 0)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
