import LaravelMobileKit

enum SessionStateMapper {
	static func map(_ state: AuthState<UserResponseDTO>) -> SessionState {
		switch state {
		case .unknown,
		     .restoring:
			.loading

		case .unauthenticated:
			.signedOut

		case let .authenticated(dto):
			.signedIn(UserMapper.map(dto))

		case .unverified:
			.unverified
		}
	}
}
