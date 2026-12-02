import Foundation

extension AppError {
	/// What the user is told when this failure reaches the screen.
	var userMessage: String {
		switch self {
		case .invalidCredentials:
			String(localized: "Incorrect email or password.")

		case let .validation(message, _):
			message

		case .sessionExpired:
			String(localized: "Your session has expired. Please sign in again.")

		case let .rateLimited(retryAfter?):
			String(localized: "Too many attempts. Try again in \(retryAfter) seconds.")

		case .rateLimited:
			String(localized: "Too many attempts. Please try again later.")

		case .offline:
			String(localized: "Can't reach the server. Check your connection and try again.")

		case let .server(message?):
			message

		case .server,
		     .unexpected:
			String(localized: "Something went wrong. Please try again.")
		}
	}
}
