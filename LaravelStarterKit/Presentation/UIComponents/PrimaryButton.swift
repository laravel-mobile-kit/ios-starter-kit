import SwiftUI

/// The main action of a screen. Shows a spinner in place of its title while loading.
struct PrimaryButton: View {
	let title: LocalizedStringKey
	var isLoading = false
	let action: () -> Void

	var body: some View {
		Button(action: action) {
			ZStack {
				Text(title)
					.fontWeight(.semibold)
					.opacity(isLoading ? 0 : 1)
				if isLoading {
					ProgressView()
				}
			}
			.frame(maxWidth: .infinity)
		}
		.buttonStyle(.borderedProminent)
		.controlSize(.large)
		.allowsHitTesting(!isLoading)
	}
}
