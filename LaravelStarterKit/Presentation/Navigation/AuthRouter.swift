import NaviStack

/// The screens pushed while signed out. `LoginScreen` is the root of the stack.
enum AuthRoute: Hashable {
	case register
	case forgotPassword(email: String)
}

/// The signed-out flow has no sheets or covers, hence the two `Never`s.
typealias AuthRouter = BaseRouter<AuthRoute, Never, Never>
