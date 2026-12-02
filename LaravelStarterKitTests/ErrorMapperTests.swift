import Foundation
import LaravelMobileKit
import Testing
@testable import LaravelStarterKit

struct ErrorMapperTests {
	private func httpError(_ status: Int, body: String = "", headers: [String: String] = [:]) throws -> LaravelError {
		let url = try #require(URL(string: "http://127.0.0.1:8000/api/v1/login"))
		let response = try #require(
			HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers)
		)
		return .httpError(HTTPError(statusCode: status, data: Data(body.utf8), response: response))
	}

	@Test
	func validationErrorKeepsTheFirstMessagePerField() {
		let error = LaravelValidationError(
			message: "The password field must be at least 8 characters. (and 1 more error)",
			errors: ["password": ["Too short.", "Does not match."]]
		)

		let mapped = ErrorMapper.map(error) as? AppError

		#expect(mapped == .validation(message: error.message, fields: ["password": "Too short."]))
	}

	@Test
	func unauthorizedDependsOnTheRoute() throws {
		let error = try httpError(401, body: #"{"success":false,"message":"Invalid credentials"}"#)

		#expect(ErrorMapper.map(error, unauthorized: .invalidCredentials) as? AppError == .invalidCredentials)
		#expect(ErrorMapper.map(error) as? AppError == .sessionExpired)
	}

	@Test
	func throttlingCarriesTheRetryDelay() throws {
		let error = try httpError(429, body: #"{"message":"Too Many Attempts."}"#, headers: ["Retry-After": "58"])

		#expect(ErrorMapper.map(error) as? AppError == .rateLimited(retryAfter: 58))
	}

	@Test
	func otherFailuresCarryTheMessageTheAPISent() throws {
		let error = try httpError(400, body: #"{"success":false,"message":"Email already verified"}"#)

		#expect(ErrorMapper.map(error) as? AppError == .server(message: "Email already verified"))
	}

	@Test
	func networkFailuresAreOffline() {
		#expect(ErrorMapper.map(LaravelError.timeout) as? AppError == .offline)
		#expect(ErrorMapper
			.map(LaravelError.networkError(underlying: URLError(.notConnectedToInternet))) as? AppError == .offline)
	}

	@Test
	func cancellationIsNotAnError() {
		#expect(ErrorMapper.map(LaravelError.cancelled) is CancellationError)
	}
}
