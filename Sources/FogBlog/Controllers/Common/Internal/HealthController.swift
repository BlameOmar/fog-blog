import Hummingbird

/// Internal health-check controller mounted under the `/.internal` route group.
///
/// Exposes the aggregated endpoint (`GET /.internal/health`) along with separate liveness
/// (`GET /.internal/health/alive`) and readiness (`GET /.internal/health/ready`) endpoints.
/// Production ingress excludes `/.internal/` paths from public routing.
struct HealthController<Context: RequestContext>: Controller {
    /// Default route path (`"/health"`) relative to the enclosing `/.internal` group.
    static var path: RouterPath { "/health" }

    /// Registers `GET`, `GET /alive`, and `GET /ready` relative to `router`.
    ///
    /// - Parameter router: The router or route group receiving the health-check routes.
    func registerRoutes(on router: some RouterMethods<Context>) {
        router.get { _, _ in
            HealthResponse(
                alive: LivenessResponse(status: .pass),
                ready: ReadinessResponse(status: .pass),
            )
        }
        router.get("alive") { _, _ in
            LivenessResponse(status: .pass)
        }
        router.get("ready") { _, _ in
            ReadinessResponse(status: .pass)
        }
    }
}
