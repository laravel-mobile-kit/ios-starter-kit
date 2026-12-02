import NaviStack
import SwiftUI

struct LoginScreen: View {
	@EnvironmentObject private var router: AuthRouter
	@StateObject private var viewModel: LoginViewModel

	init(viewModel: @autoclosure @escaping () -> LoginViewModel) {
		_viewModel = StateObject(wrappedValue: viewModel())
	}

	var body: some View {
		FormScaffold(title: "Welcome back", subtitle: "Sign in to your account.") {
			if let message = viewModel.failure.message {
				MessageBanner(text: message)
			}
			FormField(title: "Email", text: $viewModel.email, kind: .email, error: viewModel.failure.fields["email"])
			FormField(
				title: "Password",
				text: $viewModel.password,
				kind: .password,
				error: viewModel.failure.fields["password"]
			)
			Button("Forgot password?") {
				router.push(.forgotPassword(email: viewModel.email))
			}
			.font(.subheadline)
			.frame(maxWidth: .infinity, alignment: .trailing)

			PrimaryButton(title: "Sign In", isLoading: viewModel.isSubmitting) {
				Task {
					await viewModel.submit()
				}
			}
			.disabled(!viewModel.canSubmit)

			HStack(spacing: Spacing.small / 2) {
				Text("New here?")
					.foregroundStyle(.secondary)
				Button("Create an account") {
					router.push(.register)
				}
			}
			.font(.subheadline)
			.frame(maxWidth: .infinity)
		}
		.onSubmit {
			Task {
				await viewModel.submit()
			}
		}
	}
}
