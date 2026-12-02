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
			switch try await api.endpoints.me() {
			case let .ok(response):
				let dto = try UserResponseDTO(response.body.json.data)
				api.auth.session.adopt(user: dto)
				return UserMapper.map(dto)

			// Usually the kit ends the session and throws before this is reached.
			case .unauthorized:
				throw AppError.sessionExpired

			case let .tooManyRequests(response):
				throw ErrorMapper.map(response)

			case .undocumented:
				throw AppError.unexpected
			}
		}
	}

	// MARK: - Sign in & out

	func login(email: String, password: String) async throws -> User {
		try await perform {
			let credentials = Components.Schemas.LoginRequest(email: email, password: password)
			switch try await api.endpoints.login(body: .json(credentials)) {
			case let .ok(response):
				return try await UserMapper.map(api.signIn(response.body.json.data))

			case .unauthorized:
				throw AppError.invalidCredentials

			case let .unprocessableContent(response):
				throw ErrorMapper.map(response)

			case let .tooManyRequests(response):
				throw ErrorMapper.map(response)

			case .undocumented:
				throw AppError.unexpected
			}
		}
	}

	func register(name: String, email: String, password: String, passwordConfirmation: String) async throws -> User {
		try await perform {
			let account = Components.Schemas.RegisterRequest(
				name: name,
				email: email,
				password: password,
				passwordConfirmation: passwordConfirmation
			)
			switch try await api.endpoints.register(body: .json(account)) {
			case let .created(response):
				return try await UserMapper.map(api.signIn(response.body.json.data))

			case let .unprocessableContent(response):
				throw ErrorMapper.map(response)

			case let .tooManyRequests(response):
				throw ErrorMapper.map(response)

			case .undocumented:
				throw AppError.unexpected
			}
		}
	}

	func logout() async {
		await api.prepare()
		await api.auth.logout()
	}

	// MARK: - Account emails

	func requestPasswordReset(email: String) async throws {
		try await perform {
			let account = Components.Schemas.ForgotPasswordRequest(email: email)
			switch try await api.endpoints.forgotPassword(body: .json(account)) {
			case .ok:
				return

			case let .unprocessableContent(response):
				throw ErrorMapper.map(response)

			case let .tooManyRequests(response):
				throw ErrorMapper.map(response)

			case let .internalServerError(response):
				throw try ErrorMapper.map(response.body.json)

			case .undocumented:
				throw AppError.unexpected
			}
		}
	}

	func resendVerificationEmail(to email: String) async throws {
		try await perform {
			let account = Components.Schemas.ResendVerificationRequest(email: email)
			switch try await api.endpoints.resendVerificationEmail(body: .json(account)) {
			case .ok:
				return

			case .unauthorized:
				throw AppError.sessionExpired

			case let .unprocessableContent(response):
				throw ErrorMapper.map(response)

			case let .tooManyRequests(response):
				throw ErrorMapper.map(response)

			// "Email already verified", "User not found".
			case let .badRequest(response):
				throw try ErrorMapper.map(response.body.json)

			case let .notFound(response):
				throw try ErrorMapper.map(response.body.json)

			case .undocumented:
				throw AppError.unexpected
			}
		}
	}

	// MARK: - Helpers

	private func perform<Value: Sendable>(_ operation: @MainActor () async throws -> Value) async throws -> Value {
		await api.prepare()
		do {
			return try await operation()
		} catch {
			let mapped = ErrorMapper.map(error)
			if !(mapped is CancellationError) {
				Log.network.error("Request failed", error: error)
			}
			throw mapped
		}
	}
}
