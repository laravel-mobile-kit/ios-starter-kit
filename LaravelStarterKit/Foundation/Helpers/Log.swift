import Foundation
import LogPipe

/// The app's one logger, with a child per layer. Use it instead of `print`.
enum Log {
	static let shared: Logger = {
		#if DEBUG
		return Logger(
			config: LoggerConfiguration(minLevel: .debug, redactKeys: ["password", "token"]),
			destinations: [LogDestination(formatter: PrettyLogFormatter(), sink: ConsoleLogSink())]
		)
		#else
		return Logger(
			config: LoggerConfiguration(minLevel: .info, redactKeys: ["password", "token"]),
			destinations: [LogDestination(formatter: PrettyLogFormatter(), sink: OSLogSink())]
		)
		#endif
	}()

	static let network = shared.withTags(["NETWORK"])
}
