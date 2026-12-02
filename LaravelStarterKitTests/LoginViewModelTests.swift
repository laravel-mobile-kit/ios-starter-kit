import Testing
@testable import LaravelStarterKit

@MainActor
struct LoginViewModelTests {
	private func makeViewModel(_ repository: StubAuthRepository) -> LoginViewModel {
		let viewModel = LoginViewModel(login: LoginUseCase(repository: repository))
		viewModel.email = "ada@example.com"
		viewModel.password = "secret-password"
		return viewModel
	}

	@Test
	func submitSendsTheTypedCredentials() async {
		var repository = StubAuthRepository()
		repository.onLogin = { email, password in
			#expect(email == "ada@example.com")
			#expect(password == "secret-password")
			return .ada
		}
		let viewModel = makeViewModel(repository)

		await viewModel.submit()

		#expect(viewModel.failure == FormFailure())
		#expect(!viewModel.isSubmitting)
	}

	@Test
	func emptyFieldsAreNotSubmitted() async {
		var repository = StubAuthRepository()
		repository.onLogin = { _, _ in
			Issue.record("An empty form must not reach the API")
			return .ada
		}
		let viewModel = makeViewModel(repository)
		viewModel.password = ""

		await viewModel.submit()

		#expect(!viewModel.canSubmit)
	}

	@Test
	func validationErrorsLandUnderTheirFields() async {
		var repository = StubAuthRepository()
		repository.onLogin = { _, _ in
			throw AppError.validation(
				message: "The email field must be a valid email address.",
				fields: ["email": "The email field must be a valid email address."]
			)
		}
		let viewModel = makeViewModel(repository)

		await viewModel.submit()

		#expect(viewModel.failure.fields["email"] == "The email field must be a valid email address.")
		#expect(viewModel.failure.message == nil)
	}

	@Test
	func wrongPasswordShowsABanner() async {
		var repository = StubAuthRepository()
		repository.onLogin = { _, _ in throw AppError.invalidCredentials }
		let viewModel = makeViewModel(repository)

		await viewModel.submit()

		#expect(viewModel.failure.message == AppError.invalidCredentials.userMessage)
		#expect(viewModel.failure.fields.isEmpty)
	}
}
