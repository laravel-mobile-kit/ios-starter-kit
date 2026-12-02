import Combine
import Foundation

@MainActor
final class ForgotPasswordViewModel: ObservableObject {
	@Published var email: String
	@Published private(set) var isSubmitting = false
	@Published private(set) var isSent = false
	@Published private(set) var failure = FormFailure()

	private let requestPasswordReset: RequestPasswordResetUseCase

	init(email: String = "", requestPasswordReset: RequestPasswordResetUseCase) {
		self.email = email
		self.requestPasswordReset = requestPasswordReset
	}

	var canSubmit: Bool {
		!email.isEmpty
	}

	func submit() async {
		guard canSubmit, !isSubmitting else {
			return
		}
		isSubmitting = true
		defer { isSubmitting = false }
		failure = FormFailure()
		isSent = false

		do {
			try await requestPasswordReset.execute(email: email)
			isSent = true
		} catch is CancellationError {
			// The screen went away; nothing to show.
		} catch {
			failure = FormFailure(error)
		}
	}
}
