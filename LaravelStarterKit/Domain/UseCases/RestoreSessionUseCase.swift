struct RestoreSessionUseCase {
	let repository: any AuthRepository

	func execute() async {
		await repository.restoreSession()
	}
}
