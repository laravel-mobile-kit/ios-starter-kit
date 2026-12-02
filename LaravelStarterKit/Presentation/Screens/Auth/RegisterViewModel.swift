import Combine
import Foundation

@MainActor
final class RegisterViewModel: ObservableObject {
	@Published var name = ""
	@Published var email = ""
	@Published var password = ""
	@Published var passwordConfirmation = ""
	@Published private(set) var isSubmitting = false
	@Published private(set) var failure = FormFailure()

	private let register: RegisterUseCase

	init(register: RegisterUseCase) {
		self.register = register
	}

	var canSubmit: Bool {
		![name, email, password, passwordConfirmation].contains(where: \.isEmpty)
	}

	/// The rules (password length, unique email, matching confirmation) live on
	/// the server; what it rejects comes back per field in `failure`.
	func submit() async {
		guard canSubmit, !isSubmitting else {
			return
		}
		isSubmitting = true
		defer { isSubmitting = false }
		failure = FormFailure()

		do {
			_ = try await register.execute(
				name: name,
				email: email,
				password: password,
				passwordConfirmation: passwordConfirmation
			)
		} catch is CancellationError {
			// The screen went away; nothing to show.
		} catch {
			failure = FormFailure(error)
		}
	}
}
