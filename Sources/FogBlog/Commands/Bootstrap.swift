import ArgumentParser

extension FogBlog {
    /// Provisions initial site configuration and admin credentials (`fogblog bootstrap`).
    struct Bootstrap: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "bootstrap",
            abstract: "Provision initial site state and deployment configuration.",
        )

        /// Prints a startup greeting for the bootstrap CLI placeholder.
        func run() async {
            print("Hello from fogblog bootstrap!")
        }
    }
}
