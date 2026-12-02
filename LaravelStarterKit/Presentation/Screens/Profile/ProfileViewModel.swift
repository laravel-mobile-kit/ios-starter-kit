import Combine
import Foundation

@MainActor
final class ProfileViewModel: ObservableObject {
	struct Notice: Equatable {
		let text: String
		let isError: Bool
	}

	@Published private(set) var isResending = false
	@Published private(set) var isSigningOut = false
	@Published private(set) var notice: Notice?

	private let reloadUser: ReloadUserUseCase
	private let resendVerificationEmail: ResendVerificationEmailUseCase
	private let logout: LogoutUseCase

	init(
		reloadUser: ReloadUserUseCase,
		resendVerificationEmail: ResendVerificationEmailUseCase,
		logout: LogoutUseCase
	) {
		self.reloadUser = reloadUser
		self.resendVerificationEmail = resendVerificationEmail
		self.logout = logout
	}

	/// The fresh user arrives through the session, so the screen updates by itself.
	func reload() async {
		notice = nil
		do {
			_ = try await reloadUser.execute()
		} catch is CancellationError {
			// Pull-to-refresh was interrupted; nothing to show.
		} catch {
			show(error)
		}
	}

	func resendVerificationEmail(to email: String) async {
		guard !isResending else {
			return
		}
		isResending = true
		defer { isResending = false }

		do {
			try await resendVerificationEmail.execute(to: email)
			notice = Notice(text: String(localized: "Verification email sent to \(email)."), isError: false)
		} catch is CancellationError {
			// The screen went away; nothing to show.
		} catch {
			show(error)
		}
	}

	/// Signs out locally even when the API cannot be reached.
	func signOut() async {
		isSigningOut = true
		await logout.execute()
		isSigningOut = false
	}

	private func show(_ error: any Error) {
		// An expired session already sends the user back to the sign-in screen.
		guard let message = FormFailure(error).message, error as? AppError != .sessionExpired else {
			return
		}
		notice = Notice(text: message, isError: true)
	}
}
