import SwiftUI

struct AppleSettingsNavBar: View {
    let title: String
    var icon: String? = nil
    var badgeColor: Color = .blue

    var body: some View {
        HStack(spacing: 6) {
            HStack(spacing: 2) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(.secondary.opacity(0.7))
                    .frame(width: 16, height: 16)
                Image(systemName: "chevron.right")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .frame(width: 16, height: 16)
            }
            .background(
                Capsule()
                    .fill(Color.primary.opacity(0.06))
            )

            if let icon {
                AppleIconBadge(systemImage: icon, color: badgeColor, size: 16)
            }

            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.top, 9)
        .padding(.bottom, 6)
    }
}

struct AppleIconBadge: View {
    let systemImage: String
    let color: Color
    var size: CGFloat = 18

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: systemImage)
                    .font(.system(size: size * 0.56, weight: .semibold))
                    .foregroundStyle(.white)
            )
    }
}

struct AppleMiniSwitch: View {
    let isOn: Bool

    var body: some View {
        Capsule()
            .fill(isOn ? Color.accentColor : Color.primary.opacity(0.18))
            .frame(width: 28, height: 16)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(.white)
                    .frame(width: 12, height: 12)
                    .padding(2)
            }
    }
}
