import Combine
import Foundation
import LaravelMobileKit
import LogPipe

@MainActor
final class AuthRepositoryImpl: AuthRepository {
	private let api: LaravelAPI
	private var observers: [UUID: AnyCancellable] = [:]

	init(api: LaravelAPI) {
		self.api = api
	}

	// MARK: - Session

	func sessionStates() -> AsyncStream<SessionState> {
		let id = UUID()
		let (stream, continuation) = AsyncStream.makeStream(of: SessionState.self)
		observers[id] = api.auth.session.$state.sink { state in
			continuation.yield(SessionStateMapper.map(state))
		}
		continuation.onTermination = { [weak self] _ in
			Task { @MainActor in
				self?.observers[id] = nil
			}
		}
		return stream
	}

	func restoreSession() async {
		await api.prepare()
		await api.auth.start()
	}

	func reloadUser() async throws -> User {
		try await perform {
			let dto = try await api.auth.manager.currentUser()
			api.auth.session.adopt(user: dto)
			return UserMapper.map(dto)
		}
	}

	// MARK: - Sign in & out

	func login(email: String, password: String) async throws -> User {
		try await perform(unauthorized: .invalidCredentials) {
			let result = try await api.auth.login(email: email, password: password)
			return try user(from: result)
		}
	}

	func register(name: String, email: String, password: String, passwordConfirmation: String) async throws -> User {
		try await perform(unauthorized: .invalidCredentials) {
			let result = try await api.auth.register(fields: [
				"name": name,
				"email": email,
				"password": password,
				"password_confirmation": passwordConfirmation
			])
			return try user(from: result)
		}
	}

	func logout() async {
		await api.prepare()
		await api.auth.logout()
	}

	// MARK: - Account emails

	func requestPasswordReset(email: String) async throws {
		try await perform {
			try await api.auth.manager.requestPasswordReset(email: email)
		}
	}

	func resendVerificationEmail(to email: String) async throws {
		try await perform {
			// `laravel-api-kit` asks which account to verify; Laravel's own route does not.
			try await api.auth.manager.resendEmailVerification(fields: ["email": email])
		}
	}

	// MARK: - Helpers

	private func perform<Value: Sendable>(
		unauthorized: AppError = .sessionExpired,
		_ operation: @MainActor () async throws -> Value
	) async throws -> Value {
		await api.prepare()
		do {
			return try await operation()
		} catch {
			let mapped = ErrorMapper.map(error, unauthorized: unauthorized)
			if !(mapped is CancellationError) {
				Log.network.error("Request failed", error: error)
			}
			throw mapped
		}
	}

	private func user(from result: AuthResult<UserResponseDTO>) throws -> User {
		guard let dto = result.user else {
			throw AppError.unexpected
		}
		return UserMapper.map(dto)
	}
}
