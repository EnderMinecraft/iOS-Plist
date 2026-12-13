import SwiftUI

struct TypeBadgeView: View {
    let type: PlistValueType

    var body: some View {
        Text(type.shortLabel)
            .font(.system(size: 11, weight: .semibold, design: .monospaced))
            .foregroundColor(type.badgeColor)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(type.badgeColor.opacity(0.14))
            .cornerRadius(6)
    }
}
