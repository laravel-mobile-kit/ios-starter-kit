import Foundation
import LaravelMobileKit

/// Turns what Laravel Mobile Kit throws into the app's own `AppError`, so the
/// UI never sees a networking type. Cancellation stays a `CancellationError`.
enum ErrorMapper {
	/// - Parameter unauthorized: What a `401` means for this request. A sign-in
	///   route answers `401` to a wrong password; anywhere else it is a token the
	///   server no longer accepts.
	static func map(_ error: any Error, unauthorized: AppError = .sessionExpired) -> any Error {
		switch error {
		case is CancellationError:
			error

		case let error as AppError:
			error

		case let error as LaravelValidationError:
			AppError.validation(message: error.message, fields: error.firstErrors)

		case let error as AuthError:
			error == .sessionExpired ? AppError.sessionExpired : AppError.unexpected

		case let error as LaravelError:
			map(error, unauthorized: unauthorized)

		default:
			AppError.unexpected
		}
	}

	private static func map(_ error: LaravelError, unauthorized: AppError) -> any Error {
		switch error {
		case .cancelled:
			CancellationError()

		case .networkError,
		     .timeout:
			AppError.offline

		case let .httpError(response):
			map(response, unauthorized: unauthorized)

		default:
			AppError.unexpected
		}
	}

	private static func map(_ response: HTTPError, unauthorized: AppError) -> AppError {
		switch response.statusCode {
		case 401:
			return unauthorized

		case 429:
			let retryAfter = response.response.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) }
			return .rateLimited(retryAfter: retryAfter)

		default:
			let body = response.data.flatMap { try? JSONDecoder().decode(MessageResponseDTO.self, from: $0) }
			return .server(message: body?.message)
		}
	}
}
