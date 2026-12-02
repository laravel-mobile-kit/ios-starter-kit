import SwiftUI

@main
struct LaravelStarterKitApp: App {
	@UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

	var body: some Scene {
		WindowGroup {
			RootScreen(dependencies: AppContainer.shared.dependencies)
		}
	}
}
