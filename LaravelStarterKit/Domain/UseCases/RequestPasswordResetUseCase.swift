struct RequestPasswordResetUseCase {
	let repository: any AuthRepository

	func execute(email: String) async throws {
		try await repository.requestPasswordReset(email: email)
	}
}
