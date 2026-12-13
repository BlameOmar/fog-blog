import Hummingbird

/// Registers a group of related HTTP routes onto a Hummingbird router.
protocol Controller<Context> {
    /// Request context type required by the controller's routes.
    associatedtype Context: RequestContext

    /// Default path prefix under which the controller's routes are mounted.
    static var path: RouterPath { get }

    /// Registers the controller's routes on the provided router or route group.
    ///
    /// - Parameter router: The router or route group receiving the controller's route definitions.
    func registerRoutes(on router: some RouterMethods<Context>)
}

extension Controller {
    /// Default root path prefix (`""`) for controllers that register routes directly on the
    /// supplied router or group.
    static var path: RouterPath { "" }
}

extension RouterMethods {
    /// Mounts a controller's routes on this router under `path`.
    ///
    /// - Parameters:
    ///   - controller: The controller whose routes will be registered.
    ///   - path: Path prefix relative to this router; defaults to `C.path`.
    /// - Returns: `self`, allowing chained route registration.
    @discardableResult
    func add<C: Controller<Context>>(
        _ controller: C,
        atPath path: RouterPath = C.path,
    ) -> Self {
        controller.registerRoutes(on: group(path))
        return self
    }
}
