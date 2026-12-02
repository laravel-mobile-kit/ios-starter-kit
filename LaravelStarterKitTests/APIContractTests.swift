import Foundation
import LaravelMobileKit
import Testing
@testable import LaravelStarterKit

/// The responses below are `laravel-api-kit`'s, copied from a running instance.
/// They pin down that the generated client reads them, and that the one place
/// Laravel Mobile Kit decodes a user itself agrees with it.
struct APIContractTests {
	private let login = """
		{"success":true,"message":"Login successful","data":{"user":{"id":1,"name":"Demo User",\
		"email":"demo@example.com","email_verified_at":null,"created_at":"2026-12-02T16:10:37+00:00",\
		"updated_at":"2026-12-02T16:10:37+00:00"},"token":"1|M5ZmKvHZ0Edn1B6V7yHfCMootkqiTYT0p6Zg7Zt30727b930"}}
		"""

	private let user = """
		{"id":7,"name":"Ada","email":"ada@example.com","email_verified_at":"2026-12-02T16:12:00.000000Z",\
		"created_at":"2026-12-02T16:10:37+00:00","updated_at":"2026-12-02T16:12:00+00:00"}
		"""

	@Test
	func loginResponseYieldsTheTokenAndTheUser() async throws {
		let endpoints = StubTransport(status: 200, body: login).endpoints

		let credentials = Components.Schemas.LoginRequest(email: "demo@example.com", password: "secret")
		let issued = try await endpoints.login(body: .json(credentials)).ok.body.json.data
		let user = UserMapper.map(UserResponseDTO(issued.user))

		#expect(issued.token == "1|M5ZmKvHZ0Edn1B6V7yHfCMootkqiTYT0p6Zg7Zt30727b930")
		#expect(user.id == 1)
		#expect(user.email == "demo@example.com")
		#expect(!user.isEmailVerified)
		#expect(user.createdAt == Date(timeIntervalSince1970: 1_796_227_837))
	}

	@Test
	func documentedFailuresArriveAsTheirOwnCases() async throws {
		let credentials = Components.Schemas.LoginRequest(email: "demo@example.com", password: "nope")
		let rejected = StubTransport(status: 401, body: #"{"success":false,"message":"Invalid credentials"}"#)
		let throttled = StubTransport(
			status: 429,
			body: #"{"message":"Too Many Attempts."}"#,
			headers: ["Retry-After": "58"]
		)

		let unauthorized = try await rejected.endpoints.login(body: .json(credentials)).unauthorized
		let tooManyRequests = try await throttled.endpoints.login(body: .json(credentials)).tooManyRequests

		#expect(try unauthorized.body.json.message == "Invalid credentials")
		#expect(tooManyRequests.headers.retryAfter == 58)
	}

	/// At launch the kit decodes `/me` itself, into `UserResponseDTO`. Both
	/// readings of the same user have to agree.
	@Test
	func restoredUserMatchesTheGeneratedOne() async throws {
		let wrapped = #"{"success":true,"message":"User retrieved successfully","data":\#(user)}"#

		let generated = try await StubTransport(status: 200, body: wrapped).endpoints.me().ok.body.json.data
		let restored = try LaravelJSONDecoder.makeDefault().decode(UserResponseDTO.self, from: Data(user.utf8))

		#expect(UserMapper.map(restored) == UserMapper.map(UserResponseDTO(generated)))
		#expect(UserMapper.map(restored).isEmailVerified)
	}
}
