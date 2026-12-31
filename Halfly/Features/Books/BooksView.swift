import SwiftUI

struct BooksView: View {
    @Environment(\.theme) private var theme
    @Environment(Library.self) private var library
    @State private var path = [UUID]()
    @State private var settings = false
    @State private var mintIcon = UIApplication.shared.alternateIconName == "MintIcon"
    @State private var creating: Book?

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 10) {
                        Image(mintIcon ? "MintSmile" : "Smile")
                            .resizable().accessibilityHidden(true).frame(width: 37, height: 37)
                            .clipShape(RoundedRectangle(cornerRadius: 11))
                        Text("Halfly").font(.system(size: 26, weight: .heavy, design: .rounded))
                        Spacer()
                        Button { settings = true } label: {
                            Image(systemName: "gearshape").font(.title2.weight(.medium))
                                .frame(width: 44, height: 44)
                                .background(Color(.secondarySystemGroupedBackground), in: Circle())
                        }.accessibilityLabel("设置")
                        if !library.books.isEmpty {
                            Menu {
                                ForEach(Kind.allCases, id: \.self) { kind in
                                    Button(kind.rawValue + "账本") { create(kind) }
                                }
                            } label: {
                                Image(systemName: "plus").font(.title3.bold()).foregroundStyle(.white)
                                    .frame(width: 44, height: 44).background(theme.fill, in: Circle())
                            }.accessibilityLabel("新建账本")
                        }
                    }.padding(.bottom, 16)
                    if library.loadFailed {
                        ContentUnavailableView {
                            Label("账本读取失败", systemImage: "externaldrive.badge.exclamationmark")
                        } description: { Text("原文件已保留，请稍后重试。") }
                        actions: { Button("重试") { library.reload() } }
                    } else if library.books.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("一起记，轻松分").font(.largeTitle.bold())
                            Text("选一个场景，创建第一本账").foregroundStyle(.secondary)
                        }.padding(.bottom, 6)
                        ForEach(Kind.allCases, id: \.self) { kind in
                            Button { create(kind) } label: {
                                Cover(cover: kind.defaultCover) {
                                    Text(kind.rawValue + "账本").font(.title.bold())
                                    Text(kind == .home ? "房租、买菜和日常" : "车票、住宿和聚餐").font(.subheadline)
                                    Label("创建", systemImage: "plus").font(.subheadline.bold())
                                        .padding(.horizontal, 15).padding(.vertical, 8)
                                        .foregroundStyle(.white).background(Color.ink, in: Capsule())
                                        .padding(.top, 6)
                                }
                            }.buttonStyle(.plain)
                        }
                        Label("账本仅保存在这台设备上", systemImage: "lock")
                            .font(.footnote).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity).padding(.top, 6)
                    } else {
                        Text("我的账本").font(.largeTitle.bold())
                        ForEach(library.books) { book in
                            NavigationLink(value: book.id) {
                                Cover(cover: book.displayCover) {
                                    Text("\(book.kind.rawValue) · \(book.people.count) 人").font(.subheadline)
                                    Text(book.name).font(.title2.bold())
                                    Text(money(book.total)).font(.system(.title, design: .rounded).bold())
                                    Text(book.suggestions.isEmpty ? "无待结算" : "\(book.suggestions.count) 笔待结算")
                                        .font(.caption.bold()).padding(.horizontal, 11).padding(.vertical, 6)
                                        .background(.white.opacity(0.8), in: Capsule())
                                }
                            }.buttonStyle(.plain)
                        }
                    }
                }.padding(20).foregroundStyle(.primary)
            }
            .background(Color.paper)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $settings) { SettingsView(mintIcon: $mintIcon) }
            .navigationDestination(for: UUID.self) { id in
                if let book = library.books.first(where: { $0.id == id }) {
                    BookView(book: book)
                }
            }
            .sheet(item: $creating) { book in
                BookEditor(book: book, isNew: true) { path.append(book.id) }
            }
        }
    }

    private func create(_ kind: Kind) {
        creating = Book(kind: kind, name: kind == .home ? "我们家" : "", people: kind == .home ? ["我",""] : ["我","",""])
    }
}
