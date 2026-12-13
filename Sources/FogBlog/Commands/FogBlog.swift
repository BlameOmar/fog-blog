import ArgumentParser

/// Root CLI entrypoint for the `fogblog` executable.
///
/// Selects an HTTP service role (`blog`, `console`, or `activitypub`), the background
/// job processor (`worker`), or an operational CLI command (`migrate` or `bootstrap`).
/// Running `fogblog` without a subcommand defaults to `blog`.
@main
struct FogBlog: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "fogblog",
        abstract: "Cloud-native mini-blog server, authoring console, and operational CLI.",
        subcommands: [
            Blog.self,
            Console.self,
            ActivityPub.self,
            Worker.self,
            Migrate.self,
            Bootstrap.self,
        ],
        defaultSubcommand: Blog.self,
    )
}
