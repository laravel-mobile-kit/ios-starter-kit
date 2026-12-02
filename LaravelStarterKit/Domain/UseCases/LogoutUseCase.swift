struct LogoutUseCase {
	let repository: any AuthRepository

	func execute() async {
		await repository.logout()
	}
}
