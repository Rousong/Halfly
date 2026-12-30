import SwiftUI

struct CategoryBadge: View {
    @Environment(\.theme) private var theme
    let category: Category
    var selected = false

    private var style: (String, Color) {
        switch category.icon {
        case .food: ("fork.knife", .orange)
        case .ride: ("car.fill", .blue)
        case .stay: ("bed.double.fill", .indigo)
        case .shopping: ("bag.fill", .pink)
        case .daily: ("basket.fill", .teal)
        case .fun: ("ticket.fill", .purple)
        case .rent: ("house.fill", .green)
        case .other: ("ellipsis", .gray)
        case .power: ("bolt.fill", .orange)
        case .wifi: ("wifi", .blue)
        case .gas: ("flame.fill", .red)
        case .insurance: ("checkmark.shield.fill", .teal)
        case .water: ("drop.fill", .cyan)
        case .phone: ("phone.fill", .green)
        case .health: ("cross.case.fill", .pink)
        case .pet: ("pawprint.fill", .brown)
        case .plane: ("airplane", .blue)
        case .train: ("tram.fill", .teal)
        case .sights: ("mountain.2.fill", .green)
        case .photo: ("camera.fill", .indigo)
        case .coffee: ("cup.and.saucer.fill", .brown)
        case .study: ("book.fill", .indigo)
        case .gift: ("gift.fill", .pink)
        case .tag: ("tag.fill", .purple)
        }
    }

    var body: some View {
        Image(systemName: style.0).font(.headline)
            .foregroundStyle(selected ? .white : style.1)
            .frame(width: 44, height: 44)
            .background(selected ? theme.fill : style.1.opacity(0.13), in: Circle())
            .accessibilityHidden(true)
    }
}
