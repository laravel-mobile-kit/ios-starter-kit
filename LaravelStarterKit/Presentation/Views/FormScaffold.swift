import SwiftUI

/// The shared layout of the signed-out screens: a heading, then the form.
struct FormScaffold<Content: View>: View {
	let title: LocalizedStringKey
	let subtitle: LocalizedStringKey
	@ViewBuilder let content: Content

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.large) {
				VStack(alignment: .leading, spacing: Spacing.small) {
					Text(title)
						.font(.largeTitle.bold())
					Text(subtitle)
						.foregroundStyle(.secondary)
				}
				.padding(.top, Spacing.large)
				content
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.extraLarge)
		}
		.scrollDismissesKeyboard(.interactively)
	}
}
