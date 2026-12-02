/// The use cases the screens are built with. Created once in `App/AppContainer`
/// and handed down from `RootScreen`, so no screen reaches for a singleton.
struct AppDependencies {
	let observeSession: ObserveSessionUseCase
	let restoreSession: RestoreSessionUseCase
	let login: LoginUseCase
	let register: RegisterUseCase
	let logout: LogoutUseCase
	let reloadUser: ReloadUserUseCase
	let requestPasswordReset: RequestPasswordResetUseCase
	let resendVerificationEmail: ResendVerificationEmailUseCase
}
