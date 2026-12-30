import SwiftUI

struct MemberAvatarEditor: View {
    let name: String
    @Binding var avatar: MemberAvatar

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 18) {
                MemberAvatarView(avatar: avatar)
                    .frame(width: 100, height: 100)
                VStack(alignment: .leading, spacing: 6) {
                    Text(name)
                        .font(.title3.bold())
                        .lineLimit(1)
                    Text("\(avatar.hairStyle.rawValue) · \(avatar.eyes.rawValue) · \(avatar.mouth.rawValue)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding()
            .background(.background, in: RoundedRectangle(cornerRadius: 22))
            .padding(.horizontal, 20)
            .padding(.top, 8)

            Form {
                Section("发型") {
                    options("发型", $avatar.hairStyle)
                    colors("发色", MemberAvatar.hairColors, $avatar.hairColor)
                }
                Section("配色") {
                    colors("衣服", MemberAvatar.outfits, $avatar.outfit)
                    colors("背景", MemberAvatar.backgrounds, $avatar.background)
                    colors("肤色", MemberAvatar.skins, $avatar.skin)
                }
                Section("五官") {
                    options("眼睛", $avatar.eyes)
                    options("鼻子", $avatar.nose)
                    options("嘴形", $avatar.mouth)
                }
            }
            .listSectionSpacing(12)
            .contentMargins(.top, 8, for: .scrollContent)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("形象选择")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    avatar = .random()
                } label: {
                    Label("完全随机", systemImage: "shuffle")
                }
            }
        }
    }

    private func options<T: RawRepresentable & CaseIterable & Hashable>(_ title: String, _ selection: Binding<T>) -> some View where T.RawValue == String {
        Picker(title, selection: selection) {
            ForEach(Array(T.allCases), id: \.self) { item in
                Text(item.rawValue).tag(item)
            }
        }
        .pickerStyle(.segmented)
    }

    private func colors(_ title: String, _ swatches: [MemberAvatar.Swatch], _ selection: Binding<Int>) -> some View {
        HStack(spacing: 0) {
            Text(title).padding(.trailing, 8)
            ForEach(swatches, id: \.rgb) { swatch in
                let selected = selection.wrappedValue == swatch.rgb
                Button {
                    selection.wrappedValue = swatch.rgb
                } label: {
                    Circle()
                        .fill(Color(avatarRGB: swatch.rgb))
                        .frame(width: 30, height: 30)
                        .padding(3)
                        .overlay(Circle().stroke(selected ? Color.accentColor : .clear, lineWidth: 2))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(title + swatch.name)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .listRowInsets(EdgeInsets(top: 2, leading: 20, bottom: 2, trailing: 20))
    }
}
