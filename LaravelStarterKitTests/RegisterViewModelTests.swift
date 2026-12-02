import Testing
@testable import LaravelStarterKit

@MainActor
struct RegisterViewModelTests {
	private func makeViewModel(_ repository: StubAuthRepository) -> RegisterViewModel {
		let viewModel = RegisterViewModel(register: RegisterUseCase(repository: repository))
		viewModel.name = "Ada Lovelace"
		viewModel.email = "ada@example.com"
		viewModel.password = "short"
		viewModel.passwordConfirmation = "short"
		return viewModel
	}

	@Test
	func everyFieldIsRequiredBeforeSubmitting() {
		let viewModel = makeViewModel(StubAuthRepository())
		#expect(viewModel.canSubmit)

		viewModel.passwordConfirmation = ""

		#expect(!viewModel.canSubmit)
	}

	@Test
	func serverRulesComeBackPerField() async {
		var repository = StubAuthRepository()
		repository.onRegister = { _ in
			throw AppError.validation(
				message: "The email has already been taken. (and 1 more error)",
				fields: [
					"email": "The email has already been taken.",
					"password": "The password field must be at least 8 characters."
				]
			)
		}
		let viewModel = makeViewModel(repository)

		await viewModel.submit()

		#expect(viewModel.failure.fields["email"] == "The email has already been taken.")
		#expect(viewModel.failure.fields["password"] == "The password field must be at least 8 characters.")
		#expect(viewModel.failure.message == nil)
		#expect(!viewModel.isSubmitting)
	}

	@Test
	func throttlingTellsTheUserHowLongToWait() async {
		var repository = StubAuthRepository()
		repository.onRegister = { _ in throw AppError.rateLimited(retryAfter: 58) }
		let viewModel = makeViewModel(repository)

		await viewModel.submit()

		#expect(viewModel.failure.message == AppError.rateLimited(retryAfter: 58).userMessage)
		#expect(viewModel.failure.message?.contains("58") == true)
	}
}
