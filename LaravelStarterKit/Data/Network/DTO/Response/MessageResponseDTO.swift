/// The `message` every `laravel-api-kit` response carries, success or failure.
struct MessageResponseDTO: Decodable, Sendable {
	let message: String
}
