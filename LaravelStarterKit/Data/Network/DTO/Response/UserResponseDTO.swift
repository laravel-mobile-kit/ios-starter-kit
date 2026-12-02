import Foundation

/// The user as `laravel-api-kit`'s `UserResource` returns it. The kit's decoder
/// converts `email_verified_at` to `emailVerifiedAt` and parses Laravel's dates.
struct UserResponseDTO: Decodable, Sendable {
	let id: Int
	let name: String
	let email: String
	let emailVerifiedAt: Date?
	let createdAt: Date?
}
