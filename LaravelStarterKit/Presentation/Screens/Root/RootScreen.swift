import SwiftUI

/// The top of the app: restores the session at launch and shows the flow that
/// matches it. Signing in or out anywhere swaps the flow here.
struct RootScreen: View {
	private let dependencies: AppDependencies

	@StateObject private var session: SessionStore

	init(dependencies: AppDependencies) {
		self.dependencies = dependencies
		_session = StateObject(
			wrappedValue: SessionStore(
				observeSession: dependencies.observeSession,
				restoreSession: dependencies.restoreSession
			)
		)
	}

	var body: some View {
		Group {
			switch session.state {
			case .loading:
				ProgressView()

			case .signedOut:
				AuthFlowView(dependencies: dependencies)

			case let .signedIn(user):
				NavigationStack {
					ProfileScreen(
						user: user,
						viewModel: ProfileViewModel(
							reloadUser: dependencies.reloadUser,
							resendVerificationEmail: dependencies.resendVerificationEmail,
							logout: dependencies.logout
						)
					)
				}

			case .unverified:
				ConnectionErrorView {
					Task {
						await session.retry()
					}
				}
			}
		}
		.task {
			await session.start()
		}
	}
}
