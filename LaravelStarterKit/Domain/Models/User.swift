import Foundation

struct User: Equatable, Sendable {
	let id: Int
	let name: String
	let email: String
	let emailVerifiedAt: Date?
	let createdAt: Date?

	var isEmailVerified: Bool {
		emailVerifiedAt != nil
	}
}
