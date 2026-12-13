import ArgumentParser
import Foundation
import Hummingbird
import HummingbirdTesting
import Testing

@testable import FogBlog

/// HTTP server command that constructs a Hummingbird application.
protocol ServerCommand: AsyncParsableCommand {
    /// Builds this command's configured Hummingbird application for the given bind address.
    ///
    /// - Parameters:
    ///   - hostname: Hostname or IP address to bind when the application runs.
    ///   - port: TCP port to listen on when the application runs.
    /// - Returns: A configured Hummingbird application for this server command.
    static func application(hostname: String, port: Int) -> any ApplicationProtocol
}

extension ServerCommand {
    /// Builds this command's configured Hummingbird application with default bind settings.
    ///
    /// - Returns: A configured Hummingbird application bound to `127.0.0.1:8080`.
    static func application() -> any ApplicationProtocol {
        application(hostname: "127.0.0.1", port: 8080)
    }
}

extension FogBlog.Blog: ServerCommand {}
extension FogBlog.Console: ServerCommand {}
extension FogBlog.ActivityPub: ServerCommand {}

/// Descriptor wrapping an HTTP server command type for tests, and task-local storage for the
/// active test HTTP client installed by ``TestApplicationTrait``.
struct TestApplication: Sendable {
    /// Error thrown when a test reads ``client`` without an active ``TestApplicationTrait``.
    enum ClientError: Error, LocalizedError {
        /// No test HTTP client is bound to the current task.
        case missingClient

        /// Human-readable description of the missing client error.
        var errorDescription: String? {
            "No test HTTP client is installed. Attach `.application(_:)` to the test or suite."
        }
    }

    /// Active Hummingbird test HTTP client installed for the current test case, or `nil` outside a
    /// scoped test.
    @TaskLocal
    static var currentClient: (any TestClientProtocol)?

    /// Active Hummingbird test HTTP client for the current test case.
    ///
    /// - Throws: ``ClientError/missingClient`` when accessed outside a test or suite annotated with
    ///   `.application(_:setup:)`.
    static var client: any TestClientProtocol {
        get throws(ClientError) {
            guard let currentClient else {
                throw .missingClient
            }
            return currentClient
        }
    }

    /// Public SSR website, Atom feeds, search, WebFinger, and default ActivityPub endpoints.
    static let blog = Self(command: FogBlog.Blog.self)

    /// Authenticated authoring and administration console.
    static let console = Self(command: FogBlog.Console.self)

    /// Standalone ActivityPub federation service when hosted on a dedicated origin.
    static let activitypub = Self(command: FogBlog.ActivityPub.self)

    /// All server applications exercised by shared wiring tests.
    static let allCases: [Self] = [.blog, .console, .activitypub]

    /// Command type whose configuration and application factory back this descriptor.
    let command: any ServerCommand.Type

    /// Builds a test application using the application factory on ``command``.
    ///
    /// - Returns: A configured Hummingbird application for ``command``.
    func makeApplication() -> any ApplicationProtocol {
        command.application()
    }
}

extension TestApplication: CustomTestStringConvertible {
    /// Display name derived from `command.configuration.commandName`, falling back to the type name.
    var testDescription: String {
        command.configuration.commandName ?? String(describing: command)
    }
}
