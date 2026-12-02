struct ObserveSessionUseCase {
	let repository: any AuthRepository

	func execute() async -> AsyncStream<SessionState> {
		await repository.sessionStates()
	}
}
