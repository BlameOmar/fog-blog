import ArgumentParser

/// Shared network binding options for HTTP server subcommands.
struct ServerOptions: ParsableArguments {
    /// Hostname or IP address the HTTP server binds to.
    @Option(name: [.customShort("H"), .long], help: "Hostname or IP address to bind.")
    var hostname = "127.0.0.1"

    /// TCP port the HTTP server listens on.
    @Option(name: .shortAndLong, help: "TCP port to listen on.")
    var port = 8080
}
