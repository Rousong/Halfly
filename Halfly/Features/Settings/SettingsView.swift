import SwiftUI

struct SettingsView: View {
    @Environment(Library.self) private var library
    @Environment(AppLock.self) private var lock
    @AppStorage("appearance") private var appearance = Appearance.system
    @AppStorage("theme") private var theme = Theme.iris
    @Binding var mintIcon: Bool
    @State private var iconBusy = false
    @State private var notice: String?

    static let insets = EdgeInsets(top: 7, leading: 16, bottom: 7, trailing: 16)

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    var body: some View {
        List {
            banner
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)

            BackupSection()

            Section("隐私与安全") {
                Toggle(isOn: Binding(get: { lock.enabled }, set: { value in
                    Task {
                        await lock.setEnabled(value)
                        notice = lock.problem
                        lock.problem = nil
                    }
                })) {
                    SettingsLabel("应用锁", "faceid", .green, detail: "面容 ID 或触控 ID")
                }.disabled(lock.busy).tint(theme.fill)
            }.listRowInsets(Self.insets)

            Section("外观") {
                Picker(selection: $appearance) {
                    ForEach(Appearance.allCases, id: \.self) { style in
                        Text(style.rawValue).tag(style)
                    }
                } label: { SettingsLabel("显示模式", "circle.lefthalf.filled", .indigo) }
                .tint(theme.accent)
                .id(theme)
                HStack {
                    SettingsLabel("主题色", "paintpalette.fill", .orange)
                    Spacer()
                    ForEach(Theme.allCases, id: \.self) { color in
                        Button { theme = color } label: {
                            Circle().fill(color.fill).frame(width: 28, height: 28)
                                .overlay {
                                    if theme == color {
                                        Image(systemName: "checkmark").font(.footnote.bold()).foregroundStyle(.white)
                                    }
                                }.frame(width: 34, height: 44).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityLabel(color.rawValue)
                            .accessibilityAddTraits(theme == color ? .isSelected : [])
                    }
                }
                if UIApplication.shared.supportsAlternateIcons {
                    HStack {
                        SettingsLabel("应用图标", "app.fill", .pink)
                        Spacer()
                        iconButton(mint: false)
                        iconButton(mint: true)
                    }.disabled(iconBusy)
                }
            }.listRowInsets(Self.insets)
            Section {
                NavigationLink {
                    about
                } label: {
                    HStack {
                        SettingsLabel("关于合记", "info.circle.fill", .gray)
                        Spacer()
                        Text("v\(version)").foregroundStyle(.secondary)
                    }
                }
            }.listRowInsets(Self.insets)
        }
        .listSectionSpacing(18)
        .contentMargins(.top, 14, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Color.paper)
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .alert("设置未更改", isPresented: Binding(
            get: { notice != nil }, set: { if !$0 { notice = nil } }
        )) { Button("知道了", role: .cancel) {} } message: { Text(notice ?? "") }
    }

    private var banner: some View {
        HStack(spacing: 15) {
            Image(mintIcon ? "MintSmile" : "Smile").resizable().frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).stroke(.white.opacity(0.35)))
                .shadow(color: .black.opacity(0.12), radius: 6, y: 4)
            VStack(alignment: .leading, spacing: 6) {
                Text("合记  Halfly").font(.system(.title2, design: .rounded).bold())
                let count = library.books.reduce(0) { $0 + $1.expenses.count }
                Text("\(library.books.count) 本账本  ·  \(count) 笔支出").font(.subheadline).opacity(0.92)
            }
            Spacer()
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(theme.fill.gradient)
        .overlay(alignment: .trailing) {
            ZStack {
                Circle().stroke(.white.opacity(0.12), lineWidth: 18).frame(width: 126, height: 126)
                Circle().stroke(.white.opacity(0.09), lineWidth: 15).frame(width: 180, height: 180)
                Image(systemName: "sparkle").font(.title).foregroundStyle(.white.opacity(0.8)).offset(x: -38, y: -25)
            }.offset(x: 62, y: 25).accessibilityHidden(true)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func iconButton(mint: Bool) -> some View {
        Button {
            guard mint != mintIcon else { return }
            iconBusy = true
            Task {
                defer { iconBusy = false }
                do {
                    try await UIApplication.shared.setAlternateIconName(mint ? "MintIcon" : nil)
                    mintIcon = mint
                } catch { notice = "暂时无法切换图标，请稍后重试。" }
            }
        } label: {
            Image(mint ? "MintSmile" : "Smile").resizable().frame(width: 32, height: 32)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .padding(3)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(mintIcon == mint ? theme.accent : .clear, lineWidth: 2))
                .frame(width: 44, height: 44)
        }.buttonStyle(.plain).accessibilityLabel(mint ? "薄荷绿图标" : "经典紫图标")
            .accessibilityAddTraits(mintIcon == mint ? .isSelected : [])
    }

    private var about: some View {
        List {
            VStack(spacing: 10) {
                Image(mintIcon ? "MintSmile" : "Smile").resizable().frame(width: 84, height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                Text("合记 Halfly").font(.title2.bold())
                Text("版本 \(version)").foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity).padding().listRowBackground(Color.clear)
            Section("一起记，轻松分") {
                Text("记录家庭和旅行开销，按实际参与人分摊费用。转账只作记录，合记不会发起收付款。")
            }
            Section("数据与隐私") {
                Text("账本保存在这台设备上。更换手机或卸载前，请先导出备份。应用锁不保护已导出的文件。")
            }
        }
        .navigationTitle("关于合记")
    }
}

struct SettingsLabel: View {
    let title: String
    let symbol: String
    let color: Color
    let detail: String?

    init(_ title: String, _ symbol: String, _ color: Color, detail: String? = nil) {
        self.title = title
        self.symbol = symbol
        self.color = color
        self.detail = detail
    }

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).foregroundStyle(Color.primary)
                if let detail { Text(detail).font(.caption).foregroundStyle(Color.secondary) }
            }
        } icon: {
            Image(systemName: symbol).font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white).frame(width: 30, height: 30)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 8))
        }.frame(minHeight: 38)
    }
}
