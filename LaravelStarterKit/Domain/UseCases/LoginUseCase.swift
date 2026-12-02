struct LoginUseCase {
	let repository: any AuthRepository

	func execute(email: String, password: String) async throws -> User {
		try await repository.login(email: email, password: password)
	}
}
