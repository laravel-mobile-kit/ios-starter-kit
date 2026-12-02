/// Why a form could not be submitted, split the way a form shows it: a message
/// under each field the API rejected, or one banner for everything else.
struct FormFailure: Equatable {
	var message: String?
	var fields: [String: String] = [:]

	init() {}

	init(_ error: any Error) {
		let error = error as? AppError ?? .unexpected
		if case let .validation(_, fields) = error, !fields.isEmpty {
			self.fields = fields
		} else {
			message = error.userMessage
		}
	}
}
