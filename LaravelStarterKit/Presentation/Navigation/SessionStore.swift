import Combine
import Foundation

/// The session state, published for `RootScreen` to switch on.
@MainActor
final class SessionStore: ObservableObject {
	@Published private(set) var state: SessionState = .loading

	private let observeSession: ObserveSessionUseCase
	private let restoreSession: RestoreSessionUseCase

	init(observeSession: ObserveSessionUseCase, restoreSession: RestoreSessionUseCase) {
		self.observeSession = observeSession
		self.restoreSession = restoreSession
	}

	/// Restores the stored session, then follows every change for as long as the
	/// calling task lives. Call once, from the root view's `.task`.
	func start() async {
		let states = await observeSession.execute()
		await restoreSession.execute()
		for await state in states {
			self.state = state
		}
	}

	func retry() async {
		await restoreSession.execute()
	}
}
