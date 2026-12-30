import SwiftUI

struct CategoryManager: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    let book: Book
    @State var categories: [Category]
    @State var selection: Category
    let onSave: (Category) -> Void
    @State private var editing: Category?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 8) {
                        ForEach(Category.suggestions(for: book.kind), id: \.self) { item in
                            suggestion(item)
                        }
                    }.padding(.vertical, 6)
                } header: {
                    Text("\(book.kind.rawValue)常用 · 点按添加")
                }
                Section {
                    Button { editing = Category(.tag, name: "") } label: {
                        Label("新建分类", systemImage: "plus.circle.fill").font(.body.weight(.medium))
                    }.frame(minHeight: 36)
                    ForEach(categories, id: \.self) { item in
                        Button { editing = item } label: {
                            HStack(spacing: 12) {
                                CategoryBadge(category: item)
                                Text(item.name)
                                Spacer()
                                Image(systemName: "pencil").foregroundStyle(.secondary)
                            }.contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityLabel("编辑\(item.name)")
                    }
                    .onMove { categories.move(fromOffsets: $0, toOffset: $1) }
                } header: {
                    Text("\(book.name) · \(categories.count) 个分类")
                } footer: {
                    Text("分类只用于这本账。点按编辑，拖动右侧把手排序。历史支出保留原分类。")
                }
            }
            .environment(\.editMode, .constant(.active))
            .listSectionSpacing(16)
            .contentMargins(.top, 14, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .background(Color.paper)
            .navigationTitle("管理分类")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save) }
            }
            .navigationDestination(item: $editing) { item in
                CategoryEditor(others: categories.filter { $0 != item }, isNew: item.name.isEmpty,
                               name: item.name, icon: item.icon) { replacement in
                    if let index = categories.firstIndex(of: item) {
                        if let replacement { categories[index] = replacement }
                        else { categories.remove(at: index) }
                        if selection == item { selection = replacement ?? categories[0] }
                    } else if let replacement {
                        add(replacement)
                    }
                }
            }
            .storageAlert(library)
        }
    }

    private func suggestion(_ item: Category) -> some View {
        let added = categories.contains { $0.name == item.name }
        return Button { add(item) } label: {
            VStack(spacing: 6) {
                CategoryBadge(category: item)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: added ? "checkmark.circle.fill" : "plus.circle.fill")
                            .font(.subheadline.bold()).foregroundStyle(.white, added ? Color.green : theme.fill)
                            .background(.white, in: Circle()).offset(x: 3, y: 2)
                    }
                Text(item.name).font(.caption.bold())
            }.frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel((added ? "已添加" : "添加") + item.name)
        .disabled(added)
    }

    private func add(_ item: Category) {
        categories.append(item)
        selection = item
    }

    private func save() {
        guard var current = library.books.first(where: { $0.id == book.id }),
              current.setCategories(categories), library.save(current) else { return }
        onSave(selection)
        dismiss()
    }
}

private struct CategoryEditor: View {
    @Environment(\.dismiss) private var dismiss
    let others: [Category]
    let isNew: Bool
    @State var name: String
    @State var icon: CategoryIcon
    let onDone: (Category?) -> Void

    var body: some View {
        let item = Category(icon, name: name)
        let valid = Category.valid(others + [item])
        Form {
            Section {
                HStack(spacing: 12) {
                    CategoryBadge(category: item)
                    TextField("分类名称，如物业费", text: $name)
                        .accessibilityLabel("分类名称")
                }
            } footer: {
                if !valid && !item.name.isEmpty { Text("这本账里已有同名分类").foregroundStyle(.red) }
            }
            Section("选择图标") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 14) {
                    ForEach(CategoryIcon.allCases, id: \.self) { choice in
                        Button { icon = choice } label: {
                            CategoryBadge(category: Category(choice), selected: icon == choice)
                        }.buttonStyle(.plain).accessibilityLabel(choice.rawValue)
                            .accessibilityAddTraits(icon == choice ? .isSelected : [])
                    }
                }.padding(.vertical, 10)
            }
            if !isNew {
                Section {
                    Button("移除分类", role: .destructive) {
                        onDone(nil)
                        dismiss()
                    }.disabled(others.isEmpty)
                } footer: {
                    Text(others.isEmpty ? "至少保留一个分类。" : "改名或移除分类不会改变历史支出。")
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(isNew ? "新建分类" : "编辑分类")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("完成") {
                    onDone(item)
                    dismiss()
                }.disabled(!valid)
            }
        }
    }
}
