import SwiftUI

struct CategoryBadge: View {
    @Environment(\.theme) private var theme
    let category: Category
    var selected = false

    private var style: (String, Color) {
        switch category {
        case .food: ("fork.knife", .orange)
        case .ride: ("car.fill", .blue)
        case .stay: ("bed.double.fill", .indigo)
        case .shopping: ("bag.fill", .pink)
        case .daily: ("basket.fill", .teal)
        case .fun: ("ticket.fill", .purple)
        case .rent: ("house.fill", .green)
        case .other: ("ellipsis", .gray)
        }
    }

    var body: some View {
        Image(systemName: style.0).font(.headline)
            .foregroundStyle(selected ? .white : style.1)
            .frame(width: 44, height: 44)
            .background(selected ? theme.fill : style.1.opacity(0.13), in: Circle())
    }
}
