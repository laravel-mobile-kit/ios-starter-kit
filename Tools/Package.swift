// swift-tools-version: 6.0
import PackageDescription

/// Pins the generator scripts/generate_api_client.sh runs. It is kept out of the
/// Xcode project so that building the app never builds the generator.
let package = Package(
	name: "Tools",
	platforms: [.macOS(.v13)],
	dependencies: [
		.package(url: "https://github.com/apple/swift-openapi-generator", exact: "1.14.4")
	]
)
