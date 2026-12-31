import PhotosUI
import SwiftUI

struct BookEditor: View {
    @Environment(\.theme) private var theme
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State var book: Book
    var isNew = false
    var onSave: () -> Void = {}
    @FocusState private var focused: Int?
    @State private var choosingPhoto = false
    @State private var photo: PhotosPickerItem?
    @State private var photoFailed = false

    private var originalCount: Int {
        library.books.first { $0.id == book.id }?.people.count ?? 0
    }

    private var names: [String] { book.people.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } }
    private var title: String { book.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var duplicate: Bool { Set(names.filter { !$0.isEmpty }).count != names.filter { !$0.isEmpty }.count }

    private var invalid: Bool { title.isEmpty || names.contains("") || duplicate || photo != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("账本名称") {
                    HStack {
                        Image(systemName: book.kind == .home ? "house.fill" : "airplane").foregroundStyle(theme.accent)
                        TextField("例如，大理三日游", text: $book.name).focused($focused, equals: -1)
                    }
                }
                coverSection
                Section {
                    ForEach(book.people.indices, id: \.self) { index in
                        HStack {
                            Portrait(name: names[index].isEmpty ? "\(index+1)" : names[index], index: index)
                            TextField("成员 \(index+1) 的名字", text: $book.people[index])
                                .focused($focused, equals: index)
                            if index >= max(2, originalCount) {
                                Button { book.people.remove(at: index) } label: {
                                    Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
                                }.buttonStyle(.borderless).accessibilityLabel("移除成员")
                            }
                        }
                    }
                    Button {
                        book.people.append("")
                        focused = book.people.count - 1
                    } label: { Label("添加成员", systemImage: "plus.circle.fill") }
                } header: {
                    Text("一起分账的人 · \(book.people.count) 人")
                } footer: {
                    if duplicate { Text("请用不同的名字区分成员").foregroundStyle(.red) }
                    else if !isNew { Text("改名会同步更新历史记录。新增成员不参与过去的支出。") }
                    else { Text("至少填写两位成员。之后每笔支出都能单独选择谁参与。") }
                }
            }
            .photosPicker(isPresented: $choosingPhoto, selection: $photo, matching: .images)
            .task(id: photo) {
                guard let photo else { return }
                let cover = await Self.loadPhoto(photo)
                guard !Task.isCancelled, self.photo == photo else { return }
                self.photo = nil
                if let cover { book.cover = cover }
                else { photoFailed = true }
            }
            .alert("无法读取这张照片", isPresented: $photoFailed) {
                Button("知道了", role: .cancel) {}
            } message: { Text("原封面已保留，请重新选择照片。") }
            .navigationTitle(isNew ? "新建\(book.kind.rawValue)账本" : "管理账本")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "创建" : "保存") {
                        var result = book
                        result.name = title
                        result.people = names
                        if library.save(result) {
                            dismiss()
                            onSave()
                        }
                    }.disabled(invalid).foregroundStyle(invalid ? Color.secondary : theme.accent)
                }
            }
            .storageAlert(library)
        }
    }

    private var coverSection: some View {
        Section("账本封面") {
            VStack(spacing: 14) {
                Cover(cover: book.displayCover) {
                    Text("\(book.kind.rawValue) · \(book.people.count) 人").font(.subheadline)
                    Text(title.isEmpty ? "账本名称" : title).font(.title2.bold())
                    Text(money(book.total)).font(.system(.title, design: .rounded).bold())
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(CoverArt.allCases, id: \.self) { art in
                        let selected = book.displayCover == .art(art)
                        Button {
                            focused = nil
                            photo = nil
                            book.cover = .art(art)
                        } label: {
                            Image(art.rawValue).resizable().aspectRatio(2, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(alignment: .topLeading) {
                                    if selected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.white, theme.fill).padding(4)
                                    }
                                }
                                .overlay {
                                    if selected {
                                        RoundedRectangle(cornerRadius: 10).strokeBorder(theme.fill, lineWidth: 2)
                                    }
                                }
                        }.buttonStyle(.plain).accessibilityLabel(art.title)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }.padding(.vertical, 4)
            Button {
                focused = nil
                choosingPhoto = true
            } label: {
                HStack {
                    Label("从相册选择", systemImage: "photo.on.rectangle")
                    Spacer()
                    if photo != nil { ProgressView() }
                    else if case .photo = book.displayCover { Image(systemName: "checkmark") }
                }
            }.disabled(photo != nil)
        }
    }

    nonisolated private static func loadPhoto(_ item: PhotosPickerItem) async -> BookCover? {
        guard let data = try? await item.loadTransferable(type: Data.self), !Task.isCancelled else { return nil }
        return BookCover.fromPhoto(data)
    }
}
