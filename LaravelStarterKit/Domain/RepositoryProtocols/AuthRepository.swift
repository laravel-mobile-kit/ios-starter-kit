protocol AuthRepository: Sendable {
	/// The session state, starting with the current one and following every change.
	func sessionStates() async -> AsyncStream<SessionState>
	/// Restores the session stored on the device, if there is one. Never throws:
	/// the outcome arrives through `sessionStates()`.
	func restoreSession() async
	func login(email: String, password: String) async throws -> User
	func register(name: String, email: String, password: String, passwordConfirmation: String) async throws -> User
	func logout() async
	func reloadUser() async throws -> User
	func requestPasswordReset(email: String) async throws
	func resendVerificationEmail(to email: String) async throws
}
