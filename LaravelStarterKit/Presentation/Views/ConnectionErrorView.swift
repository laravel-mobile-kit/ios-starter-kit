import SwiftUI

/// Shown when a session is stored but the API could not be reached to check it.
struct ConnectionErrorView: View {
	let retry: () -> Void

	var body: some View {
		VStack(spacing: Spacing.medium) {
			Image(systemName: "wifi.slash")
				.font(.system(size: 44))
				.foregroundStyle(.secondary)
			Text("Can't reach the server")
				.font(.title3.bold())
			Text("You're still signed in. Check your connection and try again.")
				.foregroundStyle(.secondary)
				.multilineTextAlignment(.center)
			Button("Try Again", action: retry)
				.buttonStyle(.borderedProminent)
				.padding(.top, Spacing.small)
		}
		.padding(Spacing.extraLarge)
	}
}
