import SwiftUI

/// A message about the whole form rather than one field.
struct MessageBanner: View {
	enum Style {
		case error
		case success
	}

	let text: String
	var style = Style.error

	var body: some View {
		Label(text, systemImage: style == .error ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
			.font(.subheadline)
			.foregroundStyle(tint)
			.padding(Spacing.medium)
			.frame(maxWidth: .infinity, alignment: .leading)
			.background(tint.opacity(0.12))
			.clipShape(RoundedRectangle(cornerRadius: Radius.field))
	}

	private var tint: Color {
		style == .error ? .red : .green
	}
}
