enum UserMapper {
	static func map(_ dto: UserResponseDTO) -> User {
		User(
			id: dto.id,
			name: dto.name,
			email: dto.email,
			emailVerifiedAt: dto.emailVerifiedAt,
			createdAt: dto.createdAt
		)
	}
}
