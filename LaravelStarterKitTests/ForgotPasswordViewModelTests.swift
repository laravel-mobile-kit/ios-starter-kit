import Testing
@testable import LaravelStarterKit

@MainActor
struct ForgotPasswordViewModelTests {
	private func makeViewModel(_ repository: StubAuthRepository) -> ForgotPasswordViewModel {
		ForgotPasswordViewModel(
			email: "ada@example.com",
			requestPasswordReset: RequestPasswordResetUseCase(repository: repository)
		)
	}

	@Test
	func startsWithTheEmailTypedOnTheSignInScreen() {
		#expect(makeViewModel(StubAuthRepository()).email == "ada@example.com")
	}

	@Test
	func aSentLinkIsConfirmed() async {
		var repository = StubAuthRepository()
		repository.onRequestPasswordReset = { email in
			#expect(email == "ada@example.com")
		}
		let viewModel = makeViewModel(repository)

		await viewModel.submit()

		#expect(viewModel.isSent)
		#expect(viewModel.failure == FormFailure())
	}

	@Test
	func anUnknownEmailIsReportedUnderTheField() async {
		var repository = StubAuthRepository()
		repository.onRequestPasswordReset = { _ in
			throw AppError.validation(
				message: "The selected email is invalid.",
				fields: ["email": "The selected email is invalid."]
			)
		}
		let viewModel = makeViewModel(repository)

		await viewModel.submit()

		#expect(!viewModel.isSent)
		#expect(viewModel.failure.fields["email"] == "The selected email is invalid.")
	}
}
