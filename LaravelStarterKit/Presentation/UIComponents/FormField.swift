import SwiftUI

/// A labelled text input that shows the API's validation message underneath.
struct FormField: View {
	enum Kind {
		case name
		case email
		case password
		case newPassword
	}

	let title: LocalizedStringKey
	@Binding var text: String
	var kind: Kind
	var error: String?

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			Text(title)
				.font(.subheadline.weight(.medium))
				.foregroundStyle(.secondary)
			input
				.padding(.horizontal, Spacing.medium)
				.frame(minHeight: 48)
				.background(Color(uiColor: .secondarySystemBackground))
				.clipShape(RoundedRectangle(cornerRadius: Radius.field))
				.overlay {
					RoundedRectangle(cornerRadius: Radius.field)
						.stroke(.red, lineWidth: error == nil ? 0 : 1)
				}
				.accessibilityLabel(title)
			if let error {
				Text(error)
					.font(.footnote)
					.foregroundStyle(.red)
			}
		}
	}

	@ViewBuilder
	private var input: some View {
		switch kind {
		case .name:
			TextField("", text: $text)
				.textContentType(.name)
				.textInputAutocapitalization(.words)

		case .email:
			TextField("", text: $text)
				.textContentType(.emailAddress)
				.keyboardType(.emailAddress)
				.textInputAutocapitalization(.never)
				.autocorrectionDisabled()

		case .password:
			SecureField("", text: $text)
				.textContentType(.password)

		case .newPassword:
			SecureField("", text: $text)
				.textContentType(.newPassword)
		}
	}
}
