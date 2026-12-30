import Foundation

enum CategoryIcon: String, CaseIterable, Codable {
    case food = "餐饮", ride = "交通", stay = "住宿", shopping = "购物"
    case daily = "日用", fun = "玩乐", rent = "居家", other = "其他"
    case power = "电费", wifi = "网费", gas = "瓦斯", insurance = "保险"
    case water = "水费", phone = "话费", health = "医疗", pet = "宠物"
    case plane = "机票", train = "火车", sights = "景点", photo = "摄影"
    case coffee = "咖啡", study = "教育", gift = "礼物", tag = "标签"
}

// 支出保存记账时的名称和图标。改动账本的可选分类不会改写历史记录。
struct Category: Codable, Hashable {
    let name: String
    let icon: CategoryIcon

    static let defaults: [Category] = [
        Category(.food), Category(.ride), Category(.stay), Category(.shopping),
        Category(.daily), Category(.fun), Category(.rent), Category(.other)
    ]

    static func suggestions(for kind: Kind) -> [Category] {
        switch kind {
        case .home: [Category(.power), Category(.wifi), Category(.gas), Category(.insurance)]
        case .trip: [Category(.plane), Category(.train), Category(.sights), Category(.photo)]
        }
    }

    init(_ icon: CategoryIcon, name: String? = nil) {
        self.icon = icon
        self.name = (name ?? icon.rawValue).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func valid(_ categories: [Category]) -> Bool {
        let names = categories.map { $0.name.lowercased() }
        return !names.isEmpty && !names.contains("") && Set(names).count == names.count
    }

    init(from decoder: Decoder) throws {
        // 旧版 books.json 和备份用单个中文字符串表示分类。
        if let icon = try? decoder.singleValueContainer().decode(CategoryIcon.self) {
            self.init(icon)
        } else {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            try self.init(values.decode(CategoryIcon.self, forKey: .icon),
                          name: values.decode(String.self, forKey: .name))
        }
    }
}
