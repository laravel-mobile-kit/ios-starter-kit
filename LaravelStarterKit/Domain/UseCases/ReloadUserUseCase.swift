struct ReloadUserUseCase {
	let repository: any AuthRepository

	func execute() async throws -> User {
		try await repository.reloadUser()
	}
}
