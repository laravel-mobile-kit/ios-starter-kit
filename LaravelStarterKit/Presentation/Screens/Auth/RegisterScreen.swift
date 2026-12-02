import SwiftUI

struct RegisterScreen: View {
	@StateObject private var viewModel: RegisterViewModel

	init(viewModel: @autoclosure @escaping () -> RegisterViewModel) {
		_viewModel = StateObject(wrappedValue: viewModel())
	}

	var body: some View {
		FormScaffold(title: "Create account", subtitle: "It only takes a minute.") {
			if let message = viewModel.failure.message {
				MessageBanner(text: message)
			}
			FormField(title: "Name", text: $viewModel.name, kind: .name, error: viewModel.failure.fields["name"])
			FormField(title: "Email", text: $viewModel.email, kind: .email, error: viewModel.failure.fields["email"])
			FormField(
				title: "Password",
				text: $viewModel.password,
				kind: .newPassword,
				error: viewModel.failure.fields["password"]
			)
			FormField(title: "Confirm password", text: $viewModel.passwordConfirmation, kind: .newPassword)

			PrimaryButton(title: "Create Account", isLoading: viewModel.isSubmitting) {
				Task {
					await viewModel.submit()
				}
			}
			.disabled(!viewModel.canSubmit)
		}
		.navigationBarTitleDisplayMode(.inline)
	}
}
