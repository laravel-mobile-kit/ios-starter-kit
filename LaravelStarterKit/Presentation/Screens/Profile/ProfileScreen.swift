import SwiftUI

/// The signed-in home of the starter kit: who is signed in, whether their email
/// is verified, and a way out. Replace it with your app's first screen.
struct ProfileScreen: View {
	let user: User

	@StateObject private var viewModel: ProfileViewModel

	init(user: User, viewModel: @autoclosure @escaping () -> ProfileViewModel) {
		self.user = user
		_viewModel = StateObject(wrappedValue: viewModel())
	}

	var body: some View {
		List {
			Section {
				header
			}
			Section {
				LabeledContent("Email", value: user.email)
				LabeledContent("Status") {
					HStack(spacing: Spacing.small / 2) {
						Image(systemName: user.isEmailVerified ? "checkmark.seal.fill" : "exclamationmark.circle")
						Text(user.isEmailVerified ? "Verified" : "Not verified")
					}
					.foregroundStyle(user.isEmailVerified ? .green : .orange)
				}
				if let createdAt = user.createdAt {
					LabeledContent("Member since", value: createdAt.formatted(date: .long, time: .omitted))
				}
			}
			if !user.isEmailVerified {
				verificationSection
			}
			if let notice = viewModel.notice {
				Section {
					MessageBanner(text: notice.text, style: notice.isError ? .error : .success)
						.listRowInsets(EdgeInsets())
				}
			}
			Section {
				Button("Sign Out", role: .destructive) {
					Task {
						await viewModel.signOut()
					}
				}
				.disabled(viewModel.isSigningOut)
			}
		}
		.navigationTitle("Profile")
		.refreshable {
			await viewModel.reload()
		}
	}

	private var header: some View {
		HStack(spacing: Spacing.medium) {
			Text(user.name.prefix(1).uppercased())
				.font(.title2.bold())
				.foregroundStyle(.white)
				.frame(width: 56, height: 56)
				.background(Color.accentColor, in: Circle())
				.accessibilityHidden(true)
			VStack(alignment: .leading, spacing: Spacing.small / 2) {
				Text(user.name)
					.font(.title3.bold())
				Text(user.email)
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}
		}
		.padding(.vertical, Spacing.small)
	}

	private var verificationSection: some View {
		Section {
			Button {
				Task {
					await viewModel.resendVerificationEmail(to: user.email)
				}
			} label: {
				HStack {
					Text("Resend verification email")
					Spacer()
					if viewModel.isResending {
						ProgressView()
					}
				}
			}
			.disabled(viewModel.isResending)
		} footer: {
			Text("Open the link in the email to verify your address, then pull down to refresh.")
		}
	}
}
