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
	/// The routes the auth stack treats specially: a `401` from signing in is a
	/// wrong password rather than an expired session, and signing out calls the
	/// logout route. Everything else goes through `endpoints`.
	static let routes = AuthConfiguration(
		loginEndpoint: "/api/v1/login",
		registerEndpoint: "/api/v1/register",
		logoutEndpoint: "/api/v1/logout"
	)

	/// Every operation in `OpenAPI/openapi.json`, with typed requests and one
	/// case per documented response: `try await api.endpoints.me()`.
	///
	/// The code behind it is in `Data/Network/Generated`, written by
	/// `scripts/generate_api_client.sh`. It changes when the document does.
	let endpoints: any APIProtocol
	/// The session's user is the generated `UserResource`, read through
	/// `endpoints` whenever the session is restored.
	let auth: AuthStack<Components.Schemas.UserResource>

	private let client: LaravelClient
	private var preparation: Task<Void, Never>?

	init(baseURL: URL, keychainService: String) {
		let client = LaravelClient(configuration: LaravelClientConfiguration(baseURL: baseURL))
		let endpoints = Client(
			// Requests go to `baseURL`; of the document's server URL the
			// transport keeps the path, `/api`.
			serverURL: (try? Servers.Server1.url()) ?? baseURL,
			// Laravel's timestamps carry microseconds, which the generator's
			// default rejects.
			configuration: .laravel,
			transport: LaravelClientTransport(client)
		)
		self.client = client
		self.endpoints = endpoints
		// Sanctum's personal access tokens cannot be refreshed, which is the
		// stack's default: a rejected token ends the session.
		auth = AuthStack<Components.Schemas.UserResource>(
			client: client,
			credentialStore: KeychainCredentialStore(service: keychainService),
			configuration: LaravelAPI.routes
		) { _ in
			try await endpoints.me().ok.body.json.data
		}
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
	func signIn(_ issued: Components.Schemas.AuthTokenResource) async throws -> Components.Schemas.UserResource {
		try await auth.credentialStore.store(AuthCredential(accessToken: issued.token))
		auth.session.adopt(user: issued.user)
		return issued.user
	}
}
