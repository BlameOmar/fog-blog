import ArgumentParser

extension FogBlog {
    /// Runs database schema migrations (`fogblog migrate`).
    struct Migrate: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "migrate",
            abstract: "Execute database migrations.",
        )

        /// Prints a startup greeting for the migration runner placeholder.
        func run() async {
            print("Hello from fogblog migrate!")
        }
    }
}
