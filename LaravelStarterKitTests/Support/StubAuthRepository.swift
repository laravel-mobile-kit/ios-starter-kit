@testable import LaravelStarterKit

/// An `AuthRepository` whose answers a test sets. Anything left unset fails,
/// so a test notices a call it did not expect.
struct StubAuthRepository: AuthRepository {
	var onLogin: @Sendable (_ email: String, _ password: String) async throws -> User = { _, _ in
		throw AppError.unexpected
	}

	var onRegister: @Sendable (_ email: String) async throws -> User = { _ in
		throw AppError.unexpected
	}

	var onRequestPasswordReset: @Sendable (_ email: String) async throws -> Void = { _ in
		throw AppError.unexpected
	}

	func sessionStates() -> AsyncStream<SessionState> {
		AsyncStream { $0.finish() }
	}

	func restoreSession() {}

	func login(email: String, password: String) async throws -> User {
		try await onLogin(email, password)
	}

	func register(name: String, email: String, password: String, passwordConfirmation: String) async throws -> User {
		try await onRegister(email)
	}

	func logout() {}

	func reloadUser() throws -> User {
		throw AppError.unexpected
	}

	func requestPasswordReset(email: String) async throws {
		try await onRequestPasswordReset(email)
	}

	func resendVerificationEmail(to email: String) throws {
		throw AppError.unexpected
	}
}

extension User {
	static let ada = User(id: 1, name: "Ada Lovelace", email: "ada@example.com", emailVerifiedAt: nil, createdAt: nil)
}
