/// The failures the UI knows how to explain. Repositories map whatever the
/// network layer throws into one of these.
enum AppError: Error, Equatable, Sendable {
	case invalidCredentials
	/// The API rejected the input. `fields` holds the first message per field,
	/// keyed by the name the API validated (`email`, `password`, …).
	case validation(message: String, fields: [String: String])
	case sessionExpired
	case rateLimited(retryAfter: Int?)
	case offline
	case server(message: String?)
	case unexpected
}
