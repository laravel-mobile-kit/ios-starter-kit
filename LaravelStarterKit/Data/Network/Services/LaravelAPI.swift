import Foundation
import LaravelMobileKit
import LaravelMobileKitOpenAPI
import LogPipe

/// The app's connection to the Laravel API: the typed client generated from the
/// API's OpenAPI document, sent through Laravel Mobile Kit's client and the auth
/// stack around it.
///
/// The kit handles the token (Keychain storage, `Authorization` header, session
/// restoration, ending the session on a `401`), so no screen deals with it.
@MainActor
final class LaravelAPI {
	/// The two routes the auth stack calls on its own: restoring the session at
	/// launch and signing out. Everything else goes through `endpoints`.
	static let routes = AuthConfiguration(
		loginEndpoint: "/api/v1/login",
		registerEndpoint: "/api/v1/register",
		logoutEndpoint: "/api/v1/logout",
		userEndpoint: "/api/v1/me"
	)

	/// Every operation in `OpenAPI/openapi.json`, with typed requests and one
	/// case per documented response: `try await api.endpoints.me()`.
	///
	/// The code behind it is in `Data/Network/Generated`, written by
	/// `scripts/generate_api_client.sh`. It changes when the document does.
	let endpoints: any APIProtocol
	let auth: AuthStack<UserResponseDTO>

	private let client: LaravelClient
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
		endpoints = Client(
			// Requests go to `baseURL`; of the document's server URL the
			// transport keeps the path, `/api`.
			serverURL: (try? Servers.Server1.url()) ?? baseURL,
			// Laravel's timestamps carry microseconds, which the generator's
			// default rejects.
			configuration: .laravel,
			transport: LaravelClientTransport(client)
		)
	}

	/// Registers the client's middleware, once. Awaited before every request.
	func prepare() async {
		if preparation == nil {
			preparation = Task { [client, auth] in
				await client.use(LoggingMiddleware(level: .basic) { Log.network.debug($0) })
				await auth.install()
			}
		}
		await preparation?.value
	}

	/// Starts a session from the token a sign-in or registration answered with.
	func signIn(_ issued: Components.Schemas.AuthTokenResource) async throws -> UserResponseDTO {
		let user = UserResponseDTO(issued.user)
		try await auth.credentialStore.store(AuthCredential(accessToken: issued.token))
		auth.session.adopt(user: user)
		return user
	}
}
