import ArgumentParser
import Hummingbird

extension FogBlog {
    /// Runs the standalone ActivityPub HTTP service (`fogblog activitypub`).
    struct ActivityPub: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "activitypub",
            abstract: "Run the standalone ActivityPub federation HTTP service.",
        )

        /// Network binding options for the ActivityPub HTTP server.
        @OptionGroup
        var serverOptions: ServerOptions

        /// Builds the standalone ActivityPub HTTP application.
        ///
        /// - Parameters:
        ///   - hostname: Hostname or IP address to bind when the application runs.
        ///   - port: TCP port to listen on when the application runs.
        /// - Returns: A configured Hummingbird application for the ActivityPub service.
        static func application(
            hostname: String = "127.0.0.1",
            port: Int = 8080,
        ) -> any ApplicationProtocol {
            let router = Router<BasicRequestContext>.routerWithDefaultRoutes()
            return Application(
                router: router,
                configuration: .init(address: .hostname(hostname, port: port)),
            )
        }

        /// Starts the standalone ActivityPub HTTP server and suspends until shutdown.
        ///
        /// - Throws: Server bind or runtime errors from Hummingbird.
        func run() async throws {
            let app = Self.application(
                hostname: serverOptions.hostname,
                port: serverOptions.port,
            )
            try await app.runService()
        }
    }
}
