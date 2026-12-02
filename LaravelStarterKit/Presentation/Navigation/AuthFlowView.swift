import NaviStack
import SwiftUI

/// The signed-out flow: sign in, with registration and password reset pushed on top.
struct AuthFlowView: View {
	let dependencies: AppDependencies

	@StateObject private var router = AuthRouter()

	var body: some View {
		NavigationStack(path: $router.path) {
			LoginScreen(viewModel: LoginViewModel(login: dependencies.login))
				.navigationDestination(for: AuthRoute.self) { route in
					switch route {
					case .register:
						RegisterScreen(viewModel: RegisterViewModel(register: dependencies.register))

					case let .forgotPassword(email):
						ForgotPasswordScreen(
							viewModel: ForgotPasswordViewModel(
								email: email,
								requestPasswordReset: dependencies.requestPasswordReset
							)
						)
					}
				}
		}
		.environmentObject(router)
	}
}
