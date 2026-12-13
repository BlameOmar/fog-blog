import Hummingbird

extension Router {
    /// Creates a router preconfigured with the shared internal routes under `/.internal`.
    ///
    /// - Returns: A router using `Context` with ``HealthController`` mounted under `/.internal`.
    static func routerWithDefaultRoutes() -> Self {
        let router = Self(context: Context.self)
        router.group("/.internal").addInternalRoutes()
        return router
    }
}
