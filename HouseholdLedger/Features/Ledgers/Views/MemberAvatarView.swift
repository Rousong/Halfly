import SwiftUI

extension Color {
    init(avatarRGB rgb: Int) {
        self.init(
            red: Double((rgb >> 16) & 255) / 255,
            green: Double((rgb >> 8) & 255) / 255,
            blue: Double(rgb & 255) / 255
        )
    }
}

struct MemberAvatarView: View {
    let avatar: MemberAvatar

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 64, y: size.height / 64)
            let hair = Color(avatarRGB: avatar.hairColor)
            let skin = Color(avatarRGB: avatar.skin)
            let ink = Color(avatarRGB: 0x24302D)
            let nose = Color(avatarRGB: 0xAD6B55)

            func oval(_ rect: CGRect, _ color: Color) {
                context.fill(Path(ellipseIn: rect), with: .color(color))
            }

            func stroke(_ path: Path, _ color: Color, width: CGFloat = 1.8) {
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }

            if avatar.hairStyle == .bun {
                oval(CGRect(x: 34, y: 3, width: 17, height: 16), hair)
            }
            let longHair = avatar.hairStyle == .bob || avatar.hairStyle == .wave
            context.fill(Path(roundedRect: CGRect(x: 11, y: 9, width: 42, height: longHair ? 43 : 30),
                              cornerRadius: longHair ? 16 : 15), with: .color(hair))
            oval(CGRect(x: 10, y: 49, width: 44, height: 34), Color(avatarRGB: avatar.outfit))
            oval(CGRect(x: 26, y: 42, width: 12, height: 14), skin)
            for x in [10, 46] {
                oval(CGRect(x: x, y: 30, width: 8, height: 10), skin)
            }
            oval(CGRect(x: 14, y: 14, width: 36, height: 37), skin)

            if avatar.hairStyle == .curl {
                for (x, y) in [(10, 16), (16, 10), (24, 9), (33, 10), (40, 16)] {
                    oval(CGRect(x: x, y: y, width: 14, height: 14), hair)
                }
            } else {
                let fringe = Path { path in
                    path.move(to: CGPoint(x: 12, y: 31))
                    path.addCurve(to: CGPoint(x: 52, y: 31), control1: CGPoint(x: 10, y: 1), control2: CGPoint(x: 54, y: 1))
                    switch avatar.hairStyle {
                    case .bob:
                        path.addLine(to: CGPoint(x: 48, y: 26))
                        path.addLine(to: CGPoint(x: 35, y: 26))
                        path.addLine(to: CGPoint(x: 33, y: 22))
                        path.addLine(to: CGPoint(x: 33, y: 26))
                        path.addLine(to: CGPoint(x: 16, y: 26))
                    case .bun, .wave:
                        let part: CGFloat = avatar.hairStyle == .bun ? 32 : 42
                        path.addQuadCurve(to: CGPoint(x: part, y: 18), control: CGPoint(x: 47, y: 29))
                        path.addQuadCurve(to: CGPoint(x: 12, y: 31), control: CGPoint(x: 25, y: 29))
                    default:
                        path.addLine(to: CGPoint(x: 44, y: 21))
                        path.addLine(to: CGPoint(x: 31, y: 26))
                        path.addLine(to: CGPoint(x: 34, y: 22))
                        path.addLine(to: CGPoint(x: 21, y: 26))
                        path.addLine(to: CGPoint(x: 23, y: 22))
                    }
                    path.closeSubpath()
                }
                context.fill(fringe, with: .color(hair))
            }

            for x: CGFloat in [24, 40] {
                oval(CGRect(x: x + (x < 32 ? -6 : 0), y: 37, width: 6, height: 4), .red.opacity(0.16))
                if avatar.eyes == .round || (avatar.eyes == .wink && x < 32) {
                    oval(CGRect(x: x - 2, y: 31, width: 4, height: 5), ink)
                    oval(CGRect(x: x - 1, y: 32, width: 1.3, height: 1.3), .white)
                } else {
                    stroke(Path { path in
                        path.move(to: CGPoint(x: x - 3, y: 34))
                        path.addQuadCurve(to: CGPoint(x: x + 3, y: 34),
                                          control: CGPoint(x: x, y: avatar.eyes == .smile ? 29 : 34))
                    }, ink, width: 2.1)
                }
            }

            switch avatar.nose {
            case .dot:
                oval(CGRect(x: 30.6, y: 36, width: 2.8, height: 2.8), nose)
            case .curve:
                stroke(Path { path in
                    path.move(to: CGPoint(x: 32, y: 35))
                    path.addQuadCurve(to: CGPoint(x: 32, y: 39), control: CGPoint(x: 36, y: 38))
                }, nose)
            case .bridge:
                stroke(Path { path in
                    path.addLines([CGPoint(x: 33, y: 34), CGPoint(x: 31, y: 38), CGPoint(x: 34, y: 39)])
                }, nose)
            }

            let smile = avatar.mouth == .smile
            stroke(Path { path in
                path.move(to: CGPoint(x: smile ? 26 : 28, y: 42))
                path.addQuadCurve(to: CGPoint(x: smile ? 38 : 36, y: 42),
                                  control: CGPoint(x: 32, y: smile ? 48 : (avatar.mouth == .soft ? 44 : 42)))
            }, Color(avatarRGB: 0x944A48))
        }
        .aspectRatio(1, contentMode: .fit)
        .background(Color(avatarRGB: avatar.background))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityHidden(true)
    }
}
