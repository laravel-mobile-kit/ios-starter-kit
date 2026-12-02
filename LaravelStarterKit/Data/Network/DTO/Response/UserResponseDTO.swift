import Foundation

/// The signed-in user as the auth stack keeps it.
///
/// Laravel Mobile Kit decodes this one itself, from `GET /api/v1/me`, when it
/// restores the session at launch; its decoder converts `email_verified_at` to
/// `emailVerifiedAt` and parses Laravel's dates. Everywhere else the user
/// arrives as the generated `UserResource` and is converted below, so a field
/// the API renames stops compiling here.
struct UserResponseDTO: Decodable, Sendable {
	let id: Int
	let name: String
	let email: String
	let emailVerifiedAt: Date?
	let createdAt: Date?
}

extension UserResponseDTO {
	init(_ resource: Components.Schemas.UserResource) {
		self.init(
			id: resource.id,
			name: resource.name,
			email: resource.email,
			emailVerifiedAt: resource.emailVerifiedAt,
			createdAt: resource.createdAt
		)
	}
}
