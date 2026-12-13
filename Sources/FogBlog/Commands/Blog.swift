import ArgumentParser
import Hummingbird

extension FogBlog {
    /// Runs the public blog HTTP service (`fogblog blog`).
    struct Blog: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "blog",
            abstract: "Run the public blog HTTP service.",
        )

        /// Network binding options for the blog HTTP server.
        @OptionGroup
        var serverOptions: ServerOptions

        /// Builds the public blog HTTP application with its configured router and bind address.
        ///
        /// Returns an existential because bundled deployments may select a different request
        /// context type dynamically from configuration.
        ///
        /// - Parameters:
        ///   - hostname: Hostname or IP address to bind when the application runs.
        ///   - port: TCP port to listen on when the application runs.
        /// - Returns: A configured Hummingbird application for the blog service.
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

        /// Starts the blog HTTP server and suspends until shutdown.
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
