import SwiftUI

extension Color {
    static let brand = Color(red: 0.29, green: 0.23, blue: 0.96)
    static let ink = Color(red: 0.10, green: 0.10, blue: 0.21)
    static let paper = Color(red: 0.967, green: 0.968, blue: 0.988)
}

extension View {
    func panel() -> some View {
        padding(18).background(.white, in: RoundedRectangle(cornerRadius: 22))
    }

    func storageAlert(_ library: Library) -> some View {
        @Bindable var library = library
        return alert("未能保存", isPresented: $library.saveFailed) {
            Button("知道了", role: .cancel) {}
        } message: { Text("请检查设备的剩余空间后再试。") }
    }
}

struct MainButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline)
            .foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 17)
            .background(Color.brand, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct Portrait: View {
    let name: String
    let index: Int
    private let colors: [Color] = [.brand, .orange, .teal, .pink, .blue, .indigo]

    var body: some View {
        Text(String(name.prefix(1))).font(.subheadline.bold())
            .foregroundStyle(Color.ink)
            .frame(width: 36, height: 36)
            .background(colors[index % colors.count].opacity(0.23), in: Circle())
    }
}

struct Cover<Content: View>: View {
    let kind: Kind
    @ViewBuilder var content: Content

    var body: some View {
        Image(kind == .home ? "Home" : "Trip")
            .resizable().aspectRatio(2, contentMode: .fit).accessibilityHidden(true)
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
