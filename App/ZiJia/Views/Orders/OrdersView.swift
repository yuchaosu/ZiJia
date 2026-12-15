import ZiJiaKit
import SwiftUI

struct OrdersView: View {
    @Environment(AppModel.self) private var model
    @State private var tab = Side.incoming

    enum Side: String, CaseIterable { case incoming = "我要做的", outgoing = "我点的" }

    private var shown: [Order] {
        guard let me = model.me else { return [] }
        return model.orders.filter { tab == .incoming ? $0.assigneeID == me.id : $0.requesterID == me.id }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("", selection: $tab) {
                    ForEach(Side.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)

                let open = shown.filter(\.status.isOpen)
                let closed = shown.filter { !$0.status.isOpen }
                Section("进行中") {
                    if open.isEmpty { Text("暂无").foregroundStyle(.secondary) }
                    ForEach(open) { OrderRow(order: $0, side: tab) }
                }
                if !closed.isEmpty {
                    Section("历史") { ForEach(closed) { OrderRow(order: $0, side: tab) } }
                }
            }
            .navigationTitle("点菜")
            .refreshable { await model.refreshAll() }
        }
    }
}

struct OrderRow: View {
    @Environment(AppModel.self) private var model
    let order: Order
    let side: OrdersView.Side

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(order.recipeName).font(.headline)
                Spacer()
                Text(order.status.label).font(.caption).padding(.horizontal, 8).padding(.vertical, 2)
                    .background(order.status.isOpen ? Color.orange.opacity(0.2) : Color.secondary.opacity(0.15),
                                in: Capsule())
            }
            Text(side == .incoming ? "\(model.name(of: order.requesterID)) 想吃" : "发给 \(model.name(of: order.assigneeID))")
                .font(.subheadline).foregroundStyle(.secondary)
            if let t = order.wantedAt {
                Text("想在 \(t.formatted(date: .abbreviated, time: .shortened))").font(.caption)
            }
            if !order.note.isEmpty { Text(order.note).font(.caption).foregroundStyle(.secondary) }

            HStack {
                if side == .incoming {
                    ForEach(order.status.chefTransitions, id: \.self) { s in
                        Button(s.actionLabel) { Task { await model.setStatus(order, s) } }
                            .buttonStyle(.bordered).tint(s == .rejected ? .red : .accentColor)
                    }
                } else if order.status.isOpen {
                    Button("取消", role: .destructive) { Task { await model.setStatus(order, .cancelled) } }
                        .buttonStyle(.bordered)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

extension OrderStatus {
    var label: String {
        switch self {
        case .pending: "待接单"
        case .accepted: "已接单"
        case .cooking: "在做了"
        case .done: "做好了"
        case .rejected: "做不了"
        case .cancelled: "已取消"
        }
    }

    var actionLabel: String {
        switch self {
        case .accepted: "接单"
        case .cooking: "开做"
        case .done: "做好了"
        case .rejected: "拒绝"
        default: label
        }
    }
}
