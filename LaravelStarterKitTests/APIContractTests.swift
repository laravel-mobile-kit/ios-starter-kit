import Foundation
import LaravelMobileKit
import Testing
@testable import LaravelStarterKit

/// The responses below are `laravel-api-kit`'s, copied from a running instance.
/// They pin down that Laravel Mobile Kit reads them without any custom mapping.
struct APIContractTests {
	private let login = Data(
		"""
		{"success":true,"message":"Login successful","data":{"user":{"id":1,"name":"Demo User",\
		"email":"demo@example.com","email_verified_at":null,"created_at":"2026-12-02T16:10:37+00:00",\
		"updated_at":"2026-12-02T16:10:37+00:00"},"token":"1|M5ZmKvHZ0Edn1B6V7yHfCMootkqiTYT0p6Zg7Zt30727b930"}}
		""".utf8
	)

	@Test
	func loginResponseYieldsTheTokenAndTheUser() throws {
		let mapper = AuthResponseMapper<UserResponseDTO>.laravel

		let credential = try mapper.makeCredential(login)
		let dto = try #require(try mapper.makeUser(login, LaravelJSONDecoder.makeDefault()))
		let user = UserMapper.map(dto)

		#expect(credential.accessToken == "1|M5ZmKvHZ0Edn1B6V7yHfCMootkqiTYT0p6Zg7Zt30727b930")
		#expect(credential.refreshToken == nil)
		#expect(user.id == 1)
		#expect(user.email == "demo@example.com")
		#expect(!user.isEmailVerified)
		#expect(user.createdAt == Date(timeIntervalSince1970: 1_796_227_837))
	}

	@Test
	func verifiedUserDecodes() throws {
		let json = Data(
			"""
			{"id":7,"name":"Ada","email":"ada@example.com","email_verified_at":"2026-12-02T16:12:00+00:00",\
			"created_at":"2026-12-02T16:10:37+00:00","updated_at":"2026-12-02T16:12:00+00:00"}
			""".utf8
		)

		let user = try UserMapper.map(LaravelJSONDecoder.makeDefault().decode(UserResponseDTO.self, from: json))

		#expect(user.isEmailVerified)
	}
}
