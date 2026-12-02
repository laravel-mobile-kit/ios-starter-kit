struct RegisterUseCase {
	let repository: any AuthRepository

	func execute(name: String, email: String, password: String, passwordConfirmation: String) async throws -> User {
		try await repository.register(
			name: name,
			email: email,
			password: password,
			passwordConfirmation: passwordConfirmation
		)
	}
}
