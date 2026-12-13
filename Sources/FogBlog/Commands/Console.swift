import ArgumentParser
import Hummingbird

extension FogBlog {
    /// Runs the authoring and administration console HTTP service (`fogblog console`).
    struct Console: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "console",
            abstract: "Run the authoring and administration console HTTP service.",
        )

        /// Network binding options for the console HTTP server.
        @OptionGroup
        var serverOptions: ServerOptions

        /// Builds the authoring and administration console HTTP application.
        ///
        /// - Parameters:
        ///   - hostname: Hostname or IP address to bind when the application runs.
        ///   - port: TCP port to listen on when the application runs.
        /// - Returns: A configured Hummingbird application for the console service.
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

        /// Starts the console HTTP server and suspends until shutdown.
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
