/// What the app knows about who is signed in.
enum SessionState: Equatable, Sendable {
	/// Not known yet: a stored session is being restored.
	case loading
	case signedOut
	case signedIn(User)
	/// A session is stored but the API could not be reached to check it. It is
	/// kept, so retrying can succeed — being offline must not sign anyone out.
	case unverified
}
