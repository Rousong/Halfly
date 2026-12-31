import SwiftUI
import UniformTypeIdentifiers

extension Backup: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self = try Self.read(data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        try FileWrapper(regularFileWithContents: JSONEncoder().encode(self))
    }
}

struct BackupSection: View {
    @Environment(Library.self) private var library
    @AppStorage("lastBackup") private var lastBackup = 0.0
    @State private var exporting = false
    @State private var importing = false
    @State private var pending: Backup?
    @State private var message: String?

    private var replacing: Bool { library.loadFailed || !library.books.isEmpty }

    var body: some View {
        Section {
            Button { exporting = true } label: {
                HStack {
                    SettingsLabel("备份账本", "square.and.arrow.up.fill", .blue)
                    Spacer()
                    if lastBackup > 0 {
                        Text(Date(timeIntervalSince1970: lastBackup), format: .dateTime.month().day().hour().minute())
                            .font(.subheadline).foregroundStyle(Color.secondary)
                    } else {
                        Text("尚未备份").font(.subheadline).foregroundStyle(Color.secondary)
                    }
                }
            }.disabled(library.books.isEmpty || library.loadFailed)
            Button { importing = true } label: {
                SettingsLabel("从备份恢复", "arrow.counterclockwise", .teal)
            }
        } header: {
            Text("数据管理")
        } footer: {
            Text("备份包含所有账本和自选封面照片，文件未加密，请妥善保管。")
        }
        .listRowInsets(SettingsView.insets)
        .fileExporter(isPresented: $exporting, document: Backup(books: library.books),
                      contentType: .json, defaultFilename: "合记备份-" + Date().formatted(.iso8601.year().month().day())) { result in
            switch result {
            case .success:
                lastBackup = Date().timeIntervalSince1970
                message = "备份已保存。"
            case .failure: message = "备份未能保存，请检查文件位置和剩余空间。"
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                pending = try Backup.read(Data(contentsOf: url))
            } catch {
                message = "无法读取此备份。请选择完整的合记备份文件，当前账本未更改。"
            }
        }
        .alert(replacing ? "替换当前全部账本？" : "恢复账本？", isPresented: Binding(
            get: { pending != nil }, set: { if !$0 { pending = nil } }
        ), presenting: pending) { backup in
            Button(replacing ? "替换并恢复" : "恢复", role: replacing ? .destructive : nil) {
                if library.restore(backup) {
                    lastBackup = backup.createdAt.timeIntervalSince1970
                    message = "已恢复 \(backup.books.count) 本账本。"
                }
            }
            Button("取消", role: .cancel) {}
        } message: { backup in
            let date = backup.createdAt.formatted(.dateTime.year().month().day().hour().minute().locale(Locale(identifier: "zh_CN")))
            let count = backup.books.reduce(0) { $0 + $1.expenses.count }
            let warning = library.loadFailed
                ? "当前账本读取失败。恢复将覆盖原文件，无法撤销。"
                : "当前 \(library.books.count) 本账本将被覆盖，无法撤销。建议先备份当前数据。"
            Text("\(date) 的备份含 \(backup.books.count) 本账本、\(count) 笔支出。\(replacing ? warning : "")")
        }
        .alert("账本备份", isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } }
        )) { Button("好", role: .cancel) {} } message: { Text(message ?? "") }
        .storageAlert(library)
    }
}
