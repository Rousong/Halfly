import Foundation

struct LedgerMember: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var avatar = MemberAvatar.random()
}

struct MemberAvatar: Codable, Equatable {
    enum HairStyle: String, CaseIterable, Codable {
        case short = "短发", bob = "齐刘海", curl = "卷发", bun = "丸子头", wave = "侧分"
    }

    enum Eyes: String, CaseIterable, Codable {
        case smile = "笑眼", round = "圆眼", wink = "眨眼", calm = "平眼"
    }

    enum Nose: String, CaseIterable, Codable {
        case dot = "点鼻", curve = "弯鼻", bridge = "挺鼻"
    }

    enum Mouth: String, CaseIterable, Codable {
        case smile = "笑嘴", soft = "柔嘴", flat = "平嘴"
    }

    typealias Swatch = (rgb: Int, name: String)
    static let hairColors: [Swatch] = [
        (0x25322F, "墨黑"), (0x6B3F2A, "栗棕"), (0x263D5A, "蓝黑"), (0x4F2D43, "紫棕"), (0x4A4038, "深褐")
    ]
    static let outfits: [Swatch] = [
        (0x2F7F73, "青绿"), (0xC98937, "焦糖"), (0x627FA3, "蓝灰"), (0xC8678B, "玫粉"), (0x6E7672, "雾灰")
    ]
    static let backgrounds: [Swatch] = [
        (0xDCEFE9, "薄荷"), (0xF5E4CC, "暖杏"), (0xE2EAF3, "雾蓝"), (0xF2DEEA, "莓粉"), (0xE8ECE9, "雾灰")
    ]
    static let skins: [Swatch] = [
        (0xF2C39E, "浅暖"), (0xEEB88D, "蜜桃"), (0xDCA77F, "小麦"), (0xF1C8AD, "粉调"), (0xC98F6B, "深暖")
    ]

    var hairStyle: HairStyle
    var hairColor: Int
    var outfit: Int
    var background: Int
    var skin: Int
    var eyes: Eyes
    var nose: Nose
    var mouth: Mouth

    static func random() -> Self {
        Self(
            hairStyle: HairStyle.allCases.randomElement()!,
            hairColor: hairColors.randomElement()!.rgb,
            outfit: outfits.randomElement()!.rgb,
            background: backgrounds.randomElement()!.rgb,
            skin: skins.randomElement()!.rgb,
            eyes: Eyes.allCases.randomElement()!,
            nose: Nose.allCases.randomElement()!,
            mouth: Mouth.allCases.randomElement()!
        )
    }
}
