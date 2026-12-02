import Foundation
import HTTPTypes
import LaravelMobileKitOpenAPI
import OpenAPIRuntime
@testable import LaravelStarterKit

/// Answers every request of the generated client with one canned response, or
/// fails it the way the network would.
struct StubTransport: ClientTransport {
	private let status: Int
	private let body: String
	private let headers: [String: String]
	private let failure: (any Error)?

	init(status: Int, body: String, headers: [String: String] = [:]) {
		self.status = status
		self.body = body
		self.headers = headers
		failure = nil
	}

	init(failure: any Error) {
		status = 0
		body = ""
		headers = [:]
		self.failure = failure
	}

	/// The generated client over this transport, configured as the app's is.
	var endpoints: Client {
		Client(serverURL: URL(filePath: "/api"), configuration: .laravel, transport: self)
	}

	func send(
		_ request: HTTPRequest,
		body _: HTTPBody?,
		baseURL _: URL,
		operationID _: String
	) async throws -> (HTTPResponse, HTTPBody?) {
		if let failure {
			throw failure
		}
		var fields = HTTPFields()
		fields[.contentType] = "application/json"
		for (name, value) in headers {
			if let name = HTTPField.Name(name) {
				fields[name] = value
			}
		}
		return (HTTPResponse(status: HTTPResponse.Status(code: status), headerFields: fields), HTTPBody(body))
	}
}
