import Foundation
import LaravelMobileKit
import OpenAPIRuntime
import Testing
@testable import LaravelStarterKit

struct ErrorMapperTests {
	private let credentials = Components.Schemas.LoginRequest(email: "demo@example.com", password: "short")

	@Test
	func validationErrorKeepsTheFirstMessagePerField() async throws {
		let transport = StubTransport(
			status: 422,
			body: """
				{"message":"The password field must be at least 8 characters. (and 1 more error)",\
				"errors":{"password":["Too short.","Does not match."]}}
				"""
		)

		let response = try await transport.endpoints.login(body: .json(credentials)).unprocessableContent

		#expect(ErrorMapper.map(response) == .validation(
			message: "The password field must be at least 8 characters. (and 1 more error)",
			fields: ["password": "Too short."]
		))
	}

	@Test
	func throttlingCarriesTheRetryDelay() async throws {
		let transport = StubTransport(
			status: 429,
			body: #"{"message":"Too Many Attempts."}"#,
			headers: ["Retry-After": "58"]
		)

		let response = try await transport.endpoints.login(body: .json(credentials)).tooManyRequests

		#expect(ErrorMapper.map(response) == .rateLimited(retryAfter: 58))
	}

	@Test
	func otherFailuresCarryTheMessageTheAPISent() {
		let body = Components.Schemas.ErrorResponse(success: false, message: "Email already verified")

		#expect(ErrorMapper.map(body) == .server(message: "Email already verified"))
	}

	@Test
	func networkFailuresAreOffline() {
		#expect(ErrorMapper.map(LaravelError.timeout) as? AppError == .offline)
		#expect(ErrorMapper
			.map(LaravelError.networkError(underlying: URLError(.notConnectedToInternet))) as? AppError == .offline)
	}

	@Test
	func failuresTheGeneratedClientWrapsAreUnwrapped() async {
		let offline = StubTransport(failure: LaravelError.timeout)
		let cancelled = StubTransport(failure: LaravelError.cancelled)

		await #expect(throws: AppError.offline) {
			try await mapped { _ = try await offline.endpoints.me() }
		}
		await #expect(throws: AppError.sessionExpired) {
			try await mapped { _ = try await StubTransport(failure: AuthError.sessionExpired).endpoints.me() }
		}
		await #expect(throws: CancellationError.self) {
			try await mapped { _ = try await cancelled.endpoints.me() }
		}
	}

	@Test
	func aResponseThatDoesNotMatchTheDocumentIsUnexpected() async {
		let transport = StubTransport(status: 200, body: #"{"success":true,"message":"User retrieved successfully"}"#)

		await #expect(throws: AppError.unexpected) {
			try await mapped { _ = try await transport.endpoints.me() }
		}
	}

	@Test
	func cancellationIsNotAnError() {
		#expect(ErrorMapper.map(LaravelError.cancelled) is CancellationError)
	}

	private func mapped(_ operation: () async throws -> Void) async throws {
		do {
			try await operation()
		} catch {
			throw ErrorMapper.map(error)
		}
	}
}
