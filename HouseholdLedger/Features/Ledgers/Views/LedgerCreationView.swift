import SwiftUI

struct LedgerCreationView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: LedgerStore

    @State private var name = ""
    @State private var kind: LedgerKind = .household
    @State private var participantCount = 2
    @State private var members = LedgerKind.household.defaultParticipantNames(count: 2).map { LedgerMember(name: $0) }
    @State private var editingIndex: Int?
    @State private var errorMessage: String?

    private var defaultNames: [String] {
        kind.defaultParticipantNames(count: participantCount)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("账本信息") {
                    TextField("账本名称", text: $name, prompt: Text(kind.defaultLedgerName))
                    Picker("性质", selection: $kind) {
                        ForEach(LedgerKind.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    Stepper("账本人数  \(participantCount) 人", value: $participantCount, in: 1...12)
                }

                Section {
                    ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                        HStack(spacing: 14) {
                            Button {
                                editingIndex = index
                            } label: {
                                MemberAvatarView(avatar: member.avatar)
                                    .frame(width: 54, height: 54)
                                    .overlay(alignment: .bottomTrailing) {
                                        Image(systemName: "pencil.circle.fill")
                                            .symbolRenderingMode(.palette)
                                            .foregroundStyle(.white, Color.accentColor)
                                            .background(.background, in: Circle())
                                    }
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("设置成员 \(index + 1) 形象")
                            TextField("成员 \(index + 1) 名称", text: $members[index].name)
                        }
                    }
                } header: {
                    Text("成员")
                } footer: {
                    Text("点击头像设置形象，点击名称修改昵称。")
                }

                Section {
                    Button(action: createLedger) {
                        Label("创建账本", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .navigationTitle("新建账本")
            .navigationDestination(item: $editingIndex) { index in
                MemberAvatarEditor(name: members[index].name.isEmpty ? defaultNames[index] : members[index].name,
                                   avatar: $members[index].avatar)
            }
            .onChange(of: defaultNames) { oldNames, newNames in
                members = newNames.enumerated().map { index, name in
                    guard members.indices.contains(index) else { return LedgerMember(name: name) }
                    var member = members[index]
                    if member.name == oldNames[index] { member.name = name }
                    return member
                }
            }
            .toolbar {
                if !store.ledgers.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("取消") { dismiss() }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("创建", action: createLedger)
                }
            }
            .alert("无法创建账本", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("好", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func createLedger() {
        do {
            try store.createLedger(name: name, kind: kind, members: members)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
