import LaravelMobileKit

enum SessionStateMapper {
	static func map(_ state: AuthState<Components.Schemas.UserResource>) -> SessionState {
		switch state {
		case .unknown,
		     .restoring:
			.loading

		case .unauthenticated:
			.signedOut

		case let .authenticated(resource):
			.signedIn(UserMapper.map(resource))

		case .unverified:
			.unverified
		}
	}
}
