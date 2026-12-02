import Foundation
import LaravelMobileKit
import OpenAPIRuntime

/// Turns what the API layer produces into the app's own `AppError`, so the UI
/// never sees a networking type.
///
/// A response the API documents is a value — the overloads at the bottom map
/// the ones every endpoint shares. Only a request that got no usable response
/// is thrown, and `map(_:)` handles those. Cancellation stays a
/// `CancellationError`.
enum ErrorMapper {
	static func map(_ error: any Error) -> any Error {
		switch error {
		case is CancellationError:
			error

		case let error as AppError:
			error

		// The generated client wraps what the transport threw — no network, or
		// the kit ending the session over a `401` — and reports a response
		// that does not match the document the same way.
		case let error as ClientError:
			map(error.underlyingError)

		case let error as LaravelError:
			map(error)

		case let error as AuthError:
			error == .sessionExpired ? AppError.sessionExpired : AppError.unexpected

		default:
			AppError.unexpected
		}
	}

	private static func map(_ error: LaravelError) -> any Error {
		switch error {
		case .cancelled:
			CancellationError()

		case .networkError,
		     .timeout:
			AppError.offline

		default:
			AppError.unexpected
		}
	}

	// MARK: - Documented responses

	/// A `422`: Laravel's validation messages, the first one per field.
	static func map(_ response: Components.Responses.ValidationException) -> AppError {
		switch response.body {
		case let .json(body):
			.validation(message: body.message, fields: body.errors.additionalProperties.compactMapValues(\.first))
		}
	}

	/// A `429` from the API's throttling.
	static func map(_ response: Components.Responses.TooManyRequests) -> AppError {
		.rateLimited(retryAfter: response.headers.retryAfter)
	}

	/// Any other failure the API explains in its own words.
	static func map(_ body: Components.Schemas.ErrorResponse) -> AppError {
		.server(message: body.message)
	}
}
