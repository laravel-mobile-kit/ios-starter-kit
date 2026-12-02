import Foundation

/// Composition root: builds and holds app-wide dependencies.
/// See `docs/SAMPLE_FEATURE.md` for the full wiring pattern.
@MainActor
final class AppContainer {
	static let shared = AppContainer()

	private lazy var api = LaravelAPI(
		baseURL: AppEnvironment.apiBaseURL,
		keychainService: AppEnvironment.keychainService
	)
	private lazy var authRepository: any AuthRepository = AuthRepositoryImpl(api: api)

	/// The use cases the screens are built with.
	lazy var dependencies = AppDependencies(
		observeSession: ObserveSessionUseCase(repository: authRepository),
		restoreSession: RestoreSessionUseCase(repository: authRepository),
		login: LoginUseCase(repository: authRepository),
		register: RegisterUseCase(repository: authRepository),
		logout: LogoutUseCase(repository: authRepository),
		reloadUser: ReloadUserUseCase(repository: authRepository),
		requestPasswordReset: RequestPasswordResetUseCase(repository: authRepository),
		resendVerificationEmail: ResendVerificationEmailUseCase(repository: authRepository)
	)

	private init() {}
}
