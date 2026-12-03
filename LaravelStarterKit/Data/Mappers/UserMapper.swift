enum UserMapper {
	static func map(_ resource: Components.Schemas.UserResource) -> User {
		User(
			id: resource.id,
			name: resource.name,
			email: resource.email,
			emailVerifiedAt: resource.emailVerifiedAt,
			createdAt: resource.createdAt
		)
	}
}
