import SwiftUI

enum Appearance: String, CaseIterable {
    case system = "跟随系统", light = "浅色", dark = "深色"

    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum Theme: String, CaseIterable {
    case iris = "鸢尾紫", ocean = "海洋蓝", mint = "薄荷绿", berry = "莓果红"

    var fill: Color {
        switch self {
        case .iris: Color(red: 0.29, green: 0.23, blue: 0.96)
        case .ocean: Color(red: 0.04, green: 0.4, blue: 0.82)
        case .mint: Color(red: 0, green: 0.50, blue: 0.42)
        case .berry: Color(red: 0.79, green: 0.16, blue: 0.37)
        }
    }

    var accent: Color {
        let light = UIColor(fill)
        let dark: UIColor
        switch self {
        case .iris: dark = UIColor(red: 0.66, green: 0.61, blue: 1, alpha: 1)
        case .ocean: dark = .systemCyan
        case .mint: dark = .systemMint
        case .berry: dark = UIColor(red: 1, green: 0.50, blue: 0.64, alpha: 1)
        }
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

extension EnvironmentValues {
    @Entry var theme: Theme = .iris
}
