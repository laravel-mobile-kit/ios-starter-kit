import Foundation
import Testing
@testable import LaravelStarterKit

/// The whole stack against a running `laravel-api-kit`, at the Dev scheme's
/// `API_BASE_URL`. Skipped unless asked for:
///
///     TEST_RUNNER_LARAVEL_API_LIVE=1 xcodebuild test -scheme LaravelStarterKit-Dev …
///
/// It makes three calls to the routes the API throttles at five a minute, so
/// run it at most once a minute.
@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["LARAVEL_API_LIVE"] != nil))
struct LiveAPITests {
	@Test
	func accountLifecycle() async throws {
		let keychainService = "LaravelStarterKitTests.\(UUID().uuidString)"
		let email = "ios-\(UUID().uuidString.lowercased())@example.com"
		let password = "correct-horse-battery"
		let repository = makeRepository(keychainService)

		// Register: the API answers with a token and the user, and the session follows.
		let registered = try await repository.register(
			name: "Starter Kit",
			email: email,
			password: password,
			passwordConfirmation: password
		)
		#expect(registered.email == email)
		#expect(!registered.isEmailVerified)

		// Relaunch: a second stack over the same Keychain item restores the session.
		let relaunched = makeRepository(keychainService)
		await relaunched.restoreSession()
		#expect(await currentState(of: relaunched) == .signedIn(registered))

		#expect(try await repository.reloadUser() == registered)
		try await repository.resendVerificationEmail(to: email)

		// Sign out: the token is revoked server-side, so the other stack's session ends.
		await repository.logout()
		await #expect(throws: AppError.sessionExpired) {
			try await relaunched.reloadUser()
		}
		#expect(await currentState(of: relaunched) == .signedOut)

		// A wrong password is a failed sign-in, not an expired session.
		await #expect(throws: AppError.invalidCredentials) {
			try await repository.login(email: email, password: "not-the-password")
		}

		// Laravel's validation errors arrive per field.
		do {
			_ = try await repository.register(name: "", email: email, password: "short", passwordConfirmation: "")
			Issue.record("Invalid input was accepted")
		} catch let AppError.validation(_, fields) {
			#expect(Set(fields.keys) == ["name", "email", "password"])
		}
	}

	private func makeRepository(_ keychainService: String) -> AuthRepositoryImpl {
		AuthRepositoryImpl(api: LaravelAPI(baseURL: AppEnvironment.apiBaseURL, keychainService: keychainService))
	}

	private func currentState(of repository: AuthRepositoryImpl) async -> SessionState? {
		var states = repository.sessionStates().makeAsyncIterator()
		return await states.next()
	}
}
