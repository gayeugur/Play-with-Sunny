import SwiftUI

/// Çocuk profili için takma ad, avatar ve yaş seçimi. Kurulumda ve ebeveyn panelinde kullanılır.
struct ChildEditor: View {
    @Binding var nickname: String
    @Binding var avatar: String
    @Binding var ageGroup: AgeGroup

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            TextField("Takma ad (isteğe bağlı)", text: $nickname)
                .font(.kid(18, .bold))
                .foregroundStyle(Theme.ink)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .padding(.horizontal, 16)
                .frame(height: 54)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.cardShade, lineWidth: 2))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                ForEach(Avatars.all, id: \.emoji) { item in
                    Button { avatar = item.emoji } label: {
                        Text(item.emoji)
                            .font(.system(size: 30))
                            .frame(width: 50, height: 50)
                            .background(Circle().fill(avatar == item.emoji ? Tint.sky.color.opacity(0.18) : .white))
                            .overlay(Circle().strokeBorder(avatar == item.emoji ? Tint.sky.color : Theme.cardShade,
                                                           lineWidth: avatar == item.emoji ? 3 : 2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.name)
                    .accessibilityAddTraits(avatar == item.emoji ? .isSelected : [])
                }
            }

            HStack(spacing: 10) {
                ForEach(AgeGroup.allCases) { group in
                    ChoiceChip(title: group.title, isSelected: ageGroup == group) {
                        ageGroup = group
                    }
                }
            }
        }
    }
}
