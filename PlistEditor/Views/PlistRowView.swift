import SwiftUI

struct PlistRowView: View {
    let title: String
    let value: PlistValue
    var showEditChevron: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            TypeBadgeView(type: value.valueType)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(.body, design: .default))
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Text(value.summary)
                    .font(.system(.subheadline, design: value.valueType == .integer || value.valueType == .real || value.valueType == .data ? .monospaced : .default))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if showEditChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(.tertiaryLabel))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}
