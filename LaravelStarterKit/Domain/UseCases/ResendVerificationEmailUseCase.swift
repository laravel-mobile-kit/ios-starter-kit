struct ResendVerificationEmailUseCase {
	let repository: any AuthRepository

	func execute(to email: String) async throws {
		try await repository.resendVerificationEmail(to: email)
	}
}
