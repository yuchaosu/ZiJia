import ZiJiaKit
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var status: String?

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Form {
                Section {
                    TextField("http://mac-mini 的 IP:8787", text: $model.serverURL)
                        .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("令牌", text: $model.token)
                    Button("测试连接") {
                        Task {
                            await model.refreshAll()
                            status = model.lastError ?? "已连接：\(model.me?.name ?? "")"
                        }
                    }
                    .disabled(!model.isConfigured)
                    if let status { Text(status).font(.caption).foregroundStyle(.secondary) }
                } header: {
                    Text("服务器")
                } footer: {
                    Text("令牌由管理员在 Mac mini 上创建成员时生成，见仓库 README。")
                }

                if let me = model.me {
                    Section("我") {
                        LabeledContent("名字", value: me.name)
                        LabeledContent("角色", value: me.roles.map { $0 == .chef ? "主厨" : "食客" }.sorted().joined(separator: "、"))
                    }
                    Section("家庭成员") {
                        ForEach(model.members) { m in
                            LabeledContent(m.name, value: m.isChef ? "主厨" : "食客")
                        }
                    }
                }
                if let e = model.lastError {
                    Section("最近错误") { Text(e).font(.caption).foregroundStyle(.red) }
                }
            }
            .navigationTitle("设置")
        }
    }
}
