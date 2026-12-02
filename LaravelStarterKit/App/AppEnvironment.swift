import Foundation

/// Values that differ per environment. They are set in `Config/<Env>/<Env>.xcconfig`
/// and reach the app through `Info.plist`, so switching scheme switches them.
enum AppEnvironment {
	static var apiBaseURL: URL {
		guard
			let value = Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String,
			let url = URL(string: value),
			url.host != nil
		else {
			fatalError("API_BASE_URL is missing or malformed in Config/<Env>/<Env>.xcconfig")
		}
		return url
	}

	/// The Keychain service the session token is stored under. Each environment
	/// has its own bundle id, so Dev, Staging and Prod never share a session.
	static var keychainService: String {
		Bundle.main.bundleIdentifier ?? "LaravelStarterKit"
	}
}
