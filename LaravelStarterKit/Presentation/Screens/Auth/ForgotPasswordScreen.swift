import SwiftUI

struct ForgotPasswordScreen: View {
	@StateObject private var viewModel: ForgotPasswordViewModel

	init(viewModel: @autoclosure @escaping () -> ForgotPasswordViewModel) {
		_viewModel = StateObject(wrappedValue: viewModel())
	}

	var body: some View {
		FormScaffold(title: "Reset password", subtitle: "We'll email you a link to choose a new one.") {
			if viewModel.isSent {
				MessageBanner(text: String(localized: "Check your inbox for the reset link."), style: .success)
			} else if let message = viewModel.failure.message {
				MessageBanner(text: message)
			}
			FormField(title: "Email", text: $viewModel.email, kind: .email, error: viewModel.failure.fields["email"])

			PrimaryButton(title: "Send Reset Link", isLoading: viewModel.isSubmitting) {
				Task {
					await viewModel.submit()
				}
			}
			.disabled(!viewModel.canSubmit)
		}
		.navigationBarTitleDisplayMode(.inline)
	}
}
