import ArgumentParser

extension FogBlog {
    /// Runs the background job worker process (`fogblog worker`).
    struct Worker: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "worker",
            abstract: "Run the background job worker.",
        )

        /// Prints a startup greeting for the background worker placeholder.
        func run() async {
            print("Hello from fogblog worker!")
        }
    }
}
