import Foundation
import LaravelMobileKit
import LogPipe

/// The app's connection to the Laravel API: one client and the auth stack
/// around it, both from Laravel Mobile Kit.
///
/// The kit handles the token (Keychain storage, `Authorization` header, session
/// restoration, ending the session on a `401`), so no screen deals with it.
@MainActor
final class LaravelAPI {
	/// The routes of `laravel-api-kit` (`routes/api/v1.php`). Pointing the app at
	/// another Laravel API starts here.
	static let routes = AuthConfiguration(
		loginEndpoint: "/api/v1/login",
		registerEndpoint: "/api/v1/register",
		logoutEndpoint: "/api/v1/logout",
		userEndpoint: "/api/v1/me",
		passwordResetEndpoint: "/api/v1/forgot-password",
		emailVerificationEndpoint: "/api/v1/email/resend"
	)

	/// Use this for the app's own endpoints: `try await api.client.get("/api/v1/posts")`.
	let client: LaravelClient
	let auth: AuthStack<UserResponseDTO>

	private var preparation: Task<Void, Never>?

	init(baseURL: URL, keychainService: String) {
		client = LaravelClient(configuration: LaravelClientConfiguration(baseURL: baseURL))
		// Sanctum's personal access tokens cannot be refreshed, which is the
		// stack's default: a rejected token ends the session.
		auth = AuthStack<UserResponseDTO>(
			client: client,
			credentialStore: KeychainCredentialStore(service: keychainService),
			configuration: LaravelAPI.routes
		)
	}

	/// Registers the client's middleware, once. Awaited before every request.
	func prepare() async {
		if preparation == nil {
			preparation = Task { [client, auth] in
				// A 422 is thrown as `LaravelValidationError`, with messages per field.
				await client.use(.validationErrors)
				await client.use(LoggingMiddleware(level: .basic) { Log.network.debug($0) })
				await auth.install()
			}
		}
		await preparation?.value
	}
}
