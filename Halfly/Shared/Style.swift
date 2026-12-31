import SwiftUI

extension Color {
    static let ink = Color(red: 0.10, green: 0.10, blue: 0.21)
    static let paper = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? .systemGroupedBackground :
            UIColor(red: 0.967, green: 0.968, blue: 0.988, alpha: 1)
    })
}

extension View {
    func panel() -> some View {
        padding(18).background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    func storageAlert(_ library: Library) -> some View {
        @Bindable var library = library
        return alert("未能保存", isPresented: $library.saveFailed) {
            Button("知道了", role: .cancel) {}
        } message: { Text("请检查设备的剩余空间后再试。") }
    }
}

struct MainButton: ButtonStyle {
    @Environment(\.theme) private var theme
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline)
            .foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 17)
            .background(theme.fill, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct Portrait: View {
    let name: String
    let index: Int
    private let colors: [Color] = [Theme.iris.fill, .orange, .teal, .pink, .blue, .indigo]

    var body: some View {
        Text(String(name.prefix(1))).font(.subheadline.bold())
            .foregroundStyle(Color.ink)
            .frame(width: 36, height: 36)
            .background(colors[index % colors.count].opacity(0.23), in: Circle())
            .background(.white, in: Circle())
    }
}

struct Cover<Content: View>: View {
    let cover: BookCover
    @ViewBuilder var content: Content

    @ViewBuilder private var background: some View {
        switch cover {
        case .art(let art):
            Image(art.rawValue).resizable()
        case .photo(let data):
            Color.white.overlay(alignment: .trailing) {
                if let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFit()
                        .mask(LinearGradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black.opacity(0.18), location: 0.26),
                            .init(color: .black, location: 0.55)
                        ], startPoint: .leading, endPoint: .trailing))
                }
            }
        }
    }

    var body: some View {
        background.aspectRatio(2, contentMode: .fit).accessibilityHidden(true)
            .overlay(alignment: .leading) {
                VStack(alignment: .leading, spacing: 9) { content }
                    .lineLimit(1).minimumScaleFactor(0.55)
                    .containerRelativeFrame(.horizontal, count: 100, span: 40, spacing: 0, alignment: .leading)
                    .padding(.leading, 21)
            }
            .foregroundStyle(Color.ink)
            .clipShape(RoundedRectangle(cornerRadius: 26))
    }
}

struct Heading: View {
    let title: String
    var body: some View {
        Text(title).font(.title3.bold()).frame(maxWidth: .infinity, alignment: .leading)
    }
}
