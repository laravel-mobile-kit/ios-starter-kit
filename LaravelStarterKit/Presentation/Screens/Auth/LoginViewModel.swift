import Combine
import Foundation

@MainActor
final class LoginViewModel: ObservableObject {
	@Published var email = ""
	@Published var password = ""
	@Published private(set) var isSubmitting = false
	@Published private(set) var failure = FormFailure()

	private let login: LoginUseCase

	init(login: LoginUseCase) {
		self.login = login
	}

	var canSubmit: Bool {
		!email.isEmpty && !password.isEmpty
	}

	/// On success there is nothing to do here: the session changes and
	/// `RootScreen` replaces the whole signed-out flow.
	func submit() async {
		guard canSubmit, !isSubmitting else {
			return
		}
		isSubmitting = true
		defer { isSubmitting = false }
		failure = FormFailure()

		do {
			_ = try await login.execute(email: email, password: password)
		} catch is CancellationError {
			// The screen went away; nothing to show.
		} catch {
			failure = FormFailure(error)
		}
	}
}
